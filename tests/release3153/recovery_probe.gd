extends SceneTree
const Store=preload("res://realm_store.gd")
const Story=preload("res://realm_story.gd")
const Release=preload("res://release_info.gd")
func _initialize():
	var s:=Store.new()
	if not s.open("user://story-journey-qa.json"):quit(2);return
	var a:Dictionary={};var b:Dictionary={};var key:String=""
	for k in s.profiles:
		var p:Dictionary=s.profiles[k]
		if p.name=="Journey Hero 2":a=p;key=k
		if p.name=="Journey Hero 3":b=p
	if s.disk_version!=17 or a.is_empty() or b.is_empty() or not a.story[0]&Story.CLAIM or not b.story[0]&Story.CLAIM or not b.story[1]&Story.CLAIM:quit(3);return
	if Release.BUILD==3151:
		if s.transact(key,"gather_dawnleaf").is_empty():quit(4);return
		print("PASS: 3151 reopened 3153 claims and saved subsequent gathering")
	elif Release.BUILD==3153:
		if a.supplies[0]!=1:quit(5);return
		print("PASS: 3153 reopened earlier claims and later 3151 gathering")
	else:quit(6);return
	quit(0)
