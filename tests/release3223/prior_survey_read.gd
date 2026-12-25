extends SceneTree
func _initialize():
	var a:=OS.get_cmdline_user_args()
	if a.size()!=2 or not ProjectSettings.load_resource_pack(a[0],true):quit(2);return
	var survey=load("res://realm_survey.gd").new()
	var before:=FileAccess.get_sha256(a[1])
	if not survey.open(a[1]) or FileAccess.get_sha256(a[1])!=before:quit(3);return
	print("PASS: previous exact pack non-writing read of new optional camp visit field")
	quit()
