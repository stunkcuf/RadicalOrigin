extends SceneTree
const S=preload("res://trial_sim.gd")
const D=S.Dispatch
const World=preload("res://realm_world.gd")
const Store=preload("res://realm_store.gd")
const Reach=preload("res://reach_art.gd")
const FILE="user://dispatch-qa.json"
var world:RefCounted
var failures:=0
func _initialize():run.call_deferred()
func check(ok:bool,msg:String):
	if not ok:failures+=1;push_error(msg)
func act(sim,p:Dictionary,at:Vector3):
	p.p=at;p.hub_cd=0.;sim.perform(p,5)
func run():
	if not "--isolated-local-qa" in OS.get_cmdline_user_args() or FileAccess.file_exists(FILE):quit(3);return
	var db:=Store.new();check(db.open(FILE),"open")
	var a:=db.create("Aster",4,1);var b:=db.create("Rook",2,0)
	world=World.new();world.realm_transact=func(id,op):return db.transact(a.hash if id==2 else b.hash,op)
	world.add_player(2,"Aster",4,1);world.add_player(3,"Rook",2,0)
	var sim:RefCounted=world.zones[0]
	var p:Dictionary=world.players[2];var q:Dictionary=world.players[3]
	p.dispatch_view=true
	var named:Array=S.HUNTS+S.WildEncounters.HOMES+S.WildEncounters.PATROL_HOMES
	for route_ in range(D.ROUTES.size()):
		var points:Array=D.ROUTES[route_]
		for j in range(3):
			var at:Vector3=points[j]
			check(Reach.height_at(at)>.7 and S.Land.Wild.Trails.nearest(at,40.)>=5. and S.Land.Wild.Trails.nearest(at,40.)<=16.,"terrain road placement")
			check(not named.any(func(n):return at.distance_to(n)<45.) and not S.Relays.clear(at,16.) and S.Camps.nearby(at,20.)<0 and S.Herbs.at(at)==null and S.FieldJobs.at(at)<0,"separate services")
			check(D.interaction(at)==Vector2i(route_,j) and sim.walk(at,Vector3(1,0,0)).distance_to(at)>.9,"reachable post")
		q.dispatch_view=false;act(sim,q,points[0]);check(D.current(q,sim.tick).is_empty() and q.aether==0,"legacy E unchanged")
		act(sim,p,points[2]);check(D.current(p,sim.tick).is_empty() and p.aether==route_,"remote or premature delivery rejected")
		p.p=points[0];p.travel_lock=.5;check(not sim.dispatch_use(p),"arrival lock");p.travel_lock=0.
		act(sim,p,points[0]);check(p.dispatch.stage==D.CHECKPOINT,"actual E pickup")
		var expiration:int=p.dispatch.until
		act(sim,p,points[0]);check(p.dispatch.until==expiration,"repeat pickup unchanged timer")
		act(sim,p,points[2]);check(p.dispatch.stage==D.CHECKPOINT and p.aether==route_,"skipped checkpoint")
		var view:Dictionary=D.read(D.packet(p,sim.tick,true))
		check(D.objective(view).p==points[1],"private next checkpoint guidance")
		sim.tick=expiration;act(sim,p,points[1]);check(D.current(p,sim.tick).is_empty(),"expired journey")
		act(sim,p,points[0]);act(sim,p,points[1]);check(p.dispatch.stage==D.DELIVERY,"actual E stamp")
		expiration=p.dispatch.until;act(sim,p,points[1]);check(p.dispatch.until==expiration,"repeat stamp unchanged")
		var tx:Callable=world.realm_transact
		world.realm_transact=func(_id,_op):return {}
		act(sim,p,points[2]);check(p.dispatch.stage==D.DELIVERY and p.aether==route_,"failed write leaves delivery intact")
		world.realm_transact=tx
		act(sim,p,points[2]);check(p.dispatch.stage==D.COMPLETE and p.aether==route_+1 and p.advancement[0]==25*(route_+1),"actual delivery durability")
		act(sim,p,points[2]);check(p.aether==route_+1,"duplicate award rejected")
		act(sim,p,points[0]);check(p.dispatch.stage==D.COMPLETE,"personal cooldown")
		q.dispatch_view=true;act(sim,q,points[0]);check(q.dispatch.stage==D.CHECKPOINT and q.aether==0,"other player can accept independently")
		D.cancel(q)
		check(D.read(D.packet(p,sim.tick,false)).stage==0,"no cross-zone view")
		sim.tick+=D.REST
		check(D.current(p,sim.tick).is_empty() and D.cooling(p,route_,sim.tick)==0,"cooldown expires")
	for bad in [[D.FEATURE,1,0,1,0,0,0],[D.FEATURE,1,1,181,0,0,0],[D.FEATURE,3,1,3,0,0,0],[D.FEATURE,1,3,7,0,0,0],[D.FEATURE,0,0,0,1,0,5]]:
		check(D.read(PackedInt32Array(bad))==null,"strict private packet "+str(bad))
	act(sim,p,D.ROUTES[0][0]);p.hp=1.;p.invuln=0.;sim.hit_player(p,10);check(not p.has("dispatch"),"death clears")
	p.hp=p.max_hp;act(sim,p,D.ROUTES[0][0]);sim.receive_player(p);check(not p.has("dispatch"),"transfer clears")
	check(not sim.snapshot().players[2].has("dispatch"),"no base snapshot field")
	check(db.open(FILE) and db.resume(a.key).profile.aether==2 and db.resume(a.key).profile.advancement[0]==50 and db.resume(b.key).profile.aether==0,"exact cold durable rewards")
	world.close()
	var g:Node3D=load("res://main.tscn").instantiate();root.add_child(g);await process_frame
	var old_world:Node3D=g.world
	if not is_instance_valid(old_world):
		g.world=Node3D.new();g.add_child(g.world)
	var art:=D.art(g,Reach.height_at)
	var accepted:Dictionary=D.read(D.packet({"p":D.ROUTES[0][0],"hp":100,"dispatch":{"route":0,"stage":D.CHECKPOINT,"until":D.WINDOW}},0,true))
	D.update(art,accepted)
	check(art[0][0].visible and art[0][1].visible and not art[0][2].visible and not art[1][0].visible,"actual marker visibility")
	D.update(art,{})
	check(not art[0][0].visible and not art[0][1].visible,"old/cleared world markers")
	g.queue_free();await process_frame
	print("Dispatch QA: ",failures," failures; terrain, actual E, both routes, ordering, expiry, isolation, durable reward, cooldown, cancellation, strict receipt, objective and original world art.")
	quit(2 if failures else 0)
