extends RefCounted
## Private LAN realm identity and progression. Server data is distinct from all
## offline saves; only a random bearer key is sent to its owning client.
## ENet is NOT encrypted/authenticated transport. Do not expose this to internet.
const Sim=preload("res://trial_sim.gd")
const VERSION=1
const MAX_PROFILES=256
const MAX_CLEARS=999999
const CLIENT_KEYS="user://radical_origin_realm_keys.json"
var path:=""
var profiles:Dictionary={}

static func is_key(value:Variant)->bool:
	if not value is String or value.length()!=64: return false
	for c in value:
		if c not in "0123456789abcdef": return false
	return true

static func integer(value:Variant,small:int,big:int)->bool:
	return (value is int or value is float) and is_finite(float(value)) and value>=small and value<=big and int(value)==value

static func valid_profile(p:Variant)->bool:
	return p is Dictionary and p.get("name") is String and p.name==Sim.clean_name(p.name) and integer(p.get("people"),0,4) and integer(p.get("style"),0,3) and integer(p.get("clears"),0,MAX_CLEARS)

static func rank(clears:int)->String:
	if clears>=5: return "Sentinel Paragon"
	if clears>=3: return "Convergence Adept"
	if clears>=1: return "Relay Warden"
	return "Initiate"

static func read_json(file:String)->Variant:
	var f:=FileAccess.open(file,FileAccess.READ)
	if f==null or f.get_length()>512*1024: return null
	var parser:=JSON.new()
	if parser.parse(f.get_as_text())!=OK: return null
	return parser.data

static func atomic_json(file:String,data:Dictionary)->bool:
	# Same-directory atomic replace, as used by the campaign save. Persist
	# complete snapshots only; failed writes never update the live ledger.
	var temporary:=file+".tmp"
	var f:=FileAccess.open(temporary,FileAccess.WRITE)
	if f==null: return false
	if OS.has_feature("linux") or OS.has_feature("macos"):
		if FileAccess.set_unix_permissions(temporary,FileAccess.UNIX_READ_OWNER|FileAccess.UNIX_WRITE_OWNER)!=OK:
			f.close()
			DirAccess.remove_absolute(temporary)
			return false
	f.store_string(JSON.stringify(data))
	f.flush()
	var success:=f.get_error()==OK
	f.close()
	if not success:
		DirAccess.remove_absolute(temporary)
		return false
	if DirAccess.rename_absolute(temporary,file)!=OK:
		DirAccess.remove_absolute(temporary)
		return false
	return true

func open(file:String)->bool:
	path=file
	profiles={}
	if not FileAccess.file_exists(path):
		return persist({})
	var data:Variant=read_json(path)
	if not data is Dictionary or data.get("version")!=VERSION or not data.get("profiles") is Dictionary or data.profiles.size()>MAX_PROFILES: return false
	for hash_ in data.profiles:
		if not is_key(hash_) or not valid_profile(data.profiles[hash_]): return false
		var p:Dictionary=data.profiles[hash_]
		profiles[hash_]={"name":p.name,"people":int(p.people),"style":int(p.style),"clears":int(p.clears)}
	return true

func persist(next:Dictionary)->bool:
	if not atomic_json(path,{"version":VERSION,"profiles":next}): return false
	profiles=next
	return true

func create(name_:String,people:int,style:int)->Dictionary:
	if profiles.size()>=MAX_PROFILES or people<0 or people>4 or style<0 or style>3: return {}
	var key:=Crypto.new().generate_random_bytes(32).hex_encode()
	if not is_key(key): return {}
	var hash_:=key.sha256_text()
	if profiles.has(hash_): return {}
	var profile:Dictionary={"name":Sim.clean_name(name_),"people":people,"style":style,"clears":0}
	var next:=profiles.duplicate(true)
	next[hash_]=profile
	if not persist(next): return {}
	return {"key":key,"hash":hash_,"profile":profile.duplicate(true)}

func resume(key:String)->Dictionary:
	if not is_key(key): return {}
	var hash_:=key.sha256_text()
	if not profiles.has(hash_): return {}
	return {"key":"","hash":hash_,"profile":profiles[hash_].duplicate(true)}

func record_clear(members:Array)->bool:
	if members.is_empty(): return false
	var next:=profiles.duplicate(true)
	var seen:Dictionary={}
	for hash_ in members:
		if seen.has(hash_) or not next.has(hash_): return false
		seen[hash_]=true
		next[hash_].clears=mini(MAX_CLEARS,int(next[hash_].clears)+1)
	return persist(next)

static func read_keys(file:=CLIENT_KEYS)->Dictionary:
	if not FileAccess.file_exists(file): return {"ok":true,"keys":{}}
	var raw:Variant=read_json(file)
	if not raw is Dictionary or raw.get("version")!=VERSION or not raw.get("keys") is Dictionary or raw["keys"].size()>MAX_PROFILES: return {"ok":false,"keys":{}}
	for endpoint in raw["keys"]:
		if not endpoint is String or endpoint.length()>64 or not is_key(raw["keys"][endpoint]): return {"ok":false,"keys":{}}
	return {"ok":true,"keys":raw["keys"]}

static func save_key(endpoint:String,key:String,file:=CLIENT_KEYS)->bool:
	if not is_key(key) or endpoint.is_empty() or endpoint.length()>64: return false
	var data:=read_keys(file)
	if not data.ok: return false
	# Never replace an existing realm identity with a different one.
	if data["keys"].has(endpoint) and data["keys"][endpoint]!=key: return false
	if not data["keys"].has(endpoint) and data["keys"].size()>=MAX_PROFILES: return false
	data["keys"][endpoint]=key
	return atomic_json(file,{"version":VERSION,"keys":data["keys"]})
