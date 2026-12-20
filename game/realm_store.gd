extends RefCounted
## Private LAN realm identity and progression. Server data is distinct from all
## offline saves; only a random bearer key is sent to its owning client.
## ENet is NOT encrypted/authenticated transport. Do not expose this to internet.
const Sim=preload("res://trial_sim.gd")
const Checkpoint=preload("res://realm_checkpoint.gd")
const KEY_VERSION=1
const LEDGER_VERSION=14
const ARMOR_VERSION=13
const Choices=Sim.Choices
const ADVANCEMENT_VERSION=12
const Armor=Sim.Armor
const SUPPLY_VERSION=11
const Progress=preload("res://realm_progression.gd")
const BASE_VERSION=10
const Supplies=preload("res://realm_supplies.gd")
const Gear=Sim.Gear
const Atlas=preload("res://realm_atlas.gd")
const MAX_PROFILES=256
const MAX_CLEARS=999999
const CLIENT_KEYS="user://radical_origin_realm_keys.json"
var path:=""
var profiles:Dictionary={}
var legacy_bytes:PackedByteArray=[]
var legacy_version:=0
var disk_version:=BASE_VERSION
var last_write_failed:=false

static func is_key(value:Variant)->bool:
	if not value is String or value.length()!=64: return false
	for c in value:
		if c not in "0123456789abcdef": return false
	return true

static func integer(value:Variant,small:int,big:int)->bool:
	return (value is int or value is float) and is_finite(float(value)) and value>=small and value<=big and int(value)==value

static func valid_profile(p:Variant,version:=LEDGER_VERSION)->bool:
	if not (p is Dictionary and p.get("name") is String and p.name==Sim.clean_name(p.name) and integer(p.get("people"),0,4) and integer(p.get("style"),0,3) and integer(p.get("clears"),0,MAX_CLEARS)): return false
	if version==1: return true
	if version>=14 and not Choices.valid(p.get("weapon_choice")): return false
	if version>=13 and not Armor.valid(p.get("armor")): return false
	if version>=12 and not Progress.valid(p.get("advancement")): return false
	if version>=11 and not Supplies.valid(p.get("supplies")): return false
	if version>=10 and not Sim.Story.valid(p.get("story")): return false
	if version>=9 and (not integer(p.get("glass"),0,127) or not Sim.Dial.valid(int(p.glass))): return false
	if version>=8 and not integer(p.get("routes"),0,15): return false
	if not integer(p.get("ore"),0,3) or not integer(p.get("seal"),0,1) or not p.get("commission_active") is bool or not integer(p.get("commissions"),0,Sim.MAX_COMMISSIONS): return false
	return (p.commission_active or (p.ore==0 and p.seal==0)) and (p.seal==0 or p.ore==0) and (version==2 or integer(p.get("expeditions"),0,Sim.MAX_EXPEDITIONS)) and (version<4 or integer(p.get("atlas"),0,Atlas.COMPLETE)) and (version<5 or integer(p.get("heartwood"),0,Sim.Frontier.MAX_CLEARS)) and (version<7 or integer(p.get("tidal"),0,Sim.Reservoir.MAX_CLEARS)) and (version<6 or (integer(p.get("aether"),0,Gear.MAX_AETHER) and integer(p.get("relics"),0,Gear.ALL) and integer(p.get("relic"),0,Gear.HEARTROOT) and Gear.valid(int(p.relics),int(p.relic))))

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
	return atomic_bytes(file,JSON.stringify(data).to_utf8_buffer())

static func atomic_bytes(file:String,bytes:PackedByteArray)->bool:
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
	f.store_buffer(bytes)
	f.flush()
	var success:=f.get_error()==OK
	f.close()
	if not success:
		DirAccess.remove_absolute(temporary)
		return false
	if not Checkpoint.commit(file,bytes):
		DirAccess.remove_absolute(temporary)
		return false
	if DirAccess.rename_absolute(temporary,file)!=OK:
		if Checkpoint.active: Checkpoint.fault()
		DirAccess.remove_absolute(temporary)
		return false
	return true

func open(file:String)->bool:
	path=file
	profiles={}
	legacy_bytes=[]
	legacy_version=0
	last_write_failed=false
	disk_version=BASE_VERSION
	if not FileAccess.file_exists(path):
		return persist({})
	var data:Variant=read_json(path)
	if not data is Dictionary or not integer(data.get("version"),1,LEDGER_VERSION) or not data.get("profiles") is Dictionary or data.profiles.size()>MAX_PROFILES: return false
	var version:int=int(data.version)
	disk_version=maxi(BASE_VERSION,version)
	var legacy:=version==1
	for hash_ in data.profiles:
		if not is_key(hash_) or not valid_profile(data.profiles[hash_],version): return false
		var p:Dictionary=data.profiles[hash_]
		profiles[hash_]={"name":p.name,"people":int(p.people),"style":int(p.style),"clears":int(p.clears),
			"ore":0 if legacy else int(p.ore),"seal":0 if legacy else int(p.seal),"commission_active":false if legacy else p.commission_active,"commissions":0 if legacy else int(p.commissions),"expeditions":0 if version<3 else int(p.expeditions),"atlas":0 if version<4 else int(p.atlas),"heartwood":0 if version<5 else int(p.heartwood),"aether":0,"relics":0,"relic":0,"tidal":0}
		profiles[hash_].weapon_choice=Choices.EMPTY.duplicate() if version<14 else p.weapon_choice.map(func(n):return int(n))
		profiles[hash_].armor=Armor.EMPTY.duplicate() if version<13 else p.armor.map(func(n):return int(n))
		profiles[hash_].advancement=Progress.EMPTY.duplicate() if version<12 else p.advancement.map(func(n):return int(n))
		profiles[hash_].supplies=Supplies.EMPTY.duplicate() if version<11 else p.supplies.map(func(n):return int(n))
		profiles[hash_].story=Sim.Story.EMPTY.duplicate() if version<10 else p.story.map(func(n):return int(n))
		profiles[hash_].glass=0 if version<9 else int(p.glass)
		profiles[hash_].routes=15 if version<8 else int(p.routes)
		if version>=7: profiles[hash_].tidal=int(p.tidal)
		if version<6:
			profiles[hash_].aether=Gear.legacy_balance(profiles[hash_])
		else:
			for field in ["aether","relics","relic"]: profiles[hash_][field]=int(p[field])
	# Preserve the exact prior ledger before the first current-version write.
	if version<BASE_VERSION:
		legacy_bytes=FileAccess.get_file_as_bytes(path)
		legacy_version=version
	return true

func persist(next:Dictionary)->bool:
	last_write_failed=false
	# Ownership is permanent, even under a compatibility recovery authority.
	for key in next:
		var profile:Dictionary=next[key]
		if not Choices.valid(profile.get("weapon_choice")) or not Armor.valid(profile.get("armor")):
			last_write_failed=true
			return false
		if profiles.has(key):
			var previous_choice:Array=profiles[key].weapon_choice
			if (int(profile.weapon_choice[0])&int(previous_choice[0]))!=int(previous_choice[0]) or (not Choices.enabled() and profile.weapon_choice!=previous_choice):
				last_write_failed=true
				return false
			var old:Array=profiles[key].armor
			if (int(profile.armor[0])&int(old[0]))!=int(old[0]) or (not Armor.enabled() and profile.armor!=old):
				last_write_failed=true
				return false
	var target:=disk_version
	if next.values().any(func(p):return p.weapon_choice!=Choices.EMPTY):
		target=maxi(target,LEDGER_VERSION)
	elif next.values().any(func(p):return p.armor!=Armor.EMPTY):
		target=maxi(target,ARMOR_VERSION)
	elif next.values().any(func(p):return p.advancement!=Progress.EMPTY):
		target=maxi(target,ADVANCEMENT_VERSION)
	elif next.values().any(func(p):return p.supplies!=Supplies.EMPTY):
		target=maxi(target,SUPPLY_VERSION)
	if target>disk_version:
		# The hosted checkpoint already preserves its previous generation.
		# Local ledgers retain the exact pre-migration bytes.
		if not Checkpoint.active and FileAccess.file_exists(path) and legacy_bytes.is_empty():
			legacy_bytes=FileAccess.get_file_as_bytes(path)
			legacy_version=disk_version
	if not legacy_bytes.is_empty():
		var backup:=path+".v"+str(legacy_version)+"-"+legacy_bytes.get_string_from_utf8().sha256_text().left(12)+".bak"
		if FileAccess.file_exists(backup):
			if FileAccess.get_file_as_bytes(backup)!=legacy_bytes:
				last_write_failed=true
				return false
		elif not atomic_bytes(backup,legacy_bytes):
			last_write_failed=true
			return false
	var saved:=next.duplicate(true)
	if target<LEDGER_VERSION:
		for p in saved.values(): p.erase("weapon_choice")
	if target<ARMOR_VERSION:
		for p in saved.values(): p.erase("armor")
	if target<ADVANCEMENT_VERSION:
		for p in saved.values(): p.erase("advancement")
	if target<SUPPLY_VERSION:
		for p in saved.values(): p.erase("supplies")
	if not atomic_json(path,{"version":target,"profiles":saved}):
		last_write_failed=true
		return false
	legacy_bytes=[]
	legacy_version=0
	profiles=next
	disk_version=target
	return true

func create(name_:String,people:int,style:int,assigned_key:String="")->Dictionary:
	if profiles.size()>=MAX_PROFILES or people<0 or people>4 or style<0 or style>3: return {}
	var key:=Crypto.new().generate_random_bytes(32).hex_encode() if assigned_key.is_empty() else assigned_key
	if not is_key(key): return {}
	var hash_:=key.sha256_text()
	if profiles.has(hash_): return {}
	var profile:Dictionary={"weapon_choice":Choices.EMPTY.duplicate(),"armor":Armor.EMPTY.duplicate(),"advancement":Progress.EMPTY.duplicate(),"supplies":Supplies.EMPTY.duplicate(),"story":Sim.Story.EMPTY.duplicate(),"name":Sim.clean_name(name_),"people":people,"style":style,"clears":0,"ore":0,"seal":0,"commission_active":false,"commissions":0,"expeditions":0,"atlas":0,"heartwood":0,"aether":0,"relics":0,"relic":0,"tidal":0,"routes":0,"glass":0}
	var next:=profiles.duplicate(true)
	next[hash_]=profile
	if not persist(next): return {}
	return {"key":key,"hash":hash_,"profile":profile.duplicate(true)}

func resume(key:String)->Dictionary:
	if not is_key(key): return {}
	var hash_:=key.sha256_text()
	if not profiles.has(hash_): return {}
	return {"key":"","hash":hash_,"profile":profiles[hash_].duplicate(true)}

func erase_profile(key:String)->Dictionary:
	# Character deletion is an explicit authenticated server transaction. The
	# caller owns the bearer key and must separately remove that hero's private
	# fog file before allowing a fresh character to reuse the same identity.
	if not is_key(key): return {}
	var hash_:=key.sha256_text()
	if not profiles.has(hash_): return {}
	var old:Dictionary=profiles[hash_].duplicate(true)
	var next:=profiles.duplicate(true)
	next.erase(hash_)
	if not persist(next): return {}
	return {"hash":hash_,"profile":old}

func record_clear(members:Array)->bool:
	return record_result(members,"clears",MAX_CLEARS)

func record_expedition(members:Array)->bool:
	return record_result(members,"expeditions",Sim.MAX_EXPEDITIONS)

func record_heartwood(members:Array)->bool:
	return record_result(members,"heartwood",Sim.Frontier.MAX_CLEARS)

func record_tidal(members:Array)->bool:
	return record_result(members,"tidal",Sim.Reservoir.MAX_CLEARS)

func rescue(members:Array)->bool:
	if members.is_empty() or members.size()>3: return false
	var next:=profiles.duplicate(true)
	var seen:Dictionary={}
	for key in members:
		if seen.has(key) or not next.has(key): return false
		seen[key]=true
		next[key].aether=mini(Gear.MAX_AETHER,int(next[key].aether)+Sim.RayEvent.REWARD)
		Progress.earn(next[key].advancement,30)
	return persist(next)

func record_result(members:Array,field:String,maximum:int)->bool:
	if members.is_empty(): return false
	var next:=profiles.duplicate(true)
	var seen:Dictionary={}
	for hash_ in members:
		if seen.has(hash_) or not next.has(hash_): return false
		seen[hash_]=true
		next[hash_][field]=mini(maximum,int(next[hash_][field])+1)
		next[hash_].aether=mini(Gear.MAX_AETHER,int(next[hash_].aether)+Gear.reward(field))
		Progress.earn(next[hash_].advancement,90)
	return persist(next)

func transact(hash_:String,operation:String)->Dictionary:
	last_write_failed=false
	if not profiles.has(hash_): return {}
	var next:=profiles.duplicate(true)
	var p:Dictionary=next[hash_]
	match operation:
		"train_0","train_1","train_2":
			if not Progress.train(p.advancement,int(operation.right(1))): return {}
		"gather_dawnleaf","gather_sunresin","recover_tonic","brew_tonic","drink_tonic":
			if not Supplies.change(p.supplies,operation): return {}
		"pass_1","pass_2","pass_3","pass_4":
			p.routes|=1<<(int(operation.right(1))-1)
		"remember","bloom_0","bloom_1","bloom_2","bloom_3","bloom_4","riverstride":
			var value:=Sim.Dial.advance(p.glass,operation)
			if value<0: return {}
			p.glass=value
		"hunt": p.aether=mini(Gear.MAX_AETHER,int(p.aether)+1)
		"champion": p.aether=mini(Gear.MAX_AETHER,int(p.aether)+2)
		"champion_link": p.aether=mini(Gear.MAX_AETHER,int(p.aether)+3)
		"accept":
			if p.commission_active: return {}
			p.commission_active=true
		"harvest":
			if not p.commission_active or p.ore>=3 or p.seal!=0: return {}
			p.ore+=1
		"craft":
			if not p.commission_active or p.ore!=3 or p.seal!=0: return {}
			p.ore=0
			p.seal=1
		"deliver":
			if not p.commission_active or p.seal!=1: return {}
			p.seal=0
			p.commission_active=false
			p.commissions=mini(Sim.MAX_COMMISSIONS,int(p.commissions)+1)
			p.aether=mini(Gear.MAX_AETHER,int(p.aether)+Gear.reward("commissions"))
		"weapon_0","weapon_1","weapon_2":
			if not Choices.change(p,int(operation.right(1))): return {}
		"armor_0","armor_1","armor_2":
			if not Armor.change(p,int(operation.right(1))): return {}
		"relic_0","relic_1","relic_2","relic_3":
			if not Gear.change(p,int(operation.get_slice("_",1))): return {}
		_ when operation.begins_with("story_"):
			if not Sim.Story.advance(p,operation): return {}
		_:
			var stage:=Atlas.advance(int(p.atlas),operation)
			if stage<0: return {}
			p.atlas=stage
	Progress.earn(p.advancement,Progress.reward(operation))
	if not valid_profile(p) or not persist(next): return {}
	return profiles[hash_].duplicate(true)

static func read_keys(file:=CLIENT_KEYS)->Dictionary:
	if not FileAccess.file_exists(file): return {"ok":true,"keys":{}}
	var raw:Variant=read_json(file)
	if not raw is Dictionary or raw.get("version")!=KEY_VERSION or not raw.get("keys") is Dictionary or raw["keys"].size()>MAX_PROFILES: return {"ok":false,"keys":{}}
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
	return atomic_json(file,{"version":KEY_VERSION,"keys":data["keys"]})
