extends SceneTree
func _initialize():
	var args:=OS.get_cmdline_user_args()
	if args.size()!=7 or args[5]!="--isolated-local-qa" or args[6]!="--self-test" or not OS.get_environment("XDG_DATA_HOME").contains("roster-play-"):quit(3);return
	for i in 5:
		if not ProjectSettings.load_resource_pack(args[i],true):quit(2);return
	if load("res://release_info.gd").BUILD!=3141:quit(2);return
	change_scene_to_file.call_deferred("res://main.tscn")
