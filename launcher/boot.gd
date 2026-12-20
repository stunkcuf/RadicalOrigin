extends Control
## The repository's release channel is trusted to publish executable game code.
## No endpoint, filename, command, launch flags or save paths come from a patch.
const FEED="https://raw.githubusercontent.com/stunkcuf/RadicalOrigin/playable-eldryth-campaign/updates/windows/"
const OWNER="https://api.github.com/repos/stunkcuf/RadicalOrigin"
const REPO_ID=993001160
const CACHE="user://windows-patches"
const FLOOR=3081
# Filled in a temporary export only. Never publish an invite in a game patch.
const INVITE=""
const BASE="d803d2d02704496dffb7a9175aca1fa55e45a21e187f42de6269258c6a6d3783"
const MAX_BYTES=67108864
var status:Label
var request:HTTPRequest
var total:=0
var base_path:=OS.get_executable_path().get_base_dir().path_join("Eldryth.base.pck")

func _ready():
	if valid_hash(INVITE): Engine.set_meta("eldryth_invite",INVITE)
	var back:=ColorRect.new()
	back.color=Color("#09182b")
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	var center:=CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var box:=VBoxContainer.new()
	box.add_theme_constant_override("separation",18)
	center.add_child(box)
	for title in ["✦     E L D R Y T H     ✦","RADICAL ORIGINS","Checking for updates…"]:
		status=Label.new()
		status.text=title
		status.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		var logo:bool=title=="RADICAL ORIGINS"
		status.add_theme_font_size_override("font_size",48 if logo else 18)
		status.add_theme_color_override("font_color",Color("#ffda97") if logo else Color("#ace8ee"))
		box.add_child(status)
	start.call_deferred()

func _process(_delta):
	if total>0 and request!=null:
		status.text="Updating Eldryth    %d%%" % clampi(request.get_downloaded_bytes()*100/total,0,100)

func fetch(url:String,limit:int,seconds:int)->PackedByteArray:
	request=HTTPRequest.new()
	add_child(request)
	request.max_redirects=0
	request.timeout=seconds
	request.accept_gzip=false
	request.body_size_limit=limit
	var data:=PackedByteArray()
	if request.request(url,["User-Agent: RadicalOrigins-Windows/1"])==OK:
		var response:Array=await request.request_completed
		if response[0]==HTTPRequest.RESULT_SUCCESS and response[1]==200:
			data=response[3]
	request.queue_free()
	request=null
	return data

static func digest(bytes:PackedByteArray)->String:
	var context:=HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	context.update(bytes)
	return context.finish().hex_encode()

static func valid_hash(value:String)->bool:
	return value.length()==64 and value.is_valid_hex_number(false) and value==value.to_lower() and value[0] not in ["+","-"]

static func channel(bytes:PackedByteArray)->Dictionary:
	var parser:=JSON.new()
	if bytes.is_empty() or parser.parse(bytes.get_string_from_utf8())!=OK: return {}
	var item:Variant=parser.data
	if not item is Dictionary or item.get("format")!="eldryth-win64-godot48-v1": return {}
	for key in ["build","bytes"]:
		if not item.get(key) is float or not is_finite(item[key]) or item[key]!=floor(item[key]): return {}
	if item.build<FLOOR or item.build>999999999 or item.bytes<4 or item.bytes>MAX_BYTES: return {}
	if not item.get("sha256") is String or not valid_hash(item.sha256): return {}
	return {"build":int(item.build),"bytes":int(item.bytes),"sha256":item.sha256}

static func installed()->Array:
	var found:Array=[]
	if DirAccess.dir_exists_absolute(CACHE):
		for file in DirAccess.get_files_at(CACHE):
			if not file.ends_with(".pck"): continue
			var fields:=file.trim_suffix(".pck").split("-")
			if fields.size()!=2 or not valid_hash(fields[1]) or not fields[0].is_valid_int(): continue
			var build:=int(fields[0])
			if build<FLOOR or build>999999999 or fields[0]!=str(build): continue
			found.append({"build":build,"sha256":fields[1],"path":CACHE.path_join(file)})
	found.sort_custom(func(a,b):return a.build>b.build)
	return found

static func install(item:Dictionary,bytes:PackedByteArray)->bool:
	if bytes.size()!=item.bytes or bytes.slice(0,4).get_string_from_ascii()!="GDPC" or digest(bytes)!=item.sha256: return false
	if DirAccess.make_dir_recursive_absolute(CACHE)!=OK: return false
	var path:=CACHE.path_join("%d-%s.pck" % [item.build,item.sha256])
	var tmp:=path+".%d.tmp" % OS.get_process_id()
	var file:=FileAccess.open(tmp,FileAccess.WRITE)
	if file==null: return false
	file.store_buffer(bytes)
	file.flush()
	var ok:=file.get_error()==OK
	file.close()
	if ok and FileAccess.get_sha256(tmp)==item.sha256:
		var active:=installed()
		if active.is_empty() or active[0].build<item.build or (active[0].build==item.build and active[0].sha256==item.sha256):
			if DirAccess.rename_absolute(tmp,path)==OK: return true
	DirAccess.remove_absolute(tmp)
	return false

func update()->String:
	var item:=channel(await fetch(FEED+"channel.json",1024,5))
	if item.is_empty(): return "Update check unavailable"
	var active:=installed()
	if not active.is_empty():
		var latest:Dictionary=active[0]
		if item.build<latest.build: return "Ignoring stale channel"
		if item.build==latest.build:
			if item.sha256!=latest.sha256: return "Inconsistent update"
			if FileAccess.get_sha256(latest.path)==latest.sha256: return "Up to date"
	if item.build==FLOOR:
		if item.sha256!=BASE: return "Inconsistent update"
		if FileAccess.get_sha256(base_path)==BASE: return "Up to date"
	# Cross-check repository ownership before trusting any new code.
	var repo:=JSON.new()
	var info:=await fetch(OWNER,65536,5)
	if info.is_empty() or repo.parse(info.get_string_from_utf8())!=OK or not repo.data is Dictionary or repo.data.get("id")!=REPO_ID:
		return "Publisher check unavailable"
	total=item.bytes
	var bytes:=await fetch(FEED+"game.pck",total,60)
	total=0
	if not install(item,bytes): return "Patch incomplete"
	return "Update installed"

func start():
	var result:=await update()
	var active:=installed()
	var path:=base_path
	var build:=FLOOR
	var expected:=BASE
	if not active.is_empty() and (active[0].build>FLOOR or FileAccess.get_sha256(base_path)!=BASE):
		path=active[0].path
		build=active[0].build
		expected=active[0].sha256
	print("Eldryth • ",result," • build ",build)
	if FileAccess.get_sha256(path)!=expected or not ProjectSettings.load_resource_pack(path):
		stop("Game files damaged. Reopen online to repair.")
		return
	status.text=result+"   •   Starting Eldryth"
	for i in range(2,active.size()):
		DirAccess.remove_absolute(active[i].path)
	if get_tree().change_scene_to_file("res://main.tscn")!=OK:
		stop("Unable to start Eldryth. Check your installation.")

func stop(message:String):
	status.text=message
	push_error(message)
	if DisplayServer.get_name()=="headless": get_tree().quit(2)
