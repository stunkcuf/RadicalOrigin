extends Control
# This signed-by-content patch is read by the existing installed launcher.
# Every pack is pinned by size and SHA-256 and fetched through the existing invite.
const GAME_HASH="b26e3969487d296906089040d2222b1ec270b9b56fb34d2f5e5e3c48c9219cc3"
const GAME_BYTES=143991700
const GAME_BUILD=3138
const TRAIL_HASH="c52d010a65d319ed3042c89a339fe423eb05e2269a400243ae1e510ba827baf8"
const TRAIL_BYTES=52369928
const PATCH_BUILD=3137
const PATCH_HASH="3327b095afc934ee88816a8f7b9a508bd91d4c31af633676f66a964f43b5ea70"
const PATCH_BYTES=97020536
var active_size:=1
var active_build:=GAME_BUILD
const ORIGIN="https://radical-origins-eldryth.mychal-bert.workers.dev"
const FIELD_HASH="cdb188e869effd19641b96eef7002d660ee2c288b23dbc5abc7f7fbb00936bf4"
const FIELD_BYTES=82105100
const ENCOUNTERS_HASH="0a9b40d61b0e8715c5a751e3cc6607c33ea3d7ed7ed649a136009bc30ad53f64"
const ENCOUNTERS_BYTES=144970692
const TUNING_HASH="26e14ee83f13256ffe194dc284b46734cbac4e37b538b5cec1f8ea76964f78ae"
const CACHE="user://eldryth-content"
var status:Label
var transfer:HTTPRequest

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
	status.text="Preparing Eldryth 0.31.41"
	status.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	status.add_theme_font_size_override("font_size",20)
	box.add_child(status)
	start.call_deferred()

func _process(_delta):
	if is_instance_valid(transfer):
		status.text="Updating %s   %d%%" % ["encounters" if active_build==3141 else "quests" if active_build==3140 else "characters" if active_build==PATCH_BUILD else "trails" if active_size==TRAIL_BYTES else "world",clampi(transfer.get_downloaded_bytes()*100/active_size,0,100)]

func valid_token(value:Variant)->bool:
	if not value is String or value.length()!=64: return false
	for c in value:
		if c not in "0123456789abcdef": return false
	return true

func check(path:String,hash_:String,bytes_:int)->bool:
	var file:=FileAccess.open(path,FileAccess.READ)
	if file==null: return false
	var ok:=file.get_length()==bytes_ and file.get_buffer(4).get_string_from_ascii()=="GDPC"
	file.close()
	return ok and FileAccess.get_sha256(path)==hash_

func stop(message:String):
	status.text=message
	push_error(message)
	if DisplayServer.get_name()=="headless":get_tree().quit(2)

func start():
	var invite:Variant=Engine.get_meta("eldryth_invite","")
	if not valid_token(invite):
		stop("Open Eldryth with your existing invited launcher.")
		return
	if DirAccess.make_dir_recursive_absolute(CACHE)!=OK:
		stop("Unable to open game storage. Check free disk space.")
		return
	var base:String=await obtain(GAME_BUILD,GAME_HASH,GAME_BYTES,invite)
	if base.is_empty():return
	var patch:String=await obtain(PATCH_BUILD,PATCH_HASH,PATCH_BYTES,invite)
	if patch.is_empty():return
	var trails:String=await obtain(GAME_BUILD,TRAIL_HASH,TRAIL_BYTES,invite)
	if trails.is_empty():return
	var field:String=await obtain(3140,FIELD_HASH,FIELD_BYTES,invite)
	if field.is_empty():return
	var encounters:String=await obtain(3141,ENCOUNTERS_HASH,ENCOUNTERS_BYTES,invite)
	if encounters.is_empty():return
	status.text="Starting Eldryth…"
	# The small final script layer is delivered in this bridge.
	var delta:=CACHE.path_join("%d-%s.pck"%[3141,TUNING_HASH])
	if not FileAccess.file_exists(delta) or FileAccess.get_sha256(delta)!=TUNING_HASH:
		var tmp:=delta+".%d.tmp"%OS.get_process_id()
		var out:=FileAccess.open(tmp,FileAccess.WRITE)
		if out==null:
			stop("Could not save the update. Check free disk space.")
			return
		out.store_buffer(FileAccess.get_file_as_bytes("res://client.bin"))
		out.close()
		if FileAccess.get_sha256(tmp)!=TUNING_HASH or DirAccess.rename_absolute(tmp,delta)!=OK:
			DirAccess.remove_absolute(tmp)
			stop("Client verification failed. Reopen the launcher.")
			return
	if FileAccess.get_sha256(delta)!=TUNING_HASH or not ProjectSettings.load_resource_pack(base,true) or not ProjectSettings.load_resource_pack(patch,true) or not ProjectSettings.load_resource_pack(trails,true) or not ProjectSettings.load_resource_pack(field,true) or not ProjectSettings.load_resource_pack(encounters,true) or not ProjectSettings.load_resource_pack(delta,true):
		stop("Game files failed to load. Reopen Eldryth.")
		return
	var next:=ResourceLoader.load("res://main.tscn","PackedScene",ResourceLoader.CACHE_MODE_IGNORE_DEEP) as PackedScene
	if next==null:
		stop("Game scene failed to load.")
		return
	print("Eldryth content verified • build ",3141)
	if get_tree().change_scene_to_packed(next)!=OK:
		stop("Unable to start Eldryth.")


func obtain(build:int,hash_:String,bytes_:int,invite:String)->String:
	active_size=bytes_
	active_build=build
	var path:=CACHE.path_join("%d-%s.pck"%[build,hash_])
	if not check(path,hash_,bytes_):
		var tmp:=path+".%d.tmp"%OS.get_process_id()
		DirAccess.remove_absolute(tmp)
		transfer=HTTPRequest.new()
		add_child(transfer)
		transfer.max_redirects=0
		transfer.timeout=600
		transfer.accept_gzip=false
		transfer.body_size_limit=bytes_
		transfer.download_file=tmp
		if transfer.request(ORIGIN+"/test-client/"+hash_,["Authorization: Bearer "+invite,"User-Agent: Eldryth-Update/2"])!=OK:
			transfer.queue_free()
			transfer=null
			stop("Could not start the update. Reopen Eldryth online.")
			return ""
		var response:Array=await transfer.request_completed
		transfer.queue_free()
		transfer=null
		status.text="Verifying game files…"
		if response[0]!=HTTPRequest.RESULT_SUCCESS or response[1]!=200 or not check(tmp,hash_,bytes_):
			DirAccess.remove_absolute(tmp)
			stop("Update incomplete. Reopen Eldryth online to retry.")
			return ""
		if FileAccess.file_exists(path):DirAccess.remove_absolute(path)
		if DirAccess.rename_absolute(tmp,path)!=OK:
			DirAccess.remove_absolute(tmp)
			stop("Unable to install game files.")
			return ""
	return path

