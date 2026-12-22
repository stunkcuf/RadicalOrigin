extends SceneTree
func _initialize():
	var args:=OS.get_cmdline_user_args()
	if args.size()!=6 or args[4]!="--isolated-local-qa" or args[5]!="--self-test" or not OS.get_environment("XDG_DATA_HOME").contains("roster-play-"):quit(3);return
	for i in 4:
		if not ProjectSettings.load_resource_pack(args[i],true):quit(2);return
	if load("res://release_info.gd").BUILD!=3140:quit(2);return
	change_scene_to_file.call_deferred("res://main.tscn")
