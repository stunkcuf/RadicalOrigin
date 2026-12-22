extends SceneTree
func _initialize():run.call_deferred()
func run():
	var args:=OS.get_cmdline_user_args()
	if not OS.get_environment("XDG_DATA_HOME").contains("combat-flow-isolated"):quit(3);return
	var bridge=load("res://release_bridge.gd").new()
	DirAccess.make_dir_recursive_absolute(bridge.CACHE)
	var flow:String=bridge.install_flow()
	if flow.is_empty():quit(4);return
	bridge.free()
	if not ProjectSettings.load_resource_pack(args[args.find("--mount")+1],true) or not ProjectSettings.load_resource_pack(flow,true):quit(5);return
	print("Exact embedded client ",load("res://release_info.gd").BUILD," mounted for campaign regression")
	root.add_child(load("res://main.tscn").instantiate())
