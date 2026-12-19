extends SceneTree
const H=preload("res://trial_hud.gd")
const S=preload("res://trial_sim.gd")

func _initialize(): call_deferred("run")
func fail(why:String): push_error(why);quit(2)
func run():
	if not "--isolated-local-qa" in OS.get_cmdline_user_args() or not OS.get_environment("XDG_DATA_HOME").contains("route-test-"): fail("Isolated QA required");return
	for view in [Vector2(1280,720),Vector2(960,540),Vector2(800,600),Vector2(1920,1080)]:
		for count in [4,5]:
			var last:=Rect2()
			for i in range(count):
				var r:=H.action_rect(view,i,count)
				if not Rect2(Vector2.ZERO,view).encloses(r) or (i>0 and last.intersects(r)) or r.end.y!=view.y-21:fail("Bar geometry");return
				last=r
	for style in range(4):
		for i in range(5):
			if H.ability_name(style,i).is_empty() or H.ability_help(style,i).is_empty():fail("Skill description");return
	var me:={"hp":100.,"max_hp":110.,"p":Vector3.ZERO}
	var enemies:={5:{"hp":130.,"p":Vector3(12,0,0)}}
	if not H.field_hint(me,[],enemies,false,true,true,"story",S.Story.EMPTY).contains("Tab"):fail("Target hint");return
	if not H.field_hint(me,[2,1,0],enemies,true,true,true,"story",S.Story.EMPTY).contains("forge"):fail("Brew hint");return
	if not H.field_hint(me,[1,0,0],{},false,false,false,"free",[]).contains("Sunresin"):fail("Gather hint");return
	me.hp=20.
	if not H.field_hint(me,[0,0,1],{},false,true,true,"free",[]).contains("5"):fail("Tonic hint");return
	me.hp=0.
	if not H.field_hint(me,[2,1,0],enemies,false,true,true,"story",S.Story.EMPTY).is_empty():fail("Downed hint");return
	me.hp=110.
	me.p=Vector3(0,0,180)
	if not H.field_hint(me,[],{},false,false,true,"free",[]).contains("U twice") or not H.field_hint(me,[],{},false,false,false,"free",[]).is_empty():fail("Return compatibility");return
	me.p=Vector3.ZERO
	if not H.field_hint(me,[],{},false,false,false,"story",S.Story.EMPTY).contains("own adventure") or not H.field_hint(me,[],{},false,false,false,"free",S.Story.EMPTY).is_empty():fail("Optional story");return
	print("PASS: 4 resolutions, 4/5 non-overlapping slots, class/ability descriptions, snapshot-driven tips, opt-out and older-authority compatibility")
	quit()
