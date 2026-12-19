extends SceneTree
## Use the production sim and wire decoder. No production ledger or credentials.
var api=load("res://trial_runtime.gd")
var realm:RefCounted
var awards:Dictionary={}
func _initialize():
	call_deferred("run")

func fail(reason:String):
	push_error(reason)
	if realm: realm.close()
	quit(2)

func transaction(id:int,op:String)->Dictionary:
	if op!="hunt": return {}
	awards[id]=int(awards.get(id,0))+1
	return {"aether":awards[id]}

func run():
	if not "--isolated-local-qa" in OS.get_cmdline_user_args(): fail("Isolated QA required");return
	var S=api.Sim
	var W=S.WildEncounters
	realm=api.World.new()
	realm.realm_transact=transaction
	var sim:RefCounted=realm.zones[0]
	for i in range(W.HOMES.size()):
		var home:Vector3=W.HOMES[i]
		if S.Land.Sites.nearby(home,160.)>=0: fail("New hunt too close to hearth");return
		for j in range(i):
			if home.distance_to(W.HOMES[j])<130: fail("Overlapping hunt views");return
		if not realm.add_player(i+2,"Trek"+str(i),i%5,i%4): fail("Join");return
		realm.players[i+2].p=home+Vector3(5,0,0)
	sim.update_hunts()
	if sim.foes.values().filter(func(f):return not f.has("wildlife") and not f.has("chapter") and not f.has("patrol")).size()!=8: fail("All eight named habitats active");return
	for i in range(W.HOMES.size()):
		var frame:Dictionary=api.Protocol.decode(api.Protocol.encode(realm.snapshot_for(i+2)))
		if frame.is_empty() or frame.foes.size()>3: fail("Per-traveler visibility "+str(i));return
		var matching:Array=frame.foes.values().filter(func(e):return W.foe_name(e)==W.NAMES[i])
		if matching.size()!=1: fail("Named encounter visible in legacy near view");return
		var f:Dictionary=matching[0]
		if f.max_hp!=W.HEALTH[i] or W.foe_name(f)!=W.NAMES[i]: fail("Wire identity "+str(i));return
	print("PASS: eight simultaneous distant hunts, eight valid bounded snapshots; same species in separate locations")
	var hunter:Dictionary=realm.players[2]
	var target:Dictionary=sim.nearest_foe(hunter.p,10.)
	# The two distant travelers rejoin the first hunt, remaining within the eight-resident cap.
	sim.update_hunts()
	realm.players[8].p=hunter.p+Vector3(0,0,1)
	realm.players[9].p=hunter.p+Vector3(0,0,-1)
	var nearby:Dictionary=realm.players[9]
	var hp:float=target.hp
	hunter.p=W.HOMES[0]+Vector3(15,0,0)
	sim.enemy_damage(target,99.,hunter)
	if target.hp!=hp: fail("Damage outside territory");return
	hunter.p=W.HOMES[0]+Vector3(2,0,0)
	sim.perform(hunter,1)
	if target.hp<=0 or target.hp>=hp: fail("Normal opener");return
	sim.perform(nearby,1)
	if not target.contributors.has(9): fail("Partner participation");return
	# Finish the same authority encounter and use the same eligible award path.
	sim.enemy_damage(target,10000.,hunter)
	if awards!= {2:1,9:1} or realm.players[8].aether!=0: fail("Credit eligibility "+str(awards));return
	var slain_id:int=target.id
	sim.update_hunts()
	if sim.foes.has(slain_id) or not sim.nearest_foe(hunter.p,12.).is_empty(): fail("Immediate farm");return
	hunter.p=Vector3(500,0,500)
	sim.update_hunts()
	hunter.p=W.HOMES[0]+Vector3(2,0,0)
	sim.update_hunts()
	if not sim.nearest_foe(hunter.p,12.).is_empty(): fail("Cooldown after detour");return
	sim.tick+=W.REST
	sim.update_hunts()
	if sim.nearest_foe(hunter.p,12.).is_empty(): fail("No respawn");return
	for id in [2,8,9]: realm.players[id].p=Vector3(500,0,500)
	sim.update_hunts()
	if sim.foes.values().filter(func(e):return not e.has("wildlife")).size()!=5: fail("Named idle despawn");return
	if sim.foes.values().filter(func(e):return e.has("wildlife")).size()>api.Sim.Ecology.CAP: fail("Wilderness cap");return
	# No artificial gate or level check: pass the elite from beyond leash.
	var pos:Vector3=W.HOMES[5]+Vector3(20,0,20)
	var dest:Vector3=sim.walk(pos,Vector3(0,0,-40))
	if dest.distance_to(pos)<39.9: fail("Detour blocked");return
	realm.close()
	print("PASS: eligible co-op hunt reward, spectator excluded, cooldown survives detour, idle despawn, elite can be bypassed")
	quit()
