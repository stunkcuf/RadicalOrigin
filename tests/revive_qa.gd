extends SceneTree
const S=preload("res://trial_sim.gd")
const W=preload("res://realm_world.gd")
func _initialize(): call_deferred("run")
func check(ok:bool,message:String)->bool:
	if not ok: push_error(message);quit(2)
	return ok
func run():
	if not check("--isolated-local-qa" in OS.get_cmdline_user_args(),"Fresh QA required"): return
	var world:=W.new()
	var ids:=[2,2147483647,4,9]
	for id in ids:
		if not check(world.add_player(id,"Hero"+str(id),0,0),"Add hero"):return
	var sim:RefCounted=world.zones[0]
	var me:Dictionary=world.players[2]
	var high:Dictionary=world.players[2147483647]
	var near:Dictionary=world.players[4]
	var far:Dictionary=world.players[9]
	# The hearth previously swallowed use even when a fallen hero was nearby.
	me.p=Vector3(0,0,13)
	high.p=me.p+Vector3(2,0,0);high.hp=0.
	near.p=me.p+Vector3(1,0,0);near.hp=0.
	far.p=me.p+Vector3(4,0,0);far.hp=0.
	if not check(S.Revive.nearest(me,sim.players,sim.combat_line_clear).id==4,"Nearest, not insertion order"):return
	var code:=S.Revive.encode(high.id)
	if not check(S.Revive.decode(code)==high.id and S.Target.decode(code)==Vector2i.ZERO and S.Revive.decode(S.Revive.BASE)==0,"64-bit peer ID disjoint from attacks"):return
	if not check(world.action(me.id,1,code),"Queue exact rescue RPC intent"):return
	sim.step()
	if not check(is_equal_approx(high.hp,high.max_hp*.4) and high.invuln>2. and near.hp==0. and far.hp==0. and me.revives==1 and me.action==5 and me.fx==high.p,"Target exact, restore 40%, no other ally"): return
	var before:int=me.action_id
	var ore:int=me.ore
	for id in [high.id,far.id,0,me.id]:
		if id==0: continue
		world.action(me.id,me.last_action+1,S.Revive.encode(id))
		sim.step()
	if not check(me.action_id==before and near.hp==0. and me.ore==ore,"Stale, out of reach and self never fall through"):return
	near.travel_lock=1.
	world.action(me.id,me.last_action+1,S.Revive.encode(near.id));sim.step()
	if not check(near.hp==0.,"Arriving ally denied"):return
	near.travel_lock=0.
	me.p=S.PILLARS[0]+Vector3(-1.4,0,0);near.p=S.PILLARS[0]+Vector3(1.4,0,0)
	world.action(me.id,me.last_action+1,S.Revive.encode(near.id));sim.step()
	if not check(near.hp==0.,"Solid cover denied"):return
	me.p=Vector3(0,0,30);near.p=me.p+Vector3(1,0,0);far.p=me.p+Vector3(-1,0,0)
	if not check(S.Revive.nearest(me,sim.players,sim.combat_line_clear).id==4,"Equal distance tie uses lower peer ID"):return
	sim.perform(me,5)
	if not check(near.hp>0. and far.hp==0.,"Legacy E still revives nearby ally"):return
	# Test actual router isolation and encounter-specific contribution rules.
	for zone_id in [S.FIELD_ZONE,S.FRONTIER_ZONE,S.RESERVOIR_ZONE]:
		var zone:RefCounted=world.zones[zone_id]
		for id in [2,4]:
			world.zones[world.zone_of(id)].remove_player(id)
			zone.receive_player(world.players[id])
			world.residents[id]=zone_id
		me.travel_lock=0.;near.travel_lock=0.;near.hp=0.;me.field_contrib=false
		if zone_id==S.FIELD_ZONE: zone.phase="wilds"
		if zone_id==S.FRONTIER_ZONE: zone.frontier_state=S.Frontier.SURGE
		if zone_id==S.RESERVOIR_ZONE: zone.reservoir_state=S.Reservoir.PUMPS
		me.p=Vector3(0,0,0);near.p=Vector3(0,0,1)
		if not check(world.action(me.id,me.last_action+1,S.Revive.encode(near.id)),"Queue in zone"):return
		# Process the actual queued intent without advancing unrelated event clocks.
		zone.perform_reported(me,me.queued.pop_front())
		if not check(near.hp>0. and me.field_contrib,"Real rescue contributes in zone "+str(zone_id)):return
		zone.perform_reported(me,S.Revive.encode(far.id))
		if not check(far.hp==0.,"Cross-zone rescue forbidden"):return
		if zone_id==S.RESERVOIR_ZONE:
			near.hp=0.;zone.reservoir_state=S.Reservoir.VICTORY;zone.perform_reported(me,S.Revive.encode(near.id))
			if not check(near.hp==0.,"Result phase denies rescue"):return
	world.close()
	print("PASS: exact 64-bit rescue target, nearest/tie, 40% HP, stale/no fallback, travel/cover, legacy E, zone isolation and three encounter contribution paths")
	quit()
