extends SceneTree
func _initialize():
	var args:=OS.get_cmdline_user_args()
	if args.size()!=3:quit(2);return
	var file_list:Variant=JSON.parse_string(FileAccess.get_file_as_string(args[1]))
	if not file_list is Array:quit(3);return
	var packer:=PCKPacker.new()
	if packer.pck_start(args[2],32)!=OK:quit(4);return
	for filename in file_list:
		if packer.add_file("res://"+filename,args[0].path_join(filename))!=OK:quit(5);return
	if packer.flush()!=OK:quit(6);return
	print("Godot packed ",file_list.size()," exact exported resource entries")
	quit()
