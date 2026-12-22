extends SceneTree
func _initialize():
	var args:=OS.get_cmdline_user_args()
	if args.size()!=2 or not ProjectSettings.load_resource_pack(args[0],true):quit(3);return
	var packer:=PCKPacker.new()
	if packer.pck_start(args[1])!=OK:quit(4);return
	var folder:=OS.get_cache_dir().path_join("eldryth-party-support-build")
	DirAccess.make_dir_recursive_absolute(folder)
	for name in ["combat_input","release_info","realm_inventory","realm_wayfinder","trial_hud","trial_runtime","party_panel","party_quest_plan","realm_store","realm_story_pact","realm_charms","realm_journey","realm_story","trial_sim","realm_world"]:
		for ext in [".gdc",".gd.remap"]:
			var dest:String="res://"+name+ext
			var data:PackedByteArray
			if ext==".gd.remap":
				data=('[remap]\n\npath="res://'+name+'.gdc"\n').to_utf8_buffer()
			else:data=FileAccess.get_file_as_bytes(dest)
			if data.is_empty():push_error("Missing "+dest);quit(5);return
			var tmp:=folder.path_join(name+ext)
			var f:=FileAccess.open(tmp,FileAccess.WRITE)
			f.store_buffer(data)
			f.close()
			if packer.add_file(dest,tmp)!=OK:quit(6);return
			print(dest," ",data.size()," ",FileAccess.get_sha256(tmp))
	if packer.flush()!=OK:quit(7);return
	print("Filtered code-only PCK")
	quit()

