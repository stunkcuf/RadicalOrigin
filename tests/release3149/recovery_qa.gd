extends SceneTree
const DB=preload("res://realm_store.gd")
func _initialize():
	if not OS.get_environment("XDG_DATA_HOME").contains("mentor-qa-recovery") or OS.get_cmdline_user_args().size()!=1:quit(3);return
	var mode:=OS.get_cmdline_user_args()[0]
	var db:=DB.new();if not db.open("user://recover.json"):quit(4);return
	for i in range(3):
		var key:=str(i+3).repeat(64)
		var p:Dictionary=db.resume(key).get("profile",{})
		if db.disk_version!=17 or p.is_empty() or p.aether!=3 or p.advancement[0]!=(150 if i==0 else 125) or p.story[0]!=3199:quit(5);return
		if mode=="old":
			if p.supplies!=[0,3,0] or db.transact(key.sha256_text(),"gather_dawnleaf").is_empty():quit(6);return
		elif mode=="forward":
			if p.supplies!=[1,3,0]:quit(7);return
		else:quit(8);return
	print("PASS ",mode,": three independent v17 identities, claimed story, Aether, XP, subsequent ordinary gathering preserved")
	quit()
