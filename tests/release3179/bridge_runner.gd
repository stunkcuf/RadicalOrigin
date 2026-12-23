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
	var temp:="user://bridge-flow-3179.pck"
	var file:=FileAccess.open(temp,FileAccess.WRITE)
	if file==null:
		quit(5)
		return
	file.store_buffer(flow)
	file.close()
	if not ProjectSettings.load_resource_pack(temp,true) or load("res://release_info.gd").BUILD!=3179:
		quit(6)
		return
	var source:=FileAccess.get_file_as_string(args[2])
	source=source.replace("extends SceneTree","extends Node\nfunc quit(status:int=0):get_tree().quit(status)")
	source=source.replace("func _initialize():","func _ready():")
	source=source.replace("root.add_child(", "get_tree().root.add_child(")
	var script:=GDScript.new()
	script.source_code=source
	if script.reload()!=OK:
		quit(7)
		return
	print("PASS: exact 3179 bridge embeds verified flow ",bridge.FLOW_HASH)
	root.add_child.call_deferred(script.new())
