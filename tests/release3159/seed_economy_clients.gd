extends SceneTree
const Store=preload("res://realm_store.gd")
const Secure=preload("res://eldryth_secure.gd")
func _initialize():
	if not OS.get_environment("XDG_DATA_HOME").contains("economy-qa-") or not "--isolated-local-qa" in OS.get_cmdline_user_args():quit(4);return
	var file:="user://radical_realm_127_0_0_1_24781.json"
	if FileAccess.file_exists(file) or not Store.atomic_json(file,{"version":17,"profiles":{}}):quit(3);return
	var s:=Store.new()
	if not s.open(file) or s.disk_version!=17:quit(2);return
	for i in [1,2]:
		var key=Secure.pass_key(("a" if i==1 else "b").repeat(32))
		if s.create("Interrupt QA "+str(i),0,1 if i==1 else 0,key).is_empty():quit(3);return
	var next:=s.profiles.duplicate(true)
	for p in next.values():p.supplies=[12,6,0] if p.name.ends_with("1") else [0,0,0]
	if not s.persist(next):quit(3);return
	print("Prepared two synthetic, disposable existing characters in isolated v17 ledger.")
	quit(0)
