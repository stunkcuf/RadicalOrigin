extends SceneTree
## Same live ordinary encounter only: store-backed reward and identity checks.
const World=preload("res://realm_world.gd")
const S=World.Sim
const Store=preload("res://realm_store.gd")
const FILE="user://hunt-return-fixture.json"
var realm:RefCounted
var db:RefCounted
var owners:Dictionary={}
func _initialize():call_deferred("run")
func fail(why:String):
	push_error(why)
	if realm:realm.close()
	quit(2)
func join(id:int,entry:Dictionary)->Dictionary:
	if not realm.add_player(id,entry.profile.name,entry.profile.people,entry.profile.style):return {}
	var hero:Dictionary=realm.players[id]
	owners[id]=entry.hash
	hero.commission_owner=entry.hash
	realm.apply_profile(hero,entry.profile)
	realm.personal[id].resume(hero)
	realm.resume_local_return(id)
	return hero
func run():
	if not "--isolated-local-qa" in OS.get_cmdline_user_args() or FileAccess.file_exists(FILE):fail("Fresh fixture mandatory");return
	db=Store.new()
	if not db.open(FILE):fail("Ledger");return
	var a:Dictionary=db.create("Rook",2,0)
	var b:Dictionary=db.create("Aster",4,3)
	var c:Dictionary=db.create("Cedar",1,0)
	var d:Dictionary=db.create("Briar",3,3)
	if not Store.atomic_json(FILE,{"version":14,"profiles":{a.hash:a.profile,b.hash:b.profile,c.hash:c.profile,d.hash:d.profile}}) or not db.open(FILE):fail("Seed v14");return
	realm=World.new()
	realm.realm_transact=func(id,op):return db.transact(owners[id],op)
	var sim:RefCounted=realm.zones[0]
	var home:Vector3=S.HUNTS[0]
	var p:=join(2,a)
	var friend:=join(3,b)
	var spectator:=join(4,c)
	var healer:=join(5,d)
	for h in realm.players.values():h.p=home+Vector3(0,0,2)
	healer.p=home+Vector3(0,0,6)
	sim.update_hunts()
	var e:Dictionary=sim.nearest_foe(home,4.)
	if e.is_empty():fail("Natural hunt");return
	sim.perform(p,1)
	sim.hit_player_from_foe(p,25.,e)
	sim.perform(healer,S.Kit.ALTERNATE)
	if not e.contributors.get(2,false) or not e.contributors.has(5) or e.contributors[5]!=false:fail("Real hit and support");return
	realm.remove_player(2)
	realm.remove_player(5)
	if e.contributors.has(2) or e.contributors.has(5):fail("Offline ghost credit");return
	realm.remove_player(4)
	spectator=join(2,db.resume(c.key))
	if e.contributors.has(2):fail("Peer reuse credit");return
	p=join(7,db.resume(a.key))
	healer=join(8,db.resume(d.key))
	if not e.contributors.get(7,false) or not e.contributors.has(8) or e.contributors[8]!=false or realm.resume_local_return(7):fail("Single exact attack/support return");return
	# Friend earns the finish, no new action from two returned allies.
	for i in range(16):
		if not sim.foes.has(e.id):break
		friend.basic=0.;friend.power=0.
		sim.perform(friend,1)
		if sim.foes.has(e.id):sim.perform(friend,2)
	if sim.foes.has(e.id) or p.aether!=1 or healer.aether!=1 or friend.aether!=1 or spectator.aether!=0:fail("Single reward for actual contributors only");return
	if not sim.loot_cache(p).has(e.id) or not sim.loot_cache(healer).has(e.id) or not sim.loot_cache(friend).has(e.id) or not sim.loot_cache(spectator).is_empty():fail("Personal salvage isolation");return
	# Reset, despawn and an offline finish cannot award an old contribution.
	sim.hunt_return[0]=0;sim.update_hunts()
	e=sim.nearest_foe(home,4.)
	if e.is_empty():fail("Next hunt");return
	p.basic=0.;sim.perform(p,1)
	if not e.contributors.has(7):fail("Second hit");return
	realm.remove_player(7)
	e.contributors.clear();e.reset_tick=sim.tick;e.hp=e.max_hp;e.alert=true
	p=join(9,db.resume(a.key))
	if e.contributors.has(9):fail("Reset credit revived");return
	p.basic=0.;sim.perform(p,1)
	realm.remove_player(9)
	for i in range(16):
		if not sim.foes.has(e.id):break
		friend.basic=0.;friend.power=0.;sim.perform(friend,1)
		if sim.foes.has(e.id):sim.perform(friend,2)
	if sim.foes.has(e.id):fail("Offline finish");return
	p=join(10,db.resume(a.key))
	if p.aether!=1 or friend.aether!=2:fail("Offline reward or stale kill");return
	sim.hunt_return[0]=0;sim.update_hunts()
	e=sim.nearest_foe(home,4.)
	p.basic=0.;sim.perform(p,1)
	realm.remove_player(10)
	realm.tick+=World.LOCAL_RETURN_TICKS
	p=join(11,db.resume(a.key))
	if e.contributors.has(11):fail("Expired contribution");return
	var reopened:=Store.new()
	if not reopened.open(FILE) or reopened.profiles[a.hash].aether!=1 or reopened.profiles[b.hash].aether!=2 or reopened.profiles[c.hash].aether!=0 or reopened.profiles[d.hash].aether!=1:fail("Durable independent rewards");return
	if reopened.profiles[a.hash].has("hunts") or Store.read_json(FILE).version!=14:fail("Schema");return
	print("PASS: real direct/support contributors return once, new peer isolation, friend finishes and private loot, reset/expired/offline finish excluded, exact v14 ledger")
	realm.close();quit()
