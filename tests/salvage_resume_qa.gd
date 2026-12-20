extends SceneTree
## Disposable v14 ledger: authenticated ownership survives only the live
## authority's original drop deadline. No save or packet schema changes.
const World=preload("res://realm_world.gd")
const Store=preload("res://realm_store.gd")
const S=preload("res://trial_sim.gd")
const L=S.Loot
const FILE="user://salvage-resume-fixture.json"
var realm:RefCounted
var db:RefCounted
var keys:Dictionary={}
func _initialize(): call_deferred("run")
func fail(msg:String):
	push_error(msg)
	if realm: realm.close()
	quit(2)
func join(id:int,entry:Dictionary)->Dictionary:
	if not realm.add_player(id,entry.profile.name,entry.profile.people,entry.profile.style): return {}
	keys[id]=entry.hash
	var p:Dictionary=realm.players[id]
	p.commission_owner=entry.hash
	realm.apply_profile(p,entry.profile)
	p.travel_lock=0.
	p.hub_cd=0.
	return p
func run():
	if not "--isolated-local-qa" in OS.get_cmdline_user_args() or FileAccess.file_exists(FILE):fail("Fresh fixture required");return
	db=Store.new()
	if not db.open(FILE):fail("Ledger");return
	var a:Dictionary=db.create("Aster",4,1)
	var b:Dictionary=db.create("Briar",2,0)
	if not Store.atomic_json(FILE,{"version":14,"profiles":{a.hash:a.profile,b.hash:b.profile}}) or not db.open(FILE):fail("Seed v14");return
	realm=World.new()
	realm.realm_transact=func(id,op):return db.transact(keys[id],op)
	var hub:RefCounted=realm.zones[World.HUB]
	var p:=join(2,a)
	var q:=join(3,b)
	if p.is_empty() or q.is_empty():fail("Admit");return
	var home:Vector3=S.HUNTS[0]
	p.p=home+Vector3(0,0,2);q.p=p.p
	hub.update_hunts()
	var e:Dictionary=hub.nearest_foe(home,8.)
	if e.is_empty():fail("Hunt");return
	hub.enemy_damage(e,e.max_hp,p)
	var stash:Dictionary=hub.loot_cache(p)
	if stash.size()!=1 or not hub.loot_cache(q).is_empty() or p.aether!=1 or p.supplies!=[0,0,0]:fail("Earned private salvage");return
	var at:Vector3=stash[e.id].p
	var expiry:int=stash[e.id].expires
	if not realm.transfer(2,World.TRIAL) or not L.read(L.typed_packet(at,stash,hub.tick,false)).is_empty() or not realm.transfer(2,World.HUB) or hub.loot_cache(p)!=stash:fail("Zone departure/return");return
	realm.remove_player(2)
	realm.remove_player(3)
	var impostor:=join(2,db.resume(b.key))
	impostor.p=at
	if not hub.loot_cache(impostor).is_empty() or hub.loot_use(impostor):fail("Peer reuse leaked loot");return
	var returning:=join(9,db.resume(a.key))
	returning.p=at
	if hub.loot_cache(returning).size()!=1 or hub.loot_cache(returning)[e.id].expires!=expiry or returning.aether!=1:fail("Same identity, changed peer, unchanged deadline");return
	if not hub.loot_use(returning) or returning.supplies!=[0,1,0] or hub.loot_use(returning):fail("Single committed pickup");return
	# Expiry is never refreshed by departure; sweep also runs while empty.
	var cache:Dictionary=hub.loot_cache(returning)
	if not L.award(cache,{"id":999,"p":at,"profile":{"id":"forest"}},hub.tick):fail("Expiry setup");return
	var deadline:int=cache[999].expires
	realm.remove_player(9)
	realm.remove_player(2)
	hub.tick=deadline-1
	hub.step()
	for i in range(10):hub.step()
	if hub.personal_loot.has(a.hash):fail("Expired offline cache not reclaimed");return
	p=join(12,db.resume(a.key))
	hub.personal_loot[a.hash]={}
	if not L.award(hub.loot_cache(p),{"id":1000,"p":at,"profile":{"id":"forest"}},hub.tick):fail("Deletion setup");return
	realm.remove_player(12)
	if db.erase_profile(a.key).is_empty():fail("Delete");return
	hub.forget_loot(a.hash)
	var replacement:Dictionary=db.create("New Aster",0,0,a.key)
	p=join(16,replacement)
	p.p=at
	if not hub.loot_cache(p).is_empty() or hub.loot_use(p) or p.supplies!=[0,0,0]:fail("Deletion inherited salvage");return
	if not db.open(FILE) or Store.read_json(FILE).version!=14 or db.resume(b.key).profile.supplies!=[0,0,0]:fail("v14 isolated ledger");return
	realm.close()
	print("PASS: personal hunt salvage survives zone transfer and disconnect with no deadline refresh; peer reuse, private packets, exact-once pickup, empty-realm expiry and deletion/recreation isolated")
	quit()
