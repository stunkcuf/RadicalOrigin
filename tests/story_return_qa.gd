extends SceneTree
## Same live story encounter only: store-backed reward and identity checks.
const World=preload("res://realm_world.gd")
const S=World.Sim
const Store=preload("res://realm_store.gd")
const FILE="user://story-return-fixture.json"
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
	var b:Dictionary=db.create("Aster",4,0)
	var c:Dictionary=db.create("Cedar",1,0)
	var d:Dictionary=db.create("Briar",3,3)
	if not Store.atomic_json(FILE,{"version":14,"profiles":{a.hash:a.profile,b.hash:b.profile,c.hash:c.profile,d.hash:d.profile}}) or not db.open(FILE):fail("Seed v14");return
	realm=World.new()
	realm.realm_transact=func(id,op):return db.transact(owners[id],op)
	var sim:RefCounted=realm.zones[0]
	var home:Vector3=S.Story.home(0,0)
	var p:=join(2,a)
	var friend:=join(3,b)
	var spectator:=join(4,c)
	var healer:=join(5,d)
	for h in realm.players.values():h.p=home+Vector3(0,0,2)
	healer.p=home+Vector3(0,0,6)
	sim.update_hunts()
	var e:Dictionary=story_foe(sim,0)
	if e.is_empty():fail("Natural story guardian");return
	sim.perform(p,1)
	sim.hit_player_from_foe(p,25.,e)
	sim.perform(healer,S.Kit.ALTERNATE)
	if not e.contributors.get(2,false) or not e.contributors.has(5) or e.contributors[5]!=false:fail("Real hit and support");return
	var position:Vector3=p.p
	var wound:float=p.hp
	var clock:float=p.basic
	var heal_at:Vector3=healer.p
	var heal_clock:float=healer.power
	realm.remove_player(2)
	realm.remove_player(5)
	if e.contributors.has(2) or e.contributors.has(5):fail("Offline ghost credit");return
	realm.remove_player(4)
	spectator=join(2,db.resume(c.key))
	if e.contributors.has(2):fail("Peer reuse credit");return
	p=join(7,db.resume(a.key))
	healer=join(8,db.resume(d.key))
	if p.p!=position or healer.p!=heal_at or p.hp!=wound or p.basic!=clock or healer.power!=heal_clock:fail("Tidewatch exact return");return
	if not e.contributors.get(7,false) or not e.contributors.has(8) or e.contributors[8]!=false or realm.resume_local_return(7):fail("Single exact attack/support return");return
	# Friend earns the finish, no new action from two returned allies.
	for i in range(16):
		if not sim.foes.has(e.id):break
		friend.basic=0.;friend.power=0.
		sim.perform(friend,1)
		if sim.foes.has(e.id):sim.perform(friend,2)
	if sim.foes.has(e.id) or p.story[0]!=8 or healer.story[0]!=8 or friend.story[0]!=8 or spectator.story[0]!=0:fail("Single guardian flag for actual contributors only");return
	for h in realm.players.values():
		if h.aether!=0 or not sim.loot_cache(h).is_empty():fail("No ordinary hunt rewards");return
	# Reset and offline completion must never restore previous engagement.
	home=S.Story.home(0,1)
	for h in realm.players.values():h.p=home+Vector3(0,0,2)
	sim.update_hunts();e=story_foe(sim,1)
	if e.is_empty():fail("Next guardian");return
	p.basic=0.;sim.perform(p,1)
	if not e.contributors.has(7):fail("Second hit");return
	realm.remove_player(7)
	e.contributors.clear();e.reset_tick=sim.tick;e.hp=e.max_hp;e.alert=true
	p=join(9,db.resume(a.key))
	if e.contributors.has(9):fail("Reset credit revived");return
	p.basic=0.;sim.perform(p,1)
	if not e.contributors.has(9):fail("New engagement");return
	realm.remove_player(9)
	for i in range(16):
		if not sim.foes.has(e.id):break
		friend.basic=0.;friend.power=0.
		sim.perform(friend,1)
		if sim.foes.has(e.id):sim.perform(friend,2)
	if sim.foes.has(e.id):fail("Offline finish");return
	p=join(10,db.resume(a.key))
	if p.story[0]!=8 or friend.story[0]!=24:fail("Offline reward or stale kill");return
	# Longer disconnect uses existing safe hearth / excludes prior credit;
	# fresh far-wilderness and downed heroes remain outside short-return scope.
	home=S.Story.home(0,2);p.p=home+Vector3(0,0,2);friend.p=p.p
	sim.update_hunts();e=story_foe(sim,2)
	if e.is_empty():fail("Third guardian");return
	p.basic=0.;sim.perform(p,1)
	realm.remove_player(10)
	realm.tick+=World.LOCAL_RETURN_TICKS
	p=join(11,db.resume(a.key))
	if e.contributors.has(11) or p.p==home+Vector3(0,0,2):fail("Expired contribution/position");return
	p.p=S.Story.home(1,0);realm.remove_player(11)
	if realm.local_returns.has(a.hash):fail("Outer wilderness return cached");return
	p=join(12,db.resume(a.key));p.p=home;p.hp=0.;realm.remove_player(12)
	if realm.local_returns.has(a.hash):fail("Downed hero return cached");return
	var reopened:=Store.new()
	if not reopened.open(FILE) or reopened.profiles[a.hash].story[0]!=8 or reopened.profiles[b.hash].story[0]!=24 or reopened.profiles[c.hash].story[0]!=0 or reopened.profiles[d.hash].story[0]!=8:fail("Durable independent story flags");return
	if reopened.profiles[a.hash].has("hunts") or Store.read_json(FILE).version!=14:fail("Schema");return
	print("PASS: exact Tidewatch positions, wounds, clocks; direct/support return once, peer isolation, no offline/reset/expired/downed/outer credit, no hunt rewards, exact stored story flags")
	realm.close();quit()
func story_foe(sim:RefCounted,site:int)->Dictionary:
	for e in sim.foes.values():
		if e.get("chapter",-1)==0 and e.site==site:return e
	return {}
