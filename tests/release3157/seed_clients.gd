extends SceneTree
const Store=preload("res://realm_store.gd")
const Secure=preload("res://eldryth_secure.gd")
func _initialize():
	var s:=Store.new()
	if not s.open("user://radical_realm_127_0_0_1_24781.json") or s.disk_version!=17:quit(2);return
	for i in [1,2]:
		var key=Secure.pass_key(("a" if i==1 else "b").repeat(32))
		if s.create("Interrupt QA "+str(i),0,1 if i==1 else 0,key).is_empty():quit(3);return
	print("Prepared two existing synthetic characters in v17 test ledger")
	quit(0)
