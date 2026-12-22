extends SceneTree
const Store=preload("res://realm_store.gd")
func _initialize():
	var args:=OS.get_cmdline_user_args()
	if not OS.get_environment("XDG_DATA_HOME").contains("story-pact-isolated-recovery") or args.size()!=1:quit(3);return
	var store:=Store.new()
	if not store.open("user://ledger.json") or store.disk_version!=17:quit(4);return
	for profile in store.profiles.values():
		var aether:=2 if profile.name=="Support Rowan" else 3
		if profile.aether!=aether or profile.advancement[0]!=(75 if aether==2 else 125) or profile.supplies[1]!=3 or not profile.story[0]&2048:quit(5);return
		if profile.supplies[0]!=(1 if args[0]=="forward" and profile.name=="Support Aster" else 0):quit(6);return
	if args[0]=="recovery":
		for hash_ in store.profiles:
			if store.profiles[hash_].name=="Support Aster":
				if store.transact(hash_,"gather_dawnleaf").is_empty():quit(7);return
	print("PASS: ",args[0]," v17 durable story seals, exact rewards, and subsequent ordinary gathering preserved")
	quit()
