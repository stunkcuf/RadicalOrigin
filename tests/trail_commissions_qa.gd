extends SceneTree
const FILE="user://trail-work-fixture.json"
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
	var F=S.FieldJobs
	for mask in [0,1,127,F.ALL]:
		if F.read(F.packet(mask))!=mask or not api.Protocol.decode_map(F.packet(mask)).is_empty(): fail("Legacy wire");return
	if F.read(F.packet(-1))!=-1 or F.read(F.packet(F.ALL+1))!=-1: fail("Malformed mask");return
	var db=api.Store.new()
	if not db.open(FILE): fail("Ledger");return
	var a:Dictionary=db.create("Kestrel",3,1)
	var b:Dictionary=db.create("Flint",2,0)
	realm=api.World.new()
	realm.realm_transact=func(id,op):return db.transact(a.hash if id==2 else b.hash,op)
	if not realm.add_player(2,"Kestrel",3,1) or not realm.add_player(3,"Flint",2,0): fail("Join");return
	var sim:RefCounted=realm.zones[0]
	var p:Dictionary=realm.players[2]
	var q:Dictionary=realm.players[3]
	p.p=C.POINTS[0]+C.KEEPER_OFFSET
	q.p=p.p
	p.hp=65.
	sim.perform(p,5)
	sim.perform(q,5)
	if not p.commission_active or not q.commission_active or p.hp!=65.: fail("Accept or unintended heal");return
	p.hub_cd=0.
	q.hub_cd=0.
	p.p=F.point(0)
	q.p=p.p
	sim.perform(p,5)
	if p.ore!=1 or q.ore!=0 or sim.field_mask(p)!=1 or sim.field_mask(q)!=0 or p.hp!=65.: fail("Separate claim masks");return
	sim.perform(q,5)
	if p.ore!=1 or q.ore!=1 or sim.field_mask(q)!=1 or p.hp!=65.: fail("Each hero gathers their own share");return
	var old:int=sim.tick
	sim.tick+=F.COOLDOWN-1
	q.hub_cd=0.
	sim.perform(q,5)
	if q.ore!=1: fail("Early regeneration");return
	sim.tick=old+F.COOLDOWN
	sim.perform(q,5)
	if q.ore!=2: fail("Regeneration");return
	# Every deposit is uniquely placed and can be harvested using bounded E.
	for i in range(F.COUNT):
		var point:Vector3=F.point(i)
		if F.at(point)!=i or S.Land.Sites.nearby(point,140.)>=0 or C.nearby(point,30.)>=0: fail("Bad geographic deposit");return
		for hunt in S.HUNTS+S.WildEncounters.HOMES:
			if hunt.distance_to(point)<50.: fail("Deposit inside hunt territory");return
	p.p=F.point(1)+Vector3(8,0,0)
	p.hub_cd=0.
	sim.perform(p,5)
	if p.ore!=1: fail("Remote gather");return
	for i in [1,2]:
		p.p=F.point(i)
		p.hub_cd=0.
		sim.perform(p,5)
	if p.ore!=3 or p.hp!=65.: fail("Gather");return
	# Finish at another camp and retain the exact identity; no separate quest.
	p.p=C.POINTS[1]+C.FORGE_OFFSET
	p.hub_cd=0.
	sim.perform(p,5)
	if p.seal!=1 or p.ore!=0 or p.hp!=65.: fail("Forge");return
	p.p=C.POINTS[2]+C.KEEPER_OFFSET
	p.hub_cd=0.
	sim.perform(p,5)
	if p.commission_active or p.seal!=0 or p.commissions!=1 or p.aether!=1 or p.max_hp!=116. or p.hp!=71. or q.ore!=2 or q.aether!=0: fail("Delivery or private progression");return
	# Repeated E accepts the next optional job but cannot claim another reward.
	p.hub_cd=0.
	sim.perform(p,5)
	p.hub_cd=0.
	sim.perform(p,5)
	if p.aether!=1 or p.commissions!=1: fail("Duplicate reward");return
	if not db.open(FILE): fail("Reload");return
	if db.resume(a.key).profile.commissions!=1 or db.resume(a.key).profile.aether!=1 or db.resume(b.key).profile.ore!=2: fail("Persist separate profiles");return
	realm.close()
	print("PASS: 21 unique deposits, old map decoder, personal depletion and timed regeneration, remote gather blocked, cross-camp commission, duplicate reward blocked, HP and identities retained")
	quit()
