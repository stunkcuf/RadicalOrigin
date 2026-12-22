extends Control
# This signed-by-content patch is read by the existing installed launcher.
# It pins one full game revision at the existing authenticated test realm.
const GAME_HASH="6845e5356b34c2644cadc440a5ef7d3ac2ad2d44741bf1e5b8a119566828035b"
const GAME_BYTES=137803616
const GAME_BUILD=3133
const CLIENT_BUILD=3134
const PATCH_HASH="6d9c99d749126101b89c6930ef4e3c7e4bb89e620fdd458c332c92296ce79232"
const ORIGIN="https://radical-origins-eldryth.mychal-bert.workers.dev"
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
	status.text="Preparing Eldryth 0.31.34"
	status.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	status.add_theme_font_size_override("font_size",20)
	box.add_child(status)
	start.call_deferred()

func _process(_delta):
	if is_instance_valid(transfer):
		status.text="Updating Eldryth   %d%%" % clampi(transfer.get_downloaded_bytes()*100/GAME_BYTES,0,100)

func valid_token(value:Variant)->bool:
	if not value is String or value.length()!=64: return false
	for c in value:
		if c not in "0123456789abcdef": return false
	return true

func check(path:String)->bool:
	var file:=FileAccess.open(path,FileAccess.READ)
	if file==null: return false
	var ok:=file.get_length()==GAME_BYTES and file.get_buffer(4).get_string_from_ascii()=="GDPC"
	file.close()
	return ok and FileAccess.get_sha256(path)==GAME_HASH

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
	var path:=CACHE.path_join("%d-%s.pck"%[GAME_BUILD,GAME_HASH])
	if not check(path):
		var tmp:=path+".%d.tmp"%OS.get_process_id()
		DirAccess.remove_absolute(tmp)
		transfer=HTTPRequest.new()
		add_child(transfer)
		transfer.max_redirects=0
		transfer.timeout=600
		transfer.accept_gzip=false
		transfer.body_size_limit=GAME_BYTES
		transfer.download_file=tmp
		if transfer.request(ORIGIN+"/test-client/"+GAME_HASH,["Authorization: Bearer "+invite,"User-Agent: Eldryth-Update/2"])!=OK:
			transfer.queue_free()
			transfer=null
			stop("Could not start the update. Reopen Eldryth online.")
			return
		var response:Array=await transfer.request_completed
		transfer.queue_free()
		transfer=null
		status.text="Verifying game files…"
		if response[0]!=HTTPRequest.RESULT_SUCCESS or response[1]!=200 or not check(tmp):
			DirAccess.remove_absolute(tmp)
			stop("Update incomplete. Reopen Eldryth online to retry.")
			return
		if FileAccess.file_exists(path):DirAccess.remove_absolute(path)
		if DirAccess.rename_absolute(tmp,path)!=OK:
			DirAccess.remove_absolute(tmp)
			stop("Unable to install game files.")
			return
	status.text="Starting Eldryth…"
	# The installed launcher authenticates this bridge. Keep the script-only
	# update separate from the invited 3133 media and mount it last.
	var delta:=CACHE.path_join("%d-%s.pck"%[CLIENT_BUILD,PATCH_HASH])
	if not FileAccess.file_exists(delta) or FileAccess.get_sha256(delta)!=PATCH_HASH:
		var temp:=delta+".%d.tmp"%OS.get_process_id()
		var out:=FileAccess.open(temp,FileAccess.WRITE)
		if out==null:
			stop("Unable to write the client update.")
			return
		out.store_buffer(FileAccess.get_file_as_bytes("res://client.bin"))
		out.close()
		if FileAccess.get_sha256(temp)!=PATCH_HASH or DirAccess.rename_absolute(temp,delta)!=OK:
			DirAccess.remove_absolute(temp)
			stop("Client verification failed. Reopen the launcher.")
			return
	if FileAccess.get_sha256(delta)!=PATCH_HASH or not ProjectSettings.load_resource_pack(path,true) or not ProjectSettings.load_resource_pack(delta,true):
		stop("Game files failed to load. Reopen Eldryth.")
		return
	var next:=ResourceLoader.load("res://main.tscn","PackedScene",ResourceLoader.CACHE_MODE_IGNORE_DEEP) as PackedScene
	if next==null:
		stop("Game scene failed to load.")
		return
	print("Eldryth content verified • build ",CLIENT_BUILD)
	if get_tree().change_scene_to_packed(next)!=OK:
		stop("Unable to start Eldryth.")

