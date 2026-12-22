extends SceneTree

func _initialize():
	var args:=OS.get_cmdline_user_args()
	if args.size()!=2:quit(2);return
	if not ProjectSettings.load_resource_pack(args[0],true):quit(3);return
	var bridge=load("res://release_bridge.gd")
	var bytes:=FileAccess.get_file_as_bytes("res://flow.bin")
	if bridge==null or bytes.size()!=591980:quit(4);return
	var temp:="user://3153-flow.pck"
	var file:=FileAccess.open(temp,FileAccess.WRITE)
	if file==null:quit(5);return
	file.store_buffer(bytes);file.close()
	if not ProjectSettings.load_resource_pack(args[1],true) or not ProjectSettings.load_resource_pack(temp,true):quit(6);return
	var release=load("res://release_info.gd")
	var mission=load("res://realm_story_pact.gd")
	if release==null or mission==null or release.BUILD!=3153 or mission.JOURNEY_FEATURE!=370625 or mission.JOURNEY_BUILD!=3153:quit(7);return
	DirAccess.remove_absolute(ProjectSettings.globalize_path(temp))
	print("PASS: exact bridge embeds 3153 overlay and mounts it over the 3151 cumulative game")
	quit(0)
