extends Control
# This signed-by-content patch is read by the existing installed launcher.
# It pins one full game revision at the existing authenticated test realm.
const GAME_HASH="0410a1920400f3436cbb0e69692ba0593b96bad4664688bb0548ab58347b55a7"
const GAME_BYTES=124928424
const GAME_BUILD=3128
const PATCH_HASH="905aee904b98be51b166ddf132540846a7aa4cf9e8a2a35069f9f5ccab4d84d3"
const PATCH_BYTES=12895032
const PATCH_BUILD=3129
const ORIGIN="https://radical-origins-eldryth.mychal-bert.workers.dev"
const CACHE="user://eldryth-content"
var status:Label
var transfer:HTTPRequest
var transfer_total:=1

func _ready():
	var bg:=ColorRect.new()
	bg.color=Color("#09182b")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var center:=CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var box:=VBoxContainer.new()
	box.add_theme_constant_override("separation",20)
	center.add_child(box)
	var logo:=Label.new()
	logo.text="R A D I C A L   O R I G I N S"
	logo.add_theme_font_size_override("font_size",40)
	logo.add_theme_color_override("font_color",Color("#ffda97"))
	box.add_child(logo)
	status=Label.new()
	status.text="Preparing Eldryth audio update"
	status.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	status.add_theme_font_size_override("font_size",20)
	box.add_child(status)
	start.call_deferred()

func _process(_delta):
	if is_instance_valid(transfer):
		status.text="Updating Eldryth   %d%%" % clampi(transfer.get_downloaded_bytes()*100/transfer_total,0,100)

func valid_token(value:Variant)->bool:
	if not value is String or value.length()!=64: return false
	for c in value:
		if c not in "0123456789abcdef": return false
	return true

func check(path:String,bytes:int,sha:String)->bool:
	var file:=FileAccess.open(path,FileAccess.READ)
	if file==null: return false
	var ok:=file.get_length()==bytes and file.get_buffer(4).get_string_from_ascii()=="GDPC"
	file.close()
	return ok and FileAccess.get_sha256(path)==sha

func stop(message:String):
	status.text=message
	push_error(message)
	if DisplayServer.get_name()=="headless":get_tree().quit(2)

func fetch_pack(build:int,sha:String,bytes:int,invite:String)->String:
	var path:=CACHE.path_join("%d-%s.pck"%[build,sha])
	if check(path,bytes,sha):return path
	var tmp:=path+".%d.tmp"%OS.get_process_id()
	DirAccess.remove_absolute(tmp)
	transfer_total=bytes
	transfer=HTTPRequest.new()
	add_child(transfer)
	transfer.max_redirects=0
	transfer.timeout=600
	transfer.accept_gzip=false
	transfer.body_size_limit=bytes
	transfer.download_file=tmp
	if transfer.request(ORIGIN+"/test-client/"+sha,["Authorization: Bearer "+invite,"User-Agent: Eldryth-Update/2"])!=OK:
		transfer.queue_free()
		transfer=null
		DirAccess.remove_absolute(tmp)
		return ""
	var response:Array=await transfer.request_completed
	transfer.queue_free()
	transfer=null
	status.text="Verifying game files…"
	if response[0]!=HTTPRequest.RESULT_SUCCESS or response[1]!=200 or not check(tmp,bytes,sha):
		DirAccess.remove_absolute(tmp)
		return ""
	if FileAccess.file_exists(path):DirAccess.remove_absolute(path)
	if DirAccess.rename_absolute(tmp,path)!=OK:
		DirAccess.remove_absolute(tmp)
		return ""
	return path

func start():
	var invite:Variant=Engine.get_meta("eldryth_invite","")
	if not valid_token(invite):
		stop("Open Eldryth with your existing invited launcher.")
		return
	if DirAccess.make_dir_recursive_absolute(CACHE)!=OK:
		stop("Unable to open game storage. Check free disk space.")
		return
	var base:=await fetch_pack(GAME_BUILD,GAME_HASH,GAME_BYTES,invite)
	var patch:=""
	if not base.is_empty():patch=await fetch_pack(PATCH_BUILD,PATCH_HASH,PATCH_BYTES,invite)
	if base.is_empty() or patch.is_empty():
		stop("Update incomplete. Reopen Eldryth online to retry.")
		return
	status.text="Starting Eldryth…"
	# Verify both before mounting either. The authority and base remain 3128.
	if not ProjectSettings.load_resource_pack(base,true) or not ProjectSettings.load_resource_pack(patch,true):
		stop("Game files failed to load. Reopen Eldryth.")
		return
	var next:=ResourceLoader.load("res://main.tscn","PackedScene",ResourceLoader.CACHE_MODE_IGNORE_DEEP) as PackedScene
	if next==null:
		stop("Game scene failed to load.")
		return
	print("Eldryth content verified • build ",GAME_BUILD," • audio patch ",PATCH_BUILD)
	if get_tree().change_scene_to_packed(next)!=OK:stop("Unable to start Eldryth.")
