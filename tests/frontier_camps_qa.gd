extends SceneTree
const FILE="user://trail-forge-fixture.json"
var api=load("res://trial_runtime.gd")
var realm:RefCounted
func _initialize(): call_deferred("run")
func fail(msg:String):
	push_error(msg)
	if realm: realm.close()
	quit(2)
func run():
	if not "--isolated-local-qa" in OS.get_cmdline_user_args() or FileAccess.file_exists(FILE): fail("Fresh isolated QA required");return
	var S=api.Sim
	var C=S.Camps
	var marker=PackedInt32Array([C.FEATURE,1])
	if not C.feature(marker) or C.feature(PackedInt32Array([C.FEATURE,0])) or not api.Protocol.decode_map(marker).is_empty(): fail("Capability framing");return
	var db=api.Store.new()
	if not db.open(FILE): fail("Ledger");return
	var hero:Dictionary=db.create("Kestrel",3,1)
	var partner:Dictionary=db.create("Flint",2,0)
	realm=api.World.new()
	realm.realm_transact=func(id,op):return db.transact(hero.hash if id==2 else partner.hash,op)
	if not realm.add_player(2,"Kestrel",3,1) or not realm.add_player(3,"Flint",2,0): fail("Join");return
	var p:Dictionary=realm.players[2]
	var ally:Dictionary=realm.players[3]
	var sim:RefCounted=realm.zones[0]
	# Seed only the disposable ledger with two legitimate hunt transactions.
	for i in range(2): db.transact(hero.hash,"hunt")
	realm.apply_profile(p,db.resume(hero.key).profile)
	var before=api.Store.read_json(FILE)
	var forge_action:int=S.Gear.action_code(1)
	for i in range(C.POINTS.size()):
		var camp:Vector3=C.POINTS[i]
		if S.Land.Sites.nearby(camp,90.)>=0 or C.forge(camp)>=0 or C.rest(camp)>=0: fail("Camp overlaps settlement or station");return
		for hunt in S.HUNTS+S.WildEncounters.HOMES:
			if camp.distance_to(hunt)<55.: fail("Hunt overlaps services");return
		for j in range(i):
			if camp.distance_to(C.POINTS[j])<100.: fail("Overlapping camps");return
		p.p=camp+C.FORGE_OFFSET
		if C.forge(p.p)!=i or not sim.can_forge(p): fail("Forge reach");return
		p.p=camp+C.REST_OFFSET
		if C.rest(p.p)!=i or sim.can_forge(p): fail("Hearth reach");return
		p.hp=20.
		sim.perform(p,5)
		if p.hp!=p.max_hp or p.p!=camp+C.REST_OFFSET: fail("Rest did not heal in place");return
	if api.Store.read_json(FILE)!=before: fail("Rest changed persistent data");return
	p.p=C.POINTS[0]+Vector3(0,0,-18)
	sim.perform(p,forge_action)
	if p.aether!=2 or p.relic!=0: fail("Remote request spent money");return
	p.p=C.POINTS[0]+C.FORGE_OFFSET
	p.hp=p.max_hp-27.
	p.travel_lock=1.
	sim.perform(p,forge_action)
	if p.relic!=0: fail("Travel lock bypass");return
	p.travel_lock=0.
	sim.perform(p,S.Dial.FORGE)
	if p.glass!=0: fail("Riverstride bypass");return
	sim.perform(p,forge_action)
	if p.relic!=1 or p.aether!=0 or p.max_hp-p.hp!=27. or ally.aether!=0 or ally.relic!=0: fail("Forge did not preserve damage/private balance");return
	p.hub_cd=0.
	sim.perform(p,forge_action)
	if p.aether!=0 or p.relic!=1: fail("Duplicate spend");return
	if not db.open(FILE): fail("Reopen");return
	var restored:Dictionary=db.resume(hero.key).profile
	if restored.relic!=1 or restored.aether!=0 or db.resume(partner.key).profile.relic!=0: fail("Durability/identity");return
	realm.close()
	print("PASS: seven separated camps; strict authority feature marker; heal in place; remote and travel-locked forging rejected; field forge preserves damage, currency, private identity and reload")
	quit()
