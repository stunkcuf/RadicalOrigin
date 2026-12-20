extends SceneTree
const FILE="user://supplies-fixture.json"
const Store=preload("res://realm_store.gd")
const World=preload("res://realm_world.gd")
const S=preload("res://trial_sim.gd")
const H=S.Herbs
const Supply=S.Supplies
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
	if a.is_empty() or b.is_empty(): fail("Create");return
	var original:=FileAccess.get_file_as_bytes(FILE)
	if Store.read_json(FILE).version!=10: fail("No eager migration");return
	realm=World.new()
	realm.realm_transact=func(id,op):return db.transact(a.hash if id==2 else b.hash,op)
	if not realm.add_player(2,"Aster",4,1) or not realm.add_player(3,"Briar",2,0): fail("Join");return
	var sim:RefCounted=realm.zones[0]
	var p:Dictionary=realm.players[2]
	var q:Dictionary=realm.players[3]
	var c:=Vector2i(0,0)
	p.p=H.point(c)+Vector3(5,0,0)
	sim.perform(p,5)
	if p.supplies!=Supply.EMPTY: fail("Remote gather");return
	p.p=H.point(c)
	q.p=p.p
	p.hp=50.
	sim.perform(p,5)
	if H.read(H.packet(q,sim.node_claims(q,sim.herb_return),sim.tick,true)).nodes[c]: fail("Other player lost node");return
	sim.perform(q,5)
	if p.supplies!=[1,0,0] or q.supplies!=[1,0,0] or p.hp!=50. or p.commission_active: fail("Independent shared gather");return
	var raw:=H.packet(p,sim.node_claims(p,sim.herb_return),sim.tick,true)
	var received:=H.read(raw)
	if received.stock!=[1,0,0] or not received.nodes[c] or not H.read(PackedInt32Array([Supply.FEATURE,100,0,0])).is_empty(): fail("Replication");return
	if not H.read(PackedInt32Array([Supply.FEATURE,0,0,0,0,0,0,0,0,0])).is_empty(): fail("Duplicate node");return
	p.p=H.point(Vector2i(-1,-1))
	p.hub_cd=0.
	sim.perform(p,5)
	p.p=H.point(Vector2i(-1,0))
	p.hub_cd=0.
	sim.perform(p,5)
	if p.supplies!=[2,1,0]: fail("Ingredients");return
	p.hub_cd=0.
	sim.perform(p,Supply.BREW)
	if p.supplies!=[2,1,0]: fail("Remote brew");return
	p.p=S.WORKSHOP
	sim.perform(p,Supply.BREW)
	if p.supplies!=[0,0,1] or p.hp!=50.: fail("Craft or unexpected heal");return
	p.hub_cd=0.
	sim.perform(p,Supply.BREW)
	if p.supplies!=[0,0,1]: fail("Craft without materials");return
	p.hp=p.max_hp
	sim.perform(p,Supply.DRINK)
	if p.supplies[2]!=1: fail("Wasted at full HP");return
	p.hp=50.
	p.heal=3.
	sim.perform(p,Supply.DRINK)
	if p.supplies[2]!=1 or p.hp!=50.: fail("Shared cooldown");return
	p.heal=0.
	p.hp=0.
	sim.perform(p,Supply.DRINK)
	if p.supplies[2]!=1: fail("Consumed while down");return
	p.hp=50.
	sim.perform(p,Supply.DRINK)
	if p.supplies[2]!=0 or p.hp!=minf(115.,p.max_hp) or p.heal!=Supply.RECOVERY: fail("Tonic effect");return
	sim.tick+=H.REST
	q.hub_cd=0.
	sim.perform(q,5)
	if q.supplies!=[2,0,0]: fail("Personal regen");return
	var backup:=FILE+".v10-"+original.get_string_from_utf8().sha256_text().left(12)+".bak"
	if FileAccess.get_file_as_bytes(backup)!=original: fail("Legacy bytes");return
	if not db.open(FILE) or Store.read_json(FILE).version!=12 or db.resume(a.key).profile.supplies!=[0,0,0] or db.resume(b.key).profile.supplies!=[2,0,0]: fail("v12 persistence");return
	if db.resume(a.key).profile.name!="Aster" or db.resume(b.key).profile.name!="Briar": fail("Identity");return
	var full:=[99,99,20]
	if Supply.change(full,"gather_dawnleaf") or Supply.change(full,"brew_tonic") or full!=[99,99,20]: fail("Caps");return
	# Simulate a rejected durable transaction without modifying real files.
	realm.realm_transact=func(_id,_op):return {}
	p.p=H.point(Vector2i(0,0))
	p.hub_cd=0.
	sim.herb_return.clear()
	sim.perform(p,5)
	if p.supplies!=Supply.EMPTY or not sim.herb_return.is_empty(): fail("Failed checkpoint awarded or depleted");return
	realm.close()
	print("PASS: independent shared materials, bankless stacking, range, regeneration, atomic brew, recovery cooldown, v10 backup, v12 reload, cap, failed write and identities")
	quit()
