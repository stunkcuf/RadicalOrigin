extends SceneTree
const S=preload("res://trial_sim.gd")
const C=S.Champions
const World=preload("res://realm_world.gd")
const Protocol=preload("res://trial_protocol.gd")
const Store=preload("res://realm_store.gd")
const Reach=preload("res://reach_art.gd")
var realm:RefCounted
var ledger:=Store.new()
var keys:Dictionary={}
func _initialize(): call_deferred("run")
func fail(reason:String):
	push_error(reason)
	if realm: realm.close()
	quit(2)
func transact(id:int,op:String)->Dictionary: return ledger.transact(keys[id].sha256_text(),op)
func run():
	if not "--isolated-local-qa" in OS.get_cmdline_user_args() or FileAccess.file_exists("user://champions-test.json"):
		fail("Fresh isolated home required");return
	if not ledger.open("user://champions-test.json"): fail("Ledger");return
	realm=World.new()
	realm.realm_transact=transact
	var sim:RefCounted=realm.zones[0]
	for id in [2,3,4]:
		var name_:="ChampionQA"+str(id)
		var style:=3 if id==3 else 1
		var entry:=ledger.create(name_,0,style)
		if entry.is_empty() or not realm.add_player(id,name_,0,style): fail("Join");return
		keys[id]=entry.key
		sim.apply_profile(realm.players[id],entry.profile)
	var p:Dictionary=realm.players[2]
	var healer:Dictionary=realm.players[3]
	var tourist:Dictionary=realm.players[4]
	for i in range(C.HOMES.size()):
		var home:Vector3=C.HOMES[i]
		var height:=Reach.height_at(home)
		if height<1. or S.Land.Wild.Trails.nearest(home,100.)<42. or S.Camps.nearby(home,80.)>=0 or S.Relays.clear(home,56.) or S.Landmarks.nearby(home,55.)>=0 or S.Land.Sites.nearby(home,105.)>=0: fail("Unsafe arena placement");return
		for j in range(8):
			var r:=home+Vector3(cos(j*TAU/8.),0,sin(j*TAU/8.))*14.
			if Reach.height_at(r)<.7 or absf(Reach.height_at(r)-height)>8.: fail("Arena terrain");return
		for route in S.Dispatch.ROUTES:
			if route.any(func(site):return home.distance_to(site)<53.): fail("Courier overlap");return
		for hunt in S.HUNTS+S.WildEncounters.HOMES+S.WildEncounters.PATROL_HOMES:
			if home.distance_to(hunt)<75.: fail("Champion territory overlaps named encounter");return
		p.p=home+Vector3(43,0,0)
		healer.p=p.p
		tourist.p=p.p
		sim.update_hunts()
		var active:Array=sim.foes.values().filter(func(f):return f.get("champion",-1)==i)
		if active.size()!=1: fail("One active champion");return
		var e:Dictionary=active[0]
		var view:Dictionary=realm.snapshot_for(2)
		view.foes=S.Story.visible(sim.foes,e.p,true)
		var frame:=Protocol.decode(Protocol.encode(view),true)
		if frame.is_empty() or not frame.foes.has(e.id) or S.Target.name_for(frame.foes[e.id],"outpost")!=C.NAMES[i]: fail("Wire identity");return
		var before:float=e.hp
		sim.enemy_damage(e,1000.,p)
		if e.hp!=before or not sim.wild_target(e).is_empty(): fail("Outside territory attack or aggro");return
		p.p=home+Vector3(0,0,2)
		healer.p=home+Vector3(1,0,2)
		tourist.p=home+Vector3(-1,0,2)
		e.p=home
		e.cd=0.
		e.sequence=0
		p.basic=0.
		sim.perform(p,S.Target.encode(1,e.id))
		if not e.contributors.get(2,false): fail("Real attack contributor");return
		# First cast, tested at melee range without forcing a particular attack.
		sim.step()
		if e.cast.is_empty() or e.cast.kind!=C.PATTERNS[i][0]: fail("First phase cast");return
		var original:Dictionary=e.cast.duplicate(true)
		sim.enemy_damage(e,e.hp*.60,p)
		if not C.enraged(e) or e.cast!=original: fail("50% phase crossing mutated active cast");return
		p.invuln=0.
		healer.invuln=0.
		tourist.invuln=0.
		var hp:float=p.hp
		e.wind=.001
		sim.step()
		if p.hp>=hp or e.cast.size()!=0: fail("Warned first phase hit");return
		sim.heal_player(p,100.,healer)
		if not e.contributors.has(3) or e.contributors[3]!=false or e.contributors.has(4): fail("Support or spectator eligibility");return
		# Re-arm actual second phase and verify its shortened tell.
		e.cd=0.
		e.pursuit=0.
		e.pressure=false
		e.sequence=2
		sim.step()
		if e.cast.is_empty() or e.cast.kind!=C.ENRAGED[i][2] or not is_equal_approx(e.cast.duration,S.Combat.ATTACKS[e.cast.kind].wind*.82): fail("Enraged alternate cast");return
		view=realm.snapshot_for(2)
		view.foes=S.Story.visible(sim.foes,e.p,true)
		frame=Protocol.decode(Protocol.encode(view),true)
		if frame.is_empty() or not frame.foes.has(e.id) or frame.foes[e.id].cast.kind!=e.cast.kind: fail("Second phase cast decode");return
		# Even a correctly shaped warning overlapping the boundary cannot
		# damage a traveler outside the optional territory.
		e.p=home+Vector3(C.LEASH-2.,0,0)
		p.p=e.p+Vector3(-1,0,0)
		tourist.p=home+Vector3(C.LEASH+1.,0,0)
		tourist.invuln=0.
		e.cast=S.Combat.cast("quake",e.p,tourist.p,true)
		e.wind=.001
		var safe_hp:float=tourist.hp
		sim.step()
		if tourist.hp!=safe_hp: fail("Boundary safety");return
		p.p=e.p
		healer.p=e.p
		tourist.p=p.p
		sim.enemy_damage(e,10000.,p)
		if sim.foes.has(e.id) or p.aether!=(i+1)*2 or healer.aether!=(i+1)*2 or tourist.aether!=0: fail("Exactly one contributor reward");return
		if p.advancement[0]!=(i+1)*50 or healer.advancement[0]!=(i+1)*50 or tourist.advancement[0]!=0: fail("Champion experience");return
		for hero in [p,healer]:
			var cache:Dictionary=sim.personal_loot.get(hero.id,{})
			if not cache.has(e.id) or cache[e.id].kind!=C.SALVAGE[i]: fail("Typed personal loot");return
			hero.p=cache[e.id].p
			hero.hub_cd=0.
			sim.perform(hero,5)
			if hero.supplies[C.SALVAGE[i]]!=1 or sim.personal_loot.get(hero.id,{}).has(e.id): fail("Collection "+str([i,hero.id,hero.supplies,hero.hp,hero.hub_cd,hero.travel_lock,sim.personal_loot.get(hero.id,{})]));return
		if sim.personal_loot.get(tourist.id,{}).has(e.id): fail("Spectator salvage");return
		sim.update_hunts()
		if sim.foes.values().any(func(f):return f.get("champion",-1)==i): fail("Cooldown");return
		for hero in [p,healer,tourist]: hero.p=Vector3.ZERO;hero.hp=hero.max_hp
		sim.update_hunts()
		p.p=home+Vector3(43,0,0)
		sim.update_hunts()
		if sim.foes.values().any(func(f):return f.get("champion",-1)==i): fail("Cooldown lost during departure");return
		sim.tick+=C.REST
		sim.update_hunts()
		active=sim.foes.values().filter(func(f):return f.get("champion",-1)==i)
		if active.size()!=1 or active[0].hp!=C.HEALTH[i] or active[0].id==e.id: fail("Respawn");return
		var returned:Dictionary=active[0]
		p.p=home+Vector3(0,0,3)
		sim.enemy_damage(returned,200.,p)
		if not C.enraged(returned): fail("Reset test damage");return
		returned.p=home+Vector3(2,0,0)
		returned.cast=S.Combat.cast("hammer",returned.p,p.p,true)
		for hero in [p,healer,tourist]: hero.p=home+Vector3(45,0,0)
		for j in range(60): sim.wild_idle(returned)
		if returned.alert or not returned.cast.is_empty() or not returned.contributors.is_empty() or returned.hp!=C.HEALTH[i]: fail("Disengage restores full phase and clears credit");return
	var recovered:=Store.new()
	if not recovered.open("user://champions-test.json"): fail("Cold ledger");return
	for id in [2,3]:
		var profile:Dictionary=recovered.resume(keys[id]).profile
		if profile.aether!=4 or profile.advancement[0]!=100 or profile.supplies!=[0,1,1]: fail("Durable reward");return
	if recovered.resume(keys[4]).profile.aether!=0: fail("Spectator ledger");return
	realm.close()
	print("PASS: both champions, real attacks and healing, immutable casts, phase-two wind, wire identity, outside-territory safety, personal typed salvage, cooldown, disengage reset, terrain and cold ledger")
	quit()
