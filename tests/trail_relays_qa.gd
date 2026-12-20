extends SceneTree
const S=preload("res://trial_sim.gd")
const R=S.Relays
const World=preload("res://realm_world.gd")
const Store=preload("res://realm_store.gd")
const Wire=preload("res://trial_protocol.gd")
const Terrain=preload("res://reach_art.gd")
const FILE="user://relay-puzzle.json"
var world:RefCounted
func _initialize():call_deferred("run")
func fail(why:String):
	push_error(why)
	if world:world.close()
	quit(2)
func run():
	if not "--isolated-local-qa" in OS.get_cmdline_user_args() or FileAccess.file_exists(FILE):fail("Isolation");return
	var db:=Store.new()
	if not db.open(FILE):fail("Ledger");return
	var a:=db.create("Aster",4,1)
	var b:=db.create("Briar",2,0)
	var c:=db.create("Cedar",0,3)
	var keys={2:a.hash,3:b.hash,4:c.hash}
	world=World.new()
	world.realm_transact=func(id,op):return db.transact(keys[id],op)
	for id in keys:
		if not world.add_player(id,["Aster","Briar","Cedar"][id-2],4,1):fail("Join");return
	var sim:RefCounted=world.zones[0]
	var p:Dictionary=world.players[2]
	var q:Dictionary=world.players[3]
	var old:Dictionary=world.players[4]
	p.relay_view=true;q.relay_view=true
	var named:Array=S.HUNTS+S.WildEncounters.HOMES+S.WildEncounters.PATROL_HOMES
	var earned:=[0,0,0]
	for i in range(R.POINTS.size()):
		var at:Vector3=R.POINTS[i]
		if S.Land.Wild.Trails.nearest(at,40.)>19. or S.Land.Wild.Trails.nearest(at,40.)<9. or S.Camps.nearby(at,45.)>=0 or named.any(func(x):return at.distance_to(x)<54.):fail("Road/site exclusion "+str(i));return
		for part in [R.WEST,R.EAST,R.CACHE]:
			var pos:=R.point(i,part)
			if Terrain.height_at(pos)<.7 or absf(Terrain.height_at(pos)-Terrain.height_at(at))>1.8 or R.interaction(pos)!=Vector2i(i,part):fail("Dry reachable interact");return
			if S.Herbs.at(pos)!=null or S.FieldJobs.at(pos)>=0 or S.Landmarks.nearby(pos,S.Landmarks.REACH)>=0 or S.Land.Wild.Trails.nearest(pos,40.)<4.:fail("Overlapping service");return
			if not is_equal_approx(sim.walk(pos,Vector3(1.0,0,0)).distance_to(pos),1.):fail("Traversal");return
		for pos in S.Ecology.candidates(at,named).values():
			if R.clear(pos):fail("Ecology overlaps puzzle");return
		p.p=at+Vector3(250,0,0);p.hub_cd=0.
		if not R.read(R.packet(p.p,sim.relay_states,sim.tick,true)).is_empty() or sim.relay_use(p):fail("Remote state or remote interact");return
		p.p=at
		if not sim.relay_use(p) or p.supplies!=earned:fail("Premature cache award");return
		p.p=R.point(i,R.WEST);old.p=p.p
		if sim.relay_use(old):fail("Legacy client can activate unseen relay");return
		p.hp=0.
		if sim.relay_use(p):fail("Downed activation");return
		p.hp=p.max_hp;p.travel_lock=1.
		if sim.relay_use(p):fail("Travel lock");return
		p.travel_lock=0.
		if not sim.relay_use(p) or R.current(sim.relay_states,i,sim.tick).mask!=1:fail("West lit");return
		var expires:int=sim.relay_states[i].until
		p.hub_cd=0.;sim.tick+=10
		if not sim.relay_use(p) or sim.relay_states[i].until!=expires:fail("Duplicate extends timer");return
		sim.tick=expires
		if R.current(sim.relay_states,i,sim.tick).mask!=0:fail("Expired partial state");return
		if not sim.relay_use(p):fail("Relight");return
		q.p=R.point(i,R.EAST);q.hub_cd=0.
		if not sim.relay_use(q) or R.current(sim.relay_states,i,sim.tick).mask!=R.READY:fail("Second player opened cache");return
		var packet:=R.packet(at,sim.relay_states,sim.tick,true)
		var view:Variant=R.read(packet)
		if view[i].mask!=R.READY or view[i].seconds!=24 or not Wire.decode_map(packet).is_empty():fail("Separate bounded packet");return
		old.p=at
		if sim.relay_use(old) or old.supplies!=[0,0,0]:fail("Legacy invisible cache");return
		p.p=at;p.hub_cd=0.
		var kind:int=R.KINDS[i]
		p.supplies[kind]=S.Supplies.LIMITS[kind]
		if not sim.relay_use(p) or R.current(sim.relay_states,i,sim.tick).mask!=R.READY:fail("Full pouch must not deplete");return
		p.supplies=earned.duplicate()
		var tx:Callable=world.realm_transact
		world.realm_transact=func(_id,_op):return {}
		if not sim.relay_use(p) or R.current(sim.relay_states,i,sim.tick).mask!=R.READY or p.supplies!=earned:fail("Failed durable award");return
		world.realm_transact=tx
		earned[kind]+=1
		if not sim.relay_use(p) or p.supplies!=earned or R.current(sim.relay_states,i,sim.tick).mask!=R.RESTING:fail("Committed one item");return
		q.p=at;q.hub_cd=0.
		if not sim.relay_use(q) or q.supplies!=[0,0,0] or not R.hint(at,R.read(R.packet(at,sim.relay_states,sim.tick,true)),q.supplies).contains("replenishes"):fail("Shared cooldown and hint");return
		sim.tick+=R.REST
		if R.current(sim.relay_states,i,sim.tick).mask!=0:fail("Cooldown expiry");return
	if earned!=[1,1,1] or not R.read(R.packet(Vector3.ZERO,sim.relay_states,sim.tick,false)).is_empty():fail("All resources or zone privacy");return
	for bad in [[R.FEATURE,0,3,25],[R.FEATURE,0,0,1],[R.FEATURE,0,4,181],[R.FEATURE,0,1,2,0,2,1],[R.FEATURE,9,1,2]]:
		if R.read(PackedInt32Array(bad))!=null:fail("Malformed local view "+str(bad));return
	if not db.open(FILE) or db.resume(a.key).profile.supplies!=earned or db.resume(b.key).profile.supplies!=[0,0,0] or db.resume(c.key).profile.supplies!=[0,0,0]:fail("Cold rewards");return
	for acct in [a,b,c]:
		if db.resume(acct.key).profile.aether!=0:fail("Unintended currency");return
	world.close()
	print("PASS: three terrain-checked roadside signal puzzles; shared two-player activation, repeated/remote/old/dead/travel rejection, exact expiry, full/failed award, one private material, depleted and reform, strict local packet, durable cold reload")
	quit()
