extends SceneTree
## Server-owned multi-kind personal salvage + shared landmark provisions.
const World=preload("res://realm_world.gd")
const Store=preload("res://realm_store.gd")
const S=preload("res://trial_sim.gd")
const L=S.Loot
const Sites=S.Landmarks
const FILE="user://field-rewards-fixture.json"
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
	for i in range(3):
		var home:Vector3=S.HUNTS[i]
		for hero in [p,q,spectator]: hero.p=home+Vector3(0,0,2);hero.hub_cd=0.
		sim.update_hunts()
		var e:Dictionary=sim.nearest_foe(home,8.)
		var kind:int=[L.RESIN,L.LEAF,L.TONIC][i]
		if e.is_empty() or L.kind_for(e)!=kind: fail("Species-specific loot "+str(i));return
		var before:Array=p.supplies.duplicate()
		sim.enemy_damage(e,8.,q)
		sim.enemy_damage(e,e.max_hp,p)
		if p.aether!=i+1 or q.aether!=i+1 or spectator.aether!=0 or p.supplies!=before: fail("Kill contribution and no auto-loot");return
		var drop:Dictionary=sim.personal_loot[2][e.id]
		var typed:Variant=L.read(L.typed_packet(p.p,sim.personal_loot[2],sim.tick,true))
		var legacy:Variant=L.read(L.packet(p.p,sim.personal_loot[2],sim.tick,true))
		if typed[e.id].kind!=kind or drop.kind!=kind or legacy.has(e.id)!=(kind==L.RESIN): fail("Typed and backward packet");return
		if not L.read(L.typed_packet(p.p+Vector3(100,0,0),sim.personal_loot[2],sim.tick,true)).is_empty(): fail("AOI");return
		spectator.p=drop.p
		if sim.loot_use(spectator) or spectator.supplies!=[0,0,0]: fail("Spectator theft");return
		p.p=drop.p+Vector3(4,0,0)
		if sim.loot_use(p): fail("Remote pickup");return
		p.p=drop.p
		p.supplies[kind]=S.Supplies.LIMITS[kind]
		if not sim.loot_use(p) or not sim.personal_loot[2].has(e.id): fail("Full stack consumed");return
		p.supplies=before.duplicate()
		var tx:Callable=realm.realm_transact
		realm.realm_transact=func(_id,_op):return {}
		if not sim.loot_use(p) or not sim.personal_loot[2].has(e.id): fail("Failed pickup consumed");return
		realm.realm_transact=tx
		before[kind]+=1
		if not sim.loot_use(p) or p.supplies!=before or sim.personal_loot[2].has(e.id): fail("Committed pickup");return
		p.hub_cd=0.
		if sim.loot_use(p): fail("Double pickup");return
		q.p=drop.p
		if not sim.loot_use(q) or q.supplies!=before: fail("Separate contributor pickup");return
	if p.supplies!=[1,1,1] or L.read(PackedInt32Array([L.TYPED,1,0,0,3]))!=null or L.read(PackedInt32Array([L.TYPED,1,0,0,2,1,0,0,0]))!=null: fail("Typed validation");return
	for i in range(Sites.POINTS.size()):
		var at:Vector3=Sites.POINTS[i]
		var kind:int=Sites.KINDS[i]
		var before:Array=p.supplies.duplicate()
		var other:Array=q.supplies.duplicate()
		p.hub_cd=0.;q.hub_cd=0.
		p.p=at+Vector3(4,0,0)
		if sim.landmark_use(p): fail("Remote landmark");return
		p.p=at;q.p=at
		if S.Land.Wild.height(at)<.1 and S.Land.Wild.edge(at)>0: fail("Landmark underwater");return
		if Sites.read(Sites.packet(at+Vector3(200,0,0),sim.landmark_return,sim.tick,true)).size()!=0: fail("Fog station exposure");return
		p.travel_lock=1.
		if sim.landmark_use(p): fail("Travel guard");return
		p.travel_lock=0.;p.hp=0.
		if sim.landmark_use(p): fail("Dead guard");return
		p.hp=p.max_hp
		var tx:Callable=realm.realm_transact
		realm.realm_transact=func(_id,_op):return {}
		if not sim.landmark_use(p) or sim.landmark_return.has(i) or p.supplies!=before: fail("Failed landmark commit");return
		realm.realm_transact=tx
		before[kind]+=1
		if not sim.landmark_use(p) or p.supplies!=before or not Sites.read(Sites.packet(at,sim.landmark_return,sim.tick,true))[i]: fail("Landmark commit");return
		if not sim.landmark_use(q) or q.supplies!=other: fail("Shared depletion");return
		sim.tick+=Sites.REST
		other[kind]+=1
		if not sim.landmark_use(q) or q.supplies!=other: fail("Renewable supply");return
	if p.supplies!=[2,2,2] or q.supplies!=[2,2,2] or Sites.read(PackedInt32Array([Sites.FEATURE,1,2]))!=null or not Sites.read(Sites.packet(p.p,sim.landmark_return,sim.tick,false)).is_empty(): fail("Landmark protocol");return
	var bag=preload("res://realm_inventory.gd")
	var old_items:Array=bag.listed(p,p.story,true,p.supplies,1,3019)
	var new_items:Array=bag.listed(p,p.story,true,p.supplies,1,3022)
	if old_items[0].info.contains("dusk hunters") or not new_items[0].info.contains("dusk hunters") or old_items[2].info.contains("elite guardians") or not new_items[2].info.contains("elite guardians"): fail("Build-aware tooltips");return
	if not db.open(FILE) or Store.read_json(FILE).version!=11 or db.resume(a.key).profile.supplies!=[2,2,2] or db.resume(b.key).profile.supplies!=[2,2,2] or db.resume(c.key).profile.supplies!=[0,0,0]: fail("Cold reload without schema change");return
	realm.close()
	print("PASS: forest/resin, dusk/leaf, elite/tonic; personal contribution, legacy/typed packets, full/failed write/range guards, three landmarks, shared depletion and reform, same v11 durable stocks")
	quit()
