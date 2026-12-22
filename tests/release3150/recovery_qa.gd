extends SceneTree
const DB=preload("res://realm_store.gd")
func _initialize():
	var mode:=OS.get_cmdline_user_args()
	if mode.size()!=1 or not OS.get_environment("XDG_DATA_HOME").contains("route-qa-recovery"):quit(3);return
	var db:=DB.new()
	if not db.open("user://recover.json"):quit(4);return
	var key:="7".repeat(64)
	var p:Dictionary=db.resume(key).get("profile",{})
	if p.is_empty() or db.disk_version!=17 or p.story[0]&DB.Sim.Story.TALK==0:quit(5);return
	if mode[0]=="old":
		if db.transact(key.sha256_text(),"gather_dawnleaf").is_empty():quit(6);return
	elif p.supplies[0]!=1:quit(7);return
	print("PASS ",mode[0]," v17 existing story conversation and supplies")
	quit()
