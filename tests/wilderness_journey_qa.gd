extends SceneTree
## Reproduce the reported west of Mystic Forest travel leg, but only with
## disposable heroes in a fresh local save. No production player is moved.
const S=preload("res://trial_sim.gd")
const World=preload("res://realm_world.gd")
const Survey=preload("res://realm_survey.gd")
const Store=preload("res://realm_store.gd")
const Wire=preload("res://trial_protocol.gd")
const Wayfinder=preload("res://realm_wayfinder.gd")
var realm:RefCounted
var db:=Store.new()
var keys:Dictionary={}
var notices:Array=[]
func _initialize(): call_deferred("run")
func fail(label:String):
	push_error(label)
	if realm: realm.close()
	quit(2)
func transact(id:int,op:String)->Dictionary: return db.transact(keys[id].sha256_text(),op)
func reply(id:int,code:int): notices.append([id,code])
func run():
	if not "--isolated-local-qa" in OS.get_cmdline_user_args() or FileAccess.file_exists("user://journey.json"): fail("Fresh save required");return
	if not db.open("user://journey.json"): fail("Ledger");return
	realm=World.new()
	realm.realm_transact=transact
	realm.recall_reply=reply
	var sim:RefCounted=realm.zones[0]
	for id in [2,3]:
		var entry:=db.create("Walker"+str(id),id,0)
		if entry.is_empty() or not realm.add_player(id,entry.profile.name,id,0): fail("Admission");return
		keys[id]=entry.key
		if not realm.personal[id].open("user://journey-"+str(id)+".fog"): fail("Survey");return
		sim.apply_profile(realm.players[id],entry.profile)
	var p:Dictionary=realm.players[2]
	var q:Dictionary=realm.players[3]
	var origin:=Vector3(-1042.83,0,-1665.92)
	var target:Vector3=S.Land.SITES[1]+S.Land.Sites.REST
	var named:Array=S.HUNTS+S.WildEncounters.HOMES+S.WildEncounters.PATROL_HOMES
	var habitats:Dictionary={}
	var veins:Dictionary={}
	for x in range(0,51):
		var at:=origin.lerp(target,float(x)/50.)
		habitats.merge(S.Ecology.candidates(at,named))
		for c in S.Veins.nearby(at): veins[c]=true
	if habitats.size()<4 or veins.size()<5: fail("Sparse reported journey: "+str(habitats.size())+"/"+str(veins.size()));return
	print("PASS: reported wilderness leg contains ",habitats.size()," terrain-checked habitats and ",veins.size()," local commission veins")
	# No resource without a commission, no private discovery leaking.
	p.p=origin
	q.p=origin+Vector3(12,0,0)
	realm.personal[2].towns=3
	realm.personal[3].towns=1
	if S.Veins.packet(p,{},0).size()!=1 or S.Recall.destination(origin,3)!=1 or S.Recall.destination(origin,1)==1: fail("Personal discovery");return
	var chosen:Vector2i=veins.keys()[0]
	var at:Vector3=S.Veins.point(chosen)
	p.p=at
	q.p=at
	if sim.field_use(p) or p.ore!=0: fail("Quest-only material not gated");return
	for hero in [p,q]: sim.apply_profile(hero,transact(hero.id,"accept"))
	var view:Dictionary=S.Veins.read(S.Veins.packet(p,sim.node_claims(p,sim.vein_return),sim.tick))
	if not view.has(chosen) or view[chosen]: fail("Nearby vein not advertised");return
	if not sim.field_use(p) or p.ore!=1 or S.Veins.read(S.Veins.packet(q,sim.node_claims(q,sim.vein_return),sim.tick))[chosen]: fail("Personal vein claim");return
	if not sim.field_use(q) or q.ore!=1: fail("Companion cannot gather");return
	if not S.Veins.read(S.Veins.packet(q,sim.node_claims(q,sim.vein_return),sim.tick))[chosen]: fail("Depletion private view");return
	sim.tick+=S.Veins.REST
	q.hub_cd=0.
	sim.field_use(q)
	if q.ore!=2: fail("Timed regeneration");return
	var route:=Wayfinder.resolve("commission",realm.snapshot_for(2),p)
	if route.get("p") is Vector3 or not route.line.contains("crystal"): fail("No exact gathering waypoint");return
	# Stable habitat, bounded active set, compatible snapshot, shared damage.
	var key:Vector2i=habitats.keys()[0]
	var home:Vector3=habitats[key]
	p.p=home
	q.p=home
	sim.tick=20
	sim.update_hunts()
	var mob:Dictionary={}
	for e in sim.foes.values():
		if e.get("wildlife") == key: mob=e
	if mob.is_empty() or mob.max_hp<100. or sim.foes.size()>S.Ecology.CAP+named.size(): fail("Ambient spawn");return
	if Wire.decode(Wire.encode(realm.snapshot_for(2))).is_empty(): fail("Old shape wire");return
	p.p=mob.p+Vector3(0,0,2)
	q.p=mob.p+Vector3(1,0,1)
	sim.perform(q,1)
	sim.perform(p,1)
	if mob.hp>=mob.max_hp or mob.contributors.size()!=2: fail("Shared threat");return
	sim.enemy_damage(mob,10000.,p)
	if p.aether!=1 or q.aether!=1 or not sim.wildlife_return.has(key): fail("Shared ambient reward");return
	# Saved position is private; recall cannot use party discovery or refill health.
	p.p=origin
	q.p=origin+Vector3(300,0,300)
	p.hp=77.
	if not realm.personal[2].observe({2:p},2,true): fail("Pre-recall checkpoint");return
	if not realm.action(2,1,S.Recall.ACTION): fail("Recall input");return
	realm.step()
	if notices.back()!=[2,S.Recall.DANGER] or p.p.distance_to(origin)>1.: fail("Combat escape allowed");return
	# Walk away from danger and wait; fixed location is a test fixture only.
	p.p=origin+Vector3(72,0,0)
	p.recall_combat=0.
	p.recall_request=0.
	sim.foes.clear()
	if realm.action(2,1,S.Recall.ACTION) or not realm.action(2,2,S.Recall.ACTION): fail("Action sequence");return
	realm.step()
	if notices.back()!=[2,1] or p.p.distance_to(target)>1. or p.hp!=77. or p.ore!=1 or p.aether!=1: fail("Return changed progress or wrong town: "+str(notices.back()));return
	var saved:=Survey.new()
	if not saved.open("user://journey-2.fog"): fail("Reopen map");return
	var copy:={"p":Vector3.ZERO,"hp":150.,"max_hp":150.}
	saved.resume(copy)
	if copy.p.distance_to(target)>.1 or copy.hp!=77 or saved.towns!=3 or realm.personal[3].towns!=1: fail("Durable private recall");return
	var wild=S.Land.Wild
	var bridge:=Vector3(wild.Bridge.X,0,wild.Bridge.Z)
	if wild.surface(bridge)<=wild.raw_surface(bridge)+.5 or wild.Trails.nearest(bridge)>1. or wild.Trails.nearby(bridge,60.).is_empty(): fail("Walkable bridge and trade route");return
	var recovered:=Store.new()
	if not recovered.open("user://journey.json") or recovered.resume(keys[2]).profile.aether!=1 or recovered.resume(keys[2]).profile.ore!=1: fail("Ledger restore");return
	realm.close()
	print("PASS: shared ambient rewards, personal vein claims/reform, broad resource guidance, combat-safe recall, durable private map and unchanged progression, bridge deck matches trail")
	quit()
