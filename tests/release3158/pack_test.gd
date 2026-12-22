extends SceneTree
func _initialize():
	var a:=OS.get_cmdline_user_args()
	if a.size()!=4 or not a.has("--isolated-local-qa"):quit(2);return
	if not ProjectSettings.load_resource_pack(a[0],true):quit(3);return
	var bridge=load("res://release_bridge.gd")
	var bytes:=FileAccess.get_file_as_bytes("res://flow.bin")
	var hash_:String=FileAccess.get_sha256("res://flow.bin")
	if bridge==null or bytes.size()!=bridge.FLOW_BYTES or hash_!=bridge.FLOW_HASH:quit(4);return
	var temp:="user://qa-3158-flow.pck"
	var file:=FileAccess.open(temp,FileAccess.WRITE)
	if file==null:quit(5);return
	file.store_buffer(bytes);file.close()
	if not ProjectSettings.load_resource_pack(a[1],true) or not ProjectSettings.load_resource_pack(temp,true):quit(6);return
	if load("res://release_info.gd").BUILD!=3158 or load("res://realm_party_expedition.gd").FORGE_FEATURE!=370583:quit(7);return
	var source:=FileAccess.get_file_as_string(a[2]).replace("extends SceneTree","extends Node\nfunc quit(status:int=0):get_tree().quit(status)").replace("func _initialize():","func _ready():")
	var code:=GDScript.new();code.source_code=source
	if code.reload()!=OK:quit(8);return
	print("PASS exact embedded bridge flow ",hash_," • build 3158; preserved ForgeBound capability")
	root.add_child.call_deferred(code.new())

