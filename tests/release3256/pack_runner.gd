extends SceneTree

func _initialize():
	var args:=OS.get_cmdline_user_args()
	if args.size()<3 or not "--isolated-local-qa" in args:
		quit(2)
		return
	if not ProjectSettings.load_resource_pack(args[0],true):
		quit(3)
		return
	var release=load("res://release_info.gd")
	if release==null or release.BUILD!=3256:
		quit(4)
		return
	var source:=FileAccess.get_file_as_string(args[1])
	source=source.replace("extends SceneTree","extends Node\nfunc quit(status:int=0):get_tree().quit(status)")
	source=source.replace("func _initialize():","func _ready():")
	source=source.replace("root.add_child(", "get_tree().root.add_child(")
	source=source.replace("root.find_children(", "get_tree().root.find_children(").replace("await process_frame", "await get_tree().process_frame").replace("await create_timer(", "await get_tree().create_timer(")
	var script:=GDScript.new()
	script.source_code=source
	if script.reload()!=OK:
		quit(5)
		return
	root.add_child.call_deferred(script.new())
