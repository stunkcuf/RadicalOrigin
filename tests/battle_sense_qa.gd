extends SceneTree

func _initialize():
	if not "--isolated-local-qa" in OS.get_cmdline_user_args():
		quit(2)
		return
	var sense=load("res://battle_sense.gd")
	var combat=load("res://enemy_combat.gd")
	var hero:={"p":Vector3.ZERO,"hp":50.,"dodge":0.,"invuln":0.}
	var lane:={"cast":combat.cast("beam",Vector3(0,0,4),Vector3.ZERO),"wind":.9}
	var swipe:={"cast":combat.cast("swipe",Vector3(0,0,1),Vector3.ZERO),"wind":.65}
	var threats:={1:lane,2:swipe}
	for i in range(32):
		var yaw:float=i*TAU/32.
		var cue:Dictionary=sense.danger(threats,hero,yaw)
		if cue.get("direction",-1)<0 or cue.name!=swipe.cast.name or not "Shift" in cue.advice: quit(3);return
		var landing:Vector3=hero.p+Vector3.FORWARD.rotated(Vector3.UP,yaw-cue.direction*TAU/8.)*3.8
		for foe in threats.values():
			if combat.contains(foe.cast,landing): quit(4);return
	hero.dodge=1.
	if "Shift" in sense.danger(threats,hero,0.).advice: quit(5);return
	hero.invuln=.8
	if sense.danger(threats,hero,0.).name!=lane.cast.name: quit(6);return
	hero.invuln=1.
	if not sense.danger(threats,hero,0.).is_empty(): quit(7);return
	hero.invuln=0.
	var slam:={"cast":combat.cast("warden_slam",Vector3.ZERO,Vector3.ZERO),"wind":1.}
	if sense.danger({3:slam},hero,0.).direction!=-1: quit(8);return
	hero.p=Vector3(14,0,14)
	if not sense.danger(threats,hero,0.).is_empty(): quit(9);return
	hero.p=Vector3.ZERO
	hero.hp=0.
	if not sense.danger(threats,hero,0.).is_empty(): quit(10);return
	var api=load("res://trial_runtime.gd")
	var world=api.World.new()
	if not world.add_player(2,"Flint",2,0) or not world.add_player(3,"Aelia",4,2): quit(11);return
	var fighter:Dictionary=world.players[2]
	var ally:Dictionary=world.players[3]
	fighter.p=Vector3(84,0,18)
	ally.p=fighter.p+Vector3.RIGHT*3.
	ally.hp=0
	var rt=api.new(null)
	rt.frame={"phase":"outpost","players":{0:fighter,3:ally},"hub_fault":false,"foes":{}}
	var prompt:String=rt.prompt()
	ally.p.x+=.01
	var far:String=rt.prompt()
	ally.p.x-=.01
	rt.free()
	if not "Revive Aelia" in prompt or "Revive" in far: quit(12);return
	if not world.action(2,1,5): quit(13);return
	world.step()
	if ally.hp<=0 or fighter.revives!=1: quit(14);return
	print("PASS: three metre revive prompt, no prompt beyond reach, authoritative E rescue")
	print("PASS: overlapping lane and circle, 32 orbits, earliest impact, no clear landing, cooldown, immunity and downed")
	quit()
