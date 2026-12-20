extends SceneTree
## Exact new roadside geometry and authority reward regression. Disposable ledger.
const S=preload("res://trial_sim.gd")
const W=S.WildEncounters
const Paths=preload("res://wilderness_paths.gd")
const World=preload("res://realm_world.gd")
const Store=preload("res://realm_store.gd")
const Protocol=preload("res://trial_protocol.gd")
const FILE="user://roadside-patrol-test.json"
var realm:RefCounted
var db:=Store.new()
var ids:Dictionary={}
func _initialize(): call_deferred("run")
func fail(msg:String):
	push_error(msg)
	if realm:realm.close()
	quit(2)
func closest_road(p:Vector3)->Vector3:
	var a:=Vector2(p.x,p.z)
	var best:=Vector2.INF
	for route in Paths.ROUTES:
		for k in range(route.size()-1):
			var q:=Geometry2D.get_closest_point_to_segment(a,route[k],route[k+1])
			if a.distance_squared_to(q)<a.distance_squared_to(best):best=q
	return Vector3(best.x,0,best.y)
func run():
	if not "--isolated-local-qa" in OS.get_cmdline_user_args() or FileAccess.file_exists(FILE):fail("Isolated data only");return
	if W.PATROL_HOMES.size()!=8 or W.ROADSIDE_FIRST!=6:fail("Append-only encounter count");return
	for i in range(W.ROADSIDE_FIRST,W.PATROL_HOMES.size()):
		var home:Vector3=W.PATROL_HOMES[i]
		var road:=closest_road(home)
		var gap:=road.distance_to(home)
		if gap<=W.PATROL_LEASH+Paths.WIDTH or gap>=W.PATROL_SPAWN:fail("Road shoulder outside leash yet inside spawn %s"%gap);return
		if not S.Ecology.terrain_ok(home):fail("Dry terrain around home");return
		for j in range(64):
			var a:=TAU*float(j)/64.
			var span:Vector2=W.PATROL_SPAN[i]
			var q:=home+Vector3(cos(a)*span.x,0,sin(a)*span.y)
			if S.Land.Wild.surface(q)<.7 or S.Land.Wild.River.force(q)>.01:fail("Patrol orbit intersects water");return
			if absf(S.Land.Wild.surface(q)-S.Land.Wild.surface(home))>4.8:fail("Patrol orbit crosses steep cliff");return
		if S.Land.Sites.nearby(home,160.)>=0 or S.Camps.POINTS.any(func(c):return home.distance_to(c)<110.):fail("Protected approach");return
		for p in S.HUNTS+W.HOMES+W.PATROL_HOMES.slice(0,i):
			if p.distance_to(home)<150.:fail("Named encounter overlap");return
		print("PASS: ",W.PATROL_NAMES[i]," dry patrol orbit; nearest trail ",gap," m")
	if not db.open(FILE):fail("Ledger open");return
	realm=World.new()
	for i in range(3):
		var record:=db.create(["Rook","Aster","Cedar"][i],i,0 if i!=1 else 3)
		if record.is_empty() or not realm.add_player(i+2,["Rook","Aster","Cedar"][i],i,0 if i!=1 else 3):fail("Hero setup");return
		ids[i+2]=record.hash
	realm.realm_transact=func(id,op):return db.transact(ids[id],op)
	var sim:RefCounted=realm.zones[0]
	var tank:Dictionary=realm.players[2]
	var cleric:Dictionary=realm.players[3]
	var traveler:Dictionary=realm.players[4]
	for i in range(W.ROADSIDE_FIRST,W.PATROL_HOMES.size()):
		var home:Vector3=W.PATROL_HOMES[i]
		var road:=closest_road(home)
		var inward:Vector3=(home-road).normalized()
		for p in [tank,cleric,traveler]:
			p.p=road;p.hp=p.max_hp;p.invuln=0.;p.basic=0.;p.power=0.
		sim.encounter_views.clear()
		sim.update_hunts()
		var matches:Array=sim.foes.values().filter(func(e):return e.get("patrol",-1)==i)
		if matches.size()!=1:fail("Patrol does not naturally spawn from road");return
		var e:Dictionary=matches[0]
		if not sim.wild_target(e).is_empty():fail("Road forced into combat");return
		var start:Vector3=e.p
		for j in range(140):sim.tick+=1;sim.wild_idle(e)
		if e.p.distance_to(start)<3. or e.p.distance_to(home)>W.PATROL_LEASH:fail("Patrol failed to wander");return
		var snap:Dictionary=realm.snapshot_for(2)
		snap.foes=S.Story.visible(sim.foes,e.p,true)
		var parsed:=Protocol.decode(Protocol.encode(snap),true)
		if parsed.is_empty() or not parsed.foes.has(e.id) or W.foe_name(parsed.foes[e.id])!=W.PATROL_NAMES[i]:fail("Wire identity");return
		tank.p=e.p+Vector3(0,0,1.)
		cleric.p=e.p+Vector3(0,0,3.)
		sim.perform(tank,1)
		if not e.contributors.get(2,false):fail("Actual melee tag");return
		# The distinct support logic from 3054 must remain intact on new patrols.
		sim.hit_player_from_foe(tank,20.,e)
		sim.perform(cleric,S.Kit.ALTERNATE)
		if not e.contributors.has(3) or e.contributors.get(3,true):fail("Pure Cleric support parity");return
		if i==7:
			# A charge overlapping the edge of the physical road is not
			# allowed to injure the traveler who never entered the territory.
			e.p=home-inward*31.8
			tank.p=home-inward*31.
			cleric.p=home-inward*29.
			traveler.p=road+inward*2.5
			e.cast=S.Combat.cast("charge",e.p,traveler.p)
			e.wind=.01;e.cd=2.
			if not S.Combat.contains(e.cast,traveler.p) or traveler.p.distance_to(home)<=W.PATROL_LEASH:fail("Charge safety fixture geometry");return
			var before:float=traveler.hp
			sim.step()
			if traveler.hp!=before:fail("Roadside charge harmed uninvolved traveler");return
			e.p=home
			tank.p=home+Vector3(0,0,1.)
			cleric.p=home+Vector3(0,0,2.)
			sim.encounter_views.clear()
		for j in range(20):
			if not sim.foes.has(e.id):break
			tank.basic=0.;tank.power=0.
			sim.perform(tank,1)
			if sim.foes.has(e.id):sim.perform(tank,2)
		if sim.foes.has(e.id):fail("Combat did not finish");return
		var expected:=i-W.ROADSIDE_FIRST+1
		if tank.aether!=expected or cleric.aether!=expected or traveler.aether!=0:fail("Individual rewards / no bystander credit");return
		for p in [tank,cleric]:
			if not sim.personal_loot.has(p.id) or not sim.personal_loot[p.id].has(e.id):fail("Personal salvage");return
			p.p=sim.personal_loot[p.id][e.id].p
			if not sim.loot_use(p):fail("Salvage pickup");return
		if traveler.aether!=0 or sim.personal_loot.has(traveler.id):fail("Spectator reward");return
		sim.update_hunts()
		if sim.foes.values().any(func(f):return f.get("patrol",-1)==i):fail("Immediate respawn");return
		print("PASS: ",W.PATROL_NAMES[i]," normal damage/support/loot, road safety and recovery cooldown")
	var saved:=Store.new()
	if not saved.open(FILE):fail("Cold open");return
	for p in [tank,cleric,traveler]:
		var record:Dictionary=saved.profiles[ids[p.id]]
		if record.aether!=p.aether or record.advancement!=p.advancement or record.supplies!=p.supplies:fail("Cold profile mismatch");return
	realm.close()
	print("PASS: both roadside hunts, no forced traversal, actual shared reward/loot and exact durable v14 profile")
	quit()
