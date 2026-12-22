extends SceneTree
func _initialize():
	var args:=OS.get_cmdline_user_args()
	if not OS.get_environment("XDG_DATA_HOME").contains("roster-play-") or not "--isolated-local-qa" in args:quit(3);return
	if not ProjectSettings.load_resource_pack(args[0],true):quit(2);return
	if not ProjectSettings.load_resource_pack(args[1],true):quit(2);return
	if not ProjectSettings.load_resource_pack(args[2],true):quit(2);return
	if not ProjectSettings.load_resource_pack(args[3],true):quit(2);return
	if not ProjectSettings.load_resource_pack(args[4],true):quit(2);return
	if load("res://release_info.gd").BUILD!=3142:quit(2);return
	var source:=FileAccess.get_file_as_string(args[5]).replace("preload(\"fixtures/","preload(\""+args[5].get_base_dir()+"/fixtures/")
	var code:=GDScript.new()
	code.source_code=source.replace("extends SceneTree","extends Node\n@onready var root=get_tree().root\nfunc quit(status:int=0):get_tree().quit(status)\nfunc create_timer(secs:float):return get_tree().create_timer(secs)").replace("func _initialize():","func _ready():").replace("await process_frame","await get_tree().process_frame")
	if code.reload()!=OK:quit(2);return
	root.add_child.call_deferred(code.new())
