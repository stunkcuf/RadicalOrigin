extends SceneTree
const DB=preload("res://realm_store.gd")
const C=DB.Charms
func _initialize():
	if not OS.get_environment("XDG_DATA_HOME").contains("charm-attunement-recovery") or OS.get_cmdline_user_args().size()!=1:quit(3);return
	var mode:=OS.get_cmdline_user_args()[0]
	var db:=DB.new();if not db.open("user://recover.json"):quit(4);return
	var key:="7".repeat(64)
	var p:Dictionary=db.resume(key).get("profile",{})
	if db.disk_version!=17 or p.is_empty() or p.aether!=4 or p.advancement[0]!=150 or p.story[0]!=3199 or p.story[1]!=3327 or C.current(p)!=1:quit(5);return
	if mode=="old":
		# A later ordinary action during compatible recovery must be retained.
		if p.supplies!=[0,6,1] or db.transact(key.sha256_text(),"gather_dawnleaf").is_empty():quit(6);return
	elif mode=="forward":
		if p.supplies!=[1,6,1] or C.rank(p,1)!=3:quit(7);return
	else:quit(8);return
	print("PASS ",mode,": v17 identity, both seals, reward, selected charm, stock preserved")
	quit()
