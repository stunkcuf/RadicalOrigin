extends SceneTree

# Two newly created mages. One stops on the south road, one skirts the
# spires to the west and walks to the crossing. No level or quest set-up.
func _initialize():
	var api=load("res://trial_runtime.gd")
	var realm=api.World.new()
	if not realm.add_player(2,"Road",0,1) or not realm.add_player(3,"Detour",0,1): quit(1);return
	var direct:Dictionary=realm.players[2]
	var scout:Dictionary=realm.players[3]
	var goals:=[Vector3(-18,0,16),Vector3(-18,0,79),api.Sim.PASSES[3]]
	var goal:=0
	var cast_seen:=false
	for seq in range(1,530):
		var v:Vector3=api.Sim.HUNTS[2]-direct.p
		var d:Vector3=goals[goal]-scout.p
		if d.length()<.6 and goal<2: goal+=1
		if not realm.movement(2,seq,Vector2(v.x,v.z).normalized() if v.length()>.5 and direct.hp>0 else Vector2.ZERO): quit(2);return
		if not realm.movement(3,seq,Vector2(d.x,d.z).normalized() if d.length()>.5 else Vector2.ZERO): quit(3);return
		realm.step()
		for e in realm.zones[0].foes.values():
			if e.site==2 and not e.cast.is_empty(): cast_seen=true
	if not cast_seen or direct.hp>0 or scout.hp!=scout.max_hp or scout.p.distance_to(goals[2])>1.:
		push_error("Expected danger and safe detour, hp "+str(direct.hp)+" "+str(scout.hp)+" scout "+str(scout.p));quit(4);return
	if not realm.action(2,1,5): quit(5);return
	realm.step()
	if direct.hp!=direct.max_hp: quit(6);return
	realm.close()
	print("PASS: fresh hero standing in Cinder Crown territory was downed by telegraphed attacks and recovered. Peer reached south crossing on foot at full HP.")
	quit()
