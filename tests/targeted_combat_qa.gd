extends SceneTree
const Sim=preload("res://trial_sim.gd")
const T=Sim.Target
var sim:RefCounted
func _initialize(): call_deferred("run")
func check(ok:bool,label:String)->bool:
	if not ok:
		push_error(label)
		quit(2)
	return ok
func run():
	if not check("--isolated-local-qa" in OS.get_cmdline_user_args(),"Isolation required"): return
	sim=Sim.new()
	sim.add_player(1,"Target QA",0,0)
	sim.phase="wave"
	sim.wave=1
	var p:Dictionary=sim.players[1]
	p.p=Vector3.ZERO
	var profile:=Sim.Combat.profile(2,0)
	for i in [1,2]:
		sim.foes[i]={"id":i,"p":Vector3(float(i),0,0),"hp":100.,"max_hp":100.,"profile":profile,"yaw":0.,"wind":0.,"cast":{},"cd":9.,"sequence":0}
	if not check(T.decode(T.encode(1,2))==Vector2i(1,2) and T.decode(T.encode(2,T.MAX_ID))==Vector2i(2,T.MAX_ID) and T.encode(3,2)==0 and T.decode(T.BASE+1)==Vector2i.ZERO,"Codec limits"): return
	if not check(T.ordered(sim.foes,p.p).map(func(e):return e.id)==[1,2],"Deterministic targeting order"): return
	var plates:=T.nameplates(sim.foes,p.p,2)
	if not check(plates.map(func(e):return e.id)==[2,1] and T.threat(plates[0].max_hp)=="Standard" and T.name_for(plates[0],"wave")==profile.role,"Selected readable nameplate first"): return
	var distant:Dictionary=sim.foes[2].duplicate(true)
	distant.id=3;distant.p=Vector3(T.NAMEPLATE_RANGE+2.,0,0);distant.max_hp=320.
	sim.foes[3]=distant
	if not check(not T.nameplates(sim.foes,p.p).any(func(e):return e.id==3) and T.nameplates(sim.foes,p.p,3)[0].id==3 and T.threat(320.)=="Elite","Only selected creature extends to target range"): return
	sim.foes.erase(3)
	var action:=T.encode(1,2)
	if not check(sim.action(1,1,action),"Queue valid selected attack"): return
	sim.perform(p,p.queued.pop_front())
	if not check(sim.foes[1].hp==100. and sim.foes[2].hp<100. and p.basic>0.,"Explicit distant target beats nearest"): return
	var hp:float=sim.foes[2].hp
	sim.perform(p,action)
	if not check(sim.foes[2].hp==hp,"Cooldown preserved"): return
	p.basic=0.
	sim.foes[2].p=Vector3(12,0,0)
	sim.perform(p,action)
	if not check(sim.foes[1].hp==100. and sim.foes[2].hp==hp and p.basic==0.,"Out-of-range target cannot hit or fall back"): return
	if not check(sim.action(1,2,action) and not sim.action(1,2,action),"Duplicate sequenced attack refused"): return
	sim.foes.erase(2)
	sim.perform(p,p.queued.pop_front())
	if not check(sim.foes[1].hp==100. and p.basic==0.,"Despawned queued target cannot fall back"): return
	sim.perform(p,1)
	if not check(sim.foes[1].hp<100.,"Legacy nearest attack remains usable"): return
	# Protected encounter camps must not treat the encoded code as non-combat.
	for zone in [preload("res://realm_frontier_sim.gd").new(),preload("res://realm_reservoir_sim.gd").new()]:
		zone.receive_player(p.duplicate(true))
		var resident:Dictionary=zone.players[1]
		resident.travel_lock=0.
		resident.p=Sim.Frontier.CAMP if zone.phase=="frontier" else Sim.Reservoir.CAMP
		zone.foes[1]={"id":1,"p":resident.p+Vector3(1,0,0),"hp":100.,"max_hp":100.,"profile":profile}
		zone.perform(resident,T.encode(1,1))
		if not check(zone.foes[1].hp==100. and resident.basic==0.,"Protected camp rejects explicit attack"): return
	print("PASS: protected camps reject encoded attacks without applying cooldown")
	print("PASS: exact selected foe, bounded intent, deterministic cycling, cooldown, range, stale target, replay and legacy fallback.")
	quit()
