extends SceneTree
const S=preload("res://trial_sim.gd")
const C=S.Counter
const H=preload("res://trial_hud.gd")
var errors:=0
func _initialize(): run.call_deferred()
func check(ok:bool,msg:String):
	if not ok: errors+=1;push_error(msg)
func foe(id:int,origin:Vector3,kind:="root",target:=Vector3.ZERO)->Dictionary:
	return {"id":id,"profile":S.Combat.profile(1,0),"p":origin,"home":origin,"hp":200.,"max_hp":200.,"yaw":PI,"cast":S.Combat.cast(kind,origin,target),"wind":.05,"cd":2.,"sequence":1,"alert":true,"contributors":{},"site":0}
func hero(sim,p:Dictionary,where:Vector3):
	p.p=where;p.hp=p.max_hp;p.basic=0.;p.dodge=0.;p.power=0.;p.invuln=0.;p.travel_lock=0.;p.move=Vector2(1,0)
	C.clear(p)
func run():
	if not "--isolated-local-qa" in OS.get_cmdline_user_args(): quit(3);return
	var sim:=S.new();sim.realm=true;sim.managed=true
	sim.add_player(1,"Aster",4,1);sim.add_player(2,"Rook",0,1);sim.phase="wave";sim.wave=1
	var p:Dictionary=sim.players[1];var old:Dictionary=sim.players[2]
	p.counter_view=true
	for kind in S.Combat.ATTACKS:
		for enraged in [false,true]:
			var cast:=S.Combat.cast(kind,Vector3(0,0,-4),Vector3(0,0,2),enraged)
			var e:=foe(1,cast.origin,kind,cast.target);e.cast=cast;sim.foes={1:e}
			hero(sim,p,cast.center)
			sim.perform(p,4)
			check(p.get("counter_casts",{}).has(1),"captures live footprint "+kind)
			sim.counter_resolve(p,e)
			check(C.ready(p,e,sim.tick),"valid warning and accepted Shift "+kind)
			var before:Dictionary=p.counter.duplicate()
			sim.counter_resolve(p,e)
			check(p.counter==before,"no duplicate/extension")
	# Real authority tick resolves a cast after keyboard action intent.
	var e:=foe(1,Vector3.ZERO);var other:=foe(2,Vector3(3,0,1));other.cast={};other.wind=0.
	sim.foes={1:e,2:other}
	hero(sim,p,Vector3(0,0,1));hero(sim,old,Vector3(0,0,1))
	sim.action(1,1,4);sim.action(2,1,4);sim.step()
	check(p.hp==p.max_hp and old.hp==old.max_hp,"both actual dodge guards protect")
	check(C.ready(p,e,sim.tick) and not C.ready(old,e,sim.tick),"compatible client only")
	check(not C.ready(p,other,sim.tick),"bound to same foe")
	var base:float=S.Kit.base_damage(1,1)
	sim.perform_reported(p,S.Target.encode(1,other.id))
	check(is_equal_approx(other.hp,200.-base) and C.ready(p,e,sim.tick),"other foe not boosted or consuming")
	p.basic=0.
	sim.perform_reported(p,S.Target.encode(1,e.id))
	check(is_equal_approx(e.hp,200.-base*C.BONUS),"actual same-foe HP delta +20%")
	check(p.counter.state==C.USED and not C.ready(p,e,sim.tick),"spent once")
	p.basic=0.;sim.perform_reported(p,S.Target.encode(1,e.id))
	check(is_equal_approx(e.hp,200.-base*C.BONUS-base),"second basic normal")
	check(C.read(sim.counter_packet(p)).state==C.USED,"private spent receipt")
	check(not sim.snapshot().players[1].has("counter"),"no public snapshot field")
	# Failed attacks, generic guard, outside casts, stale sequences, and expired wards.
	hero(sim,p,Vector3.ZERO);e=foe(1,Vector3.ZERO);sim.foes={1:e}
	p.invuln=1.5;sim.counter_resolve(p,e)
	check(not p.has("counter"),"generic immunity cannot grant counter")
	hero(sim,p,Vector3(9,0,0));sim.perform(p,4);sim.counter_resolve(p,e)
	check(not p.has("counter"),"outside warning at Shift")
	hero(sim,p,Vector3.ZERO);sim.perform(p,4);e.sequence+=1;sim.counter_resolve(p,e)
	check(not p.has("counter"),"different cast sequence")
	hero(sim,p,Vector3.ZERO);sim.perform(p,4);sim.tick+=22;sim.counter_resolve(p,e)
	check(not p.has("counter"),"too early Shift")
	hero(sim,p,Vector3.ZERO);sim.perform(p,4);sim.counter_resolve(p,e)
	check(C.ready(p,e,sim.tick),"new real opening")
	var timer:int=p.counter.until
	p.basic=0.;p.p=Vector3(80,0,80);sim.perform_reported(p,S.Target.encode(1,e.id))
	check(p.counter.until==timer,"out-of-range basic doesn't spend")
	p.p=Vector3(0,0,1);p.invuln=0.;sim.hit_player(p,5)
	check(not p.has("counter"),"real damage cancels")
	hero(sim,p,Vector3.ZERO);sim.perform(p,4);sim.counter_resolve(p,e);sim.tick+=C.WINDOW
	check(not C.ready(p,e,sim.tick) and C.read(sim.counter_packet(p)).state==0,"expires")
	hero(sim,p,Vector3.ZERO);sim.perform(p,4);sim.counter_resolve(p,e);sim.receive_player(p)
	check(not p.has("counter") and p.counter_view,"transfer clears opportunity not capability")
	# A mask-less roster member must have no private view of another player's opportunity.
	for bad in [[C.FEATURE,0,1,5,31],[C.FEATURE,0,2,5,14],[C.FEATURE,0,1,0,1],[C.FEATURE,7,0,0,0],[C.FEATURE,0,0,9,0],[C.FEATURE,0,3,1,1]]:
		check(C.read(PackedInt32Array(bad)).is_empty(),"strict receipt "+str(bad))
	# Test actual derived authority impact loops, with real conditions and
	# independent encounter regions. The generic wave and outdoor loops
	# share the other path above.
	for path in ["res://realm_frontier_sim.gd","res://realm_reservoir_sim.gd"]:
		var region=load(path).new()
		region.receive_player(p.duplicate(true));var m:Dictionary=region.players[1]
		region.begin_event()
		var mob:Dictionary=region.foes.values()[0]
		var at:Vector3=mob.p
		hero(region,m,at);m.counter_view=true
		mob.cast=S.Combat.cast("root",at,at);mob.wind=.05;mob.sequence=1
		region.action(1,m.last_action+1,4);region.step()
		check(C.ready(m,mob,region.tick),"actual derived field cast loop "+path)
	# Bounds fit the existing cast target/receipt/action strips.
	for size in [Vector2(800,600),Vector2(960,540),Vector2(1280,720),Vector2(1920,1080)]:
		var r:=H.counter_rect(size)
		check(Rect2(Vector2.ZERO,size).encloses(r) and r.position.y>=H.target_rect(size,true,true).end.y and r.end.y<=size.y-163,"HUD bounds "+str(size))
	print("Counter QA: ",errors," errors; all 18 frozen geometries, normal/enraged, real authority tick, old/new, exact basic damage, single-use, guards, zones, invalid packets and HUD fit.")
	quit(2 if errors else 0)
