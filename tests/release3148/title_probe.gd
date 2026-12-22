extends SceneTree
func _initialize():run.call_deferred()
func run():
	var args:=OS.get_cmdline_user_args()
	var bridge=load("res://release_bridge.gd").new()
	DirAccess.make_dir_recursive_absolute(bridge.CACHE)
	var f:String=bridge.install_flow();bridge.free()
	if f.is_empty() or not ProjectSettings.load_resource_pack(args[0],true) or not ProjectSettings.load_resource_pack(f,true):quit(2);return
	var game=load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	await process_frame
	var text_:Array=[]
	for l in root.find_children("*","Label",true,false):
		if String(l.text).contains("Build 3148"):text_.append(l.text)
	print("Running title label: ",text_)
	game.queue_free()
	await process_frame
	quit(0 if not text_.is_empty() else 2)
