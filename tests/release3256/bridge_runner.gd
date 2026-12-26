extends SceneTree

func _initialize():
	var args:=OS.get_cmdline_user_args()
	if args.size()<4 or not "--isolated-local-qa" in args:
		quit(2)
		return
	if not ProjectSettings.load_resource_pack(args[0],true) or not ProjectSettings.load_resource_pack(args[1],true):
		quit(3)
		return
	var bridge=load("res://release_bridge.gd")
	var flow:=FileAccess.get_file_as_bytes("res://flow.bin")
	if bridge==null or flow.size()!=bridge.FLOW_BYTES or FileAccess.get_sha256("res://flow.bin")!=bridge.FLOW_HASH:
		quit(4)
		return
	var installer=bridge.new()
	if DirAccess.make_dir_recursive_absolute(installer.CACHE)!=OK:
		installer.free()
		quit(5)
		return
	var corrupt:=String(installer.CACHE).path_join("3216-%s.pck"%installer.FLOW_HASH)
	var file:=FileAccess.open(corrupt,FileAccess.WRITE)
	if file==null:
		installer.free()
		quit(5)
		return
	file.store_string("bad cache")
	file.close()
	var temp:String=installer.install_flow()
	if temp!=corrupt or not installer.check(temp,installer.FLOW_HASH,installer.FLOW_BYTES) or installer.install_flow()!=temp:
		installer.free()
		quit(5)
		return
	installer.free()
	if not ProjectSettings.load_resource_pack(temp,true) or load("res://release_info.gd").BUILD!=3256:
		quit(6)
		return
	var source:=FileAccess.get_file_as_string(args[2])
	source=source.replace("extends SceneTree","extends Node\nfunc quit(status:int=0):get_tree().quit(status)")
	source=source.replace("func _initialize():","func _ready():")
	source=source.replace("root.add_child(", "get_tree().root.add_child(")
	source=source.replace("root.find_children(", "get_tree().root.find_children(").replace("await process_frame", "await get_tree().process_frame").replace("await create_timer(", "await get_tree().create_timer(")
	var script:=GDScript.new()
	script.source_code=source
	if script.reload()!=OK:
		quit(7)
		return
	print("PASS: exact 3256 bridge embeds verified flow ",bridge.FLOW_HASH)
	root.add_child.call_deferred(script.new())
