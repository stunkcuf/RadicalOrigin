extends SceneTree
## No saved-schema change: same-process authenticated return only.
const World=preload("res://realm_world.gd")
const Store=preload("res://realm_store.gd")
const Sim=World.Sim
const FILE="user://local-return-fixture.json"
var realm:RefCounted
var db:RefCounted
func _initialize(): call_deferred("run")
func fail(msg:String):
	push_error(msg)
	if realm: realm.close()
	quit(2)
func join(id:int,entry:Dictionary)->Dictionary:
	if not realm.add_player(id,entry.profile.name,entry.profile.people,entry.profile.style):return {}
	var hero:Dictionary=realm.players[id]
	hero.commission_owner=entry.hash
	realm.apply_profile(hero,entry.profile)
	realm.personal[id].resume(hero)
	realm.resume_local_return(id)
	return hero
func run():
	if not "--isolated-local-qa" in OS.get_cmdline_user_args() or FileAccess.file_exists(FILE):fail("Fresh isolated fixture mandatory");return
	db=Store.new()
	if not db.open(FILE):fail("Ledger");return
	var a:Dictionary=db.create("Aster",4,1)
	var b:Dictionary=db.create("Briar",2,0)
	if not Store.atomic_json(FILE,{"version":14,"profiles":{a.hash:a.profile,b.hash:b.profile}}) or not db.open(FILE):fail("Seed v14");return
	realm=World.new()
	var p:=join(2,a)
	var q:=join(3,b)
	p.p=Sim.HUNTS[0]+Vector3(4,0,1)
	if Sim.Land.Wild.edge(p.p)>.02:fail("Expected local region");return
	var pos:Vector3=p.p
	p.hp=37.5;p.yaw=.75;p.power=4.;p.heal=5.;p.dodge=1.;p.recall_combat=8.;p.move=Vector2.RIGHT;p.last_input=99;p.last_action=99;p.queued=[1];p.field_contrib=true
	realm.remove_player(2)
	realm.remove_player(3)
	if realm.local_returns.size()!=2 or realm.local_returns[a.hash].p!=pos:fail("Identity-keyed cache");return
	for i in range(20):realm.step()
	var other:=join(2,db.resume(b.key))
	if other.p==pos or other.hp!=other.max_hp:fail("Peer reuse disclosed old session");return
	var same:=join(9,db.resume(a.key))
	if same.p!=pos or same.hp!=37.5 or same.yaw!=.75 or absf(same.power-3.)>.001 or absf(same.heal-4.)>.001 or same.dodge!=0. or absf(same.recall_combat-7.)>.001:fail("Position, wounds and clock continuity");return
	if same.move!=Vector2.ZERO or not same.queued.is_empty() or same.last_input!=0 or same.last_action!=0 or same.field_contrib or realm.resume_local_return(9):fail("Replay or repeat resume");return
	realm.remove_player(9)
	realm.remove_player(2)
	var deadline:int=realm.tick+World.LOCAL_RETURN_TICKS
	realm.tick=deadline-1
	for i in range(21):realm.step()
	if not realm.local_returns.is_empty():fail("Expired cache not swept empty realm");return
	p=join(12,db.resume(a.key))
	if p.p==pos or p.hp!=p.max_hp:fail("Expired return used");return
	p.p=pos;p.hp=0.
	realm.remove_player(12)
	if realm.local_returns.has(a.hash):fail("Downed return");return
	p=join(13,db.resume(a.key))
	p.p=pos
	if not realm.transfer(13,World.TRIAL):fail("Transfer");return
	realm.remove_player(13)
	if realm.local_returns.has(a.hash):fail("Encounter reentry cached");return
	p=join(14,db.resume(a.key));p.p=pos
	realm.remove_player(14)
	if db.erase_profile(a.key).is_empty():fail("Delete");return
	realm.forget_local_return(a.hash)
	p=join(15,db.create("Replacement",0,0,a.key))
	if p.p==pos or p.hp!=p.max_hp or realm.local_returns.has(a.hash):fail("Deleted identity inherited old return");return
	realm.close()
	if not realm.local_returns.is_empty() or not db.open(FILE) or Store.read_json(FILE).version!=14:fail("Cold close changed ledger");return
	print("PASS: authenticated short local return restores position/wounds/cooldowns; changed peers, queued input reset, expiry, downed/encounter fallback, deletion/cold isolation")
	quit()
