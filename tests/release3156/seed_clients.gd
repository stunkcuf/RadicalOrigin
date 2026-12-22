extends SceneTree
const Store=preload("res://realm_store.gd")
const Story=preload("res://realm_story.gd")
const Secure=preload("res://eldryth_secure.gd")
func _initialize():
	var s:=Store.new()
	if not s.open("user://radical_realm_127_0_0_1_24781.json") or s.disk_version!=17:quit(2);return
	for i in [1,2]:
		var key=Secure.pass_key(("a" if i==1 else "b").repeat(32))
		var found:=""
		for h in s.profiles:
			if s.profiles[h].name=="Focus QA "+str(i):found=h;break
		if found.is_empty():quit(3);return
		var copy:=s.profiles.duplicate(true)
		copy[found].story[0]=Story.complete(0)|Story.TALK
		for j in range(2,6):copy[found].story[j]=Story.complete(j)|Story.TALK|Story.CLAIM
		if not s.persist(copy):quit(4);return
	print("Prepared two existing synthetic characters in v17 test ledger")
	quit(0)
