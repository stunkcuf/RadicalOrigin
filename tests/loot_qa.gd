extends SceneTree
## Real store + production server simulation, disposable identities only.
const World=preload("res://realm_world.gd")
const Store=preload("res://realm_store.gd")
const S=preload("res://trial_sim.gd")
const L=S.Loot
const FILE="user://loot-fixture.json"
var realm:RefCounted
func _initialize(): call_deferred("run")
func fail(msg:String):
	push_error(msg)
	if realm: realm.close()
	quit(2)
func run():
	if not "--isolated-local-qa" in OS.get_cmdline_user_args() or FileAccess.file_exists(FILE): fail("Fresh isolated QA required");return
	var db:=Store.new()
	if not db.open(FILE): fail("Store");return
	var a:=db.create("Aster",4,1)
	var b:=db.create("Briar",2,0)
	var c:=db.create("Cedar",0,3)
	var keys={2:a.hash,3:b.hash,4:c.hash}
	realm=World.new()
	realm.realm_transact=func(id,op):return db.transact(keys[id],op)
	for id in keys:
		if not realm.add_player(id,["Aster","Briar","Cedar"][id-2],4,1): fail("Join");return
	var sim:RefCounted=realm.zones[0]
	var p:Dictionary=realm.players[2]
	var q:Dictionary=realm.players[3]
	var spectator:Dictionary=realm.players[4]
	var home:Vector3=S.HUNTS[0]
	for hero in [p,q,spectator]: hero.p=home+Vector3(0,0,2)
	sim.update_hunts()
	var foe:Dictionary=sim.nearest_foe(home,8.)
	if foe.is_empty() or not L.eligible(foe): fail("Forest encounter");return
	sim.enemy_damage(foe,12.,q)
	sim.enemy_damage(foe,foe.max_hp,p)
	if p.aether!=1 or q.aether!=1 or spectator.aether!=0 or not sim.personal_loot.has(2) or not sim.personal_loot.has(3) or sim.personal_loot.has(4): fail("Contribution eligibility");return
	var cache:Dictionary=sim.personal_loot[2]
	var other:Dictionary=sim.personal_loot[3]
	if cache.size()!=1 or other.size()!=1 or p.supplies!=S.Supplies.EMPTY: fail("Physical, personal drop");return
	var raw:=L.packet(p.p,cache,sim.tick,true)
	var view:Variant=L.read(raw)
	if not view is Dictionary or view.size()!=1 or not view.has(foe.id): fail("Packet");return
	if not L.read(L.packet(p.p,cache,sim.tick,false)).is_empty() or not L.read(L.packet(p.p+Vector3(100,0,0),cache,sim.tick,true)).is_empty(): fail("AOI");return
	if L.read(PackedInt32Array([L.FEATURE,1,99999999,0]))!=null or L.read(PackedInt32Array([L.FEATURE,1,0,0,1,0,0]))!=null or L.read(PackedInt32Array([L.FEATURE,1]))!=null: fail("Invalid packet");return
	var at:Vector3=cache[foe.id].p
	spectator.p=at
	sim.loot_use(spectator)
	if spectator.supplies!=S.Supplies.EMPTY or cache.size()!=1 or other.size()!=1: fail("Spectator theft");return
	p.p=at+Vector3(5,0,0)
	if sim.loot_use(p) or p.supplies!=S.Supplies.EMPTY: fail("Remote pickup");return
	p.p=at
	p.hp=0.
	if sim.loot_use(p): fail("Downed pickup");return
	p.hp=40.
	p.travel_lock=1.
	if sim.loot_use(p): fail("Travel lock pickup");return
	p.travel_lock=0.
	p.hub_cd=0.
	var transaction:Callable=realm.realm_transact
	realm.realm_transact=func(_id,_op):return {}
	if not sim.loot_use(p) or cache.size()!=1 or p.supplies!=S.Supplies.EMPTY: fail("Rejected write lost/awarded loot");return
	realm.realm_transact=transaction
	p.supplies[1]=99
	if not sim.loot_use(p) or cache.size()!=1: fail("Full pouch");return
	p.supplies[1]=0
	if not sim.loot_use(p) or p.supplies!=[0,1,0] or p.hp!=40. or not cache.is_empty() or other.size()!=1: fail("Atomic pickup");return
	p.hub_cd=0.
	if sim.loot_use(p) or p.supplies!=[0,1,0]: fail("Repeat pickup");return
	q.p=at
	sim.tick+=L.REST
	if sim.loot_use(q) or q.supplies!=S.Supplies.EMPTY or not other.is_empty(): fail("Expired");return
	# Exclude story mobs, bound the cache, and erase outstanding drops on leave.
	for i in range(L.LIMIT):
		if not L.award(other,{"id":100+i,"p":at,"profile":{"id":"forest"}},sim.tick): fail("Cap setup");return
	if L.award(other,{"id":400,"p":at,"profile":{"id":"forest"}},sim.tick) or L.eligible({"profile":{"id":"relay"}}) or L.eligible({"profile":{"id":"forest"},"chapter":1}): fail("Cap or eligibility");return
	realm.remove_player(3)
	if sim.personal_loot.has(3): fail("Departure cleanup");return
	if not db.open(FILE) or Store.read_json(FILE).version!=12 or db.resume(a.key).profile.supplies!=[0,1,0] or db.resume(b.key).profile.supplies!=S.Supplies.EMPTY or db.resume(c.key).profile.supplies!=S.Supplies.EMPTY: fail("Durable inventory and isolation");return
	realm.close()
	print("PASS: forest hunt personal salvage for each contributor, spectator/range/death/travel guards, bounded private packet, failed write/full stack retention, exact-once pickup, expiry, departure and v12 cold reload")
	quit()
