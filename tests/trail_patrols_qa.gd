extends SceneTree
## Real simulation, personal ledger, and production wire decoder in an isolated home.
const S=preload("res://trial_sim.gd")
const W=S.WildEncounters
const World=preload("res://realm_world.gd")
const Protocol=preload("res://trial_protocol.gd")
const Store=preload("res://realm_store.gd")
var realm:RefCounted
var ledger:=Store.new()
var keys:Dictionary={}
var heroes:Dictionary={}

func _initialize(): call_deferred("run")
func fail(reason:String):
	push_error(reason)
	if realm: realm.close()
	quit(2)

func transact(id:int,op:String)->Dictionary:
	return ledger.transact(keys[id].sha256_text(),op)

func run():
	if not "--isolated-local-qa" in OS.get_cmdline_user_args() or FileAccess.file_exists("user://patrol-test.json"):
		fail("Fresh isolated home required");return
	if not ledger.open("user://patrol-test.json"): fail("Ledger");return
	realm=World.new()
	realm.realm_transact=transact
	var sim:RefCounted=realm.zones[0]
	for i in range(W.PATROL_HOMES.size()):
		var home:Vector3=W.PATROL_HOMES[i]
		if S.Land.Sites.nearby(home,160.)>=0: fail("Patrol too close to settlement");return
		for camp in S.Camps.POINTS:
			if camp.distance_to(home)<110: fail("Patrol too close to camp");return
		for hunt in S.HUNTS+W.HOMES+W.PATROL_HOMES.slice(0,i):
			if home.distance_to(hunt)<150: fail("Overlapping territories");return
		var id:=i+2
		var name_:="Pathfinder"+str(i)
		var entry:=ledger.create(name_,i%5,i%4)
		if entry.is_empty() or not realm.add_player(id,name_,i%5,i%4): fail("Join");return
		keys[id]=entry.key
		heroes[id]=realm.players[id]
		sim.apply_profile(heroes[id],entry.profile)
		heroes[id].p=home+Vector3(41,0,0)
	sim.update_hunts()
	if sim.foes.values().filter(func(f):return f.has("patrol")).size()!=W.PATROL_HOMES.size(): fail("All named patrols spawned");return
	var encounter:Dictionary={}
	for i in range(W.PATROL_HOMES.size()):
		var pos:Vector3=heroes[i+2].p
		var actual:Array=sim.foes.values().filter(func(f):return f.get("patrol",-1)==i)
		if actual.size()!=1:fail("One real named patrol");return
		var near:Dictionary=realm.snapshot_for(i+2)
		# New ecology may put other creatures in range. Verify the named
		# patrol's exact wire data instead of assuming an empty landscape.
		near.foes=S.Story.visible(sim.foes,actual[0].p,true)
		var frame:=Protocol.decode(Protocol.encode(near),true)
		if frame.is_empty() or not frame.foes.has(actual[0].id) or frame.foes.size()>6: fail("Per traveler snapshot");return
		var e:Dictionary=frame.foes[actual[0].id]
		if W.foe_name(e)!=W.PATROL_NAMES[i] or e.max_hp!=W.PATROL_HEALTH[i]: fail("Identity over wire");return
		if i==0: encounter=sim.foes[e.id]
	var origin:Vector3=encounter.p
	for j in range(200):
		sim.tick+=1
		sim.wild_idle(encounter)
	if encounter.p.distance_to(origin)<5. or encounter.p.distance_to(encounter.home)>=W.PATROL_LEASH:
		fail("Patrol did not wander within territory");return
	if not sim.wild_target(encounter).is_empty(): fail("Aggro outside territory");return
	var p:Dictionary=heroes[2]
	var ally:Dictionary=heroes[3]
	var tourist:Dictionary=heroes[4]
	p.p=encounter.home+Vector3(40,0,0)
	var hp:float=encounter.hp
	sim.enemy_damage(encounter,1000.,p)
	if hp!=encounter.hp: fail("Outside territory damage");return
	p.p=encounter.p+Vector3(0,0,2)
	ally.p=encounter.p+Vector3(1,0,1)
	tourist.p=encounter.p+Vector3(-1,0,1)
	if sim.wild_target(encounter).is_empty(): fail("No aggro inside");return
	sim.perform(p,1)
	sim.perform(ally,1)
	if not encounter.contributors.has(2) or not encounter.contributors.has(3) or encounter.hp>=hp:
		fail("Contributors not credited");return
	sim.enemy_damage(encounter,10000.,p)
	if p.aether!=1 or ally.aether!=1 or tourist.aether!=0: fail("Reward eligibility");return
	sim.update_hunts()
	if sim.foes.has(encounter.id) or not sim.nearest_foe(p.p,12.).is_empty(): fail("Immediate respawn");return
	for id in [2,3,4]: heroes[id].p=Vector3(500,0,500)
	sim.update_hunts()
	p.p=encounter.home+Vector3(41,0,0)
	sim.update_hunts()
	if sim.foes.values().any(func(e):return e.get("patrol",-1)==0): fail("Cooldown lost after departure");return
	sim.tick+=W.PATROL_REST
	sim.update_hunts()
	if not sim.foes.values().any(func(e):return e.get("patrol",-1)==0): fail("No return after rest");return
	var recovered:=Store.new()
	if not recovered.open("user://patrol-test.json") or recovered.resume(keys[2]).profile.aether!=1 or recovered.resume(keys[3]).profile.aether!=1 or recovered.resume(keys[4]).profile.aether!=0:
		fail("Durable personal reward");return
	realm.close()
	print("PASS: eight distant roaming enemies, bounded territory, wire identities, detour, contributor-only Aether, cooldown and ledger reload")
	quit()
