extends SceneTree
const Store=preload("res://realm_store.gd")
const P=preload("res://realm_progression.gd")
const S=preload("res://trial_sim.gd")
const World=preload("res://realm_world.gd")
const FILE="user://advancement-fixture.json"
var realm:RefCounted
func _initialize(): call_deferred("run")
func fail(note:String):
	push_error(note)
	if realm: realm.close()
	quit(2)
func run():
	if not "--isolated-local-qa" in OS.get_cmdline_user_args() or FileAccess.file_exists(FILE): fail("Fresh isolated directory required");return
	var db:=Store.new()
	if not db.open(FILE): fail("Open");return
	var a:=db.create("Aster",4,1)
	var b:=db.create("Briar",2,0)
	if a.is_empty() or b.is_empty() or db.transact(a.hash,"gather_dawnleaf").is_empty(): fail("v11 fixture");return
	var old:=FileAccess.get_file_as_bytes(FILE)
	if Store.read_json(FILE).version!=11: fail("Eager migration");return
	if not db.transact(a.hash,"train_0").is_empty(): fail("Unfunded training");return
	for i in range(4):
		if db.transact(a.hash,"hunt").is_empty(): fail("Hunt reward");return
	var first:Dictionary=db.resume(a.key).profile
	if first.advancement!=[100,0,0,0] or P.level(100)!=2 or P.points(first.advancement)!=1 or first.supplies!=[1,0,0] or first.aether!=4: fail("Atomic XP, loot, threshold");return
	var backup:=FILE+".v11-"+old.get_string_from_utf8().sha256_text().left(12)+".bak"
	if FileAccess.get_file_as_bytes(backup)!=old or Store.read_json(FILE).version!=12: fail("Preserved v11");return
	realm=World.new()
	realm.realm_transact=func(id,op):return db.transact(a.hash if id==2 else b.hash,op)
	if not realm.add_player(2,"Aster",4,1) or not realm.add_player(3,"Briar",2,0): fail("Join");return
	var sim:RefCounted=realm.zones[0]
	var hero:Dictionary=realm.players[2]
	sim.apply_profile(hero,first)
	hero.recall_combat=3.
	if sim.action(2,1,P.FIRST_ACTION): fail("Combat training");return
	sim.perform(hero,P.FIRST_ACTION)
	if hero.advancement!=first.advancement: fail("Execution guard");return
	hero.recall_combat=0.
	var tx:Callable=realm.realm_transact
	realm.realm_transact=func(_id,_op):return {}
	sim.perform(hero,P.FIRST_ACTION)
	if hero.advancement!=first.advancement: fail("Failed checkpoint granted skill");return
	realm.realm_transact=tx
	if not sim.action(2,1,P.FIRST_ACTION) or sim.action(2,1,P.FIRST_ACTION): fail("Sequence");return
	sim.perform(hero,P.FIRST_ACTION)
	sim.perform(hero,P.FIRST_ACTION+1)
	if hero.advancement!=[100,1,0,0] or P.points(hero.advancement)!=0: fail("Rank debit and overtraining");return
	if not is_equal_approx(P.factor(hero.advancement,0),1.03): fail("Damage perk");return
	if P.read(P.packet(hero.advancement))!=hero.advancement or not P.read(PackedInt32Array([P.FEATURE,99,1,0,0])).is_empty() or P.valid([200,1.5,0,0]) or P.valid([19000,7,7,7]): fail("Packet/funding validation");return
	if not db.open(FILE) or db.resume(a.key).profile.advancement!=[100,1,0,0] or db.resume(b.key).profile.advancement!=P.EMPTY or db.resume(a.key).profile.name!="Aster": fail("Persistent identity and isolation");return
	# Fund an evasion rank at level three and check actual sim cooldown.
	for i in range(8): db.transact(a.hash,"hunt")
	sim.apply_profile(hero,db.resume(a.key).profile)
	sim.perform(hero,P.FIRST_ACTION+2)
	hero.p=Vector3(24,0,24)
	sim.perform(hero,4)
	if not is_equal_approx(hero.dodge,1.8*.96): fail("Real evasion cooldown");return
	for i in range(12): db.transact(a.hash,"hunt")
	sim.apply_profile(hero,db.resume(a.key).profile)
	hero.recall_combat=0.
	sim.perform(hero,P.FIRST_ACTION+1)
	if hero.advancement!=[600,1,1,1]: fail("Third rank threshold");return
	var home:Vector3=S.HUNTS[0]
	hero.p=home+Vector3(0,0,2)
	sim.update_hunts()
	var target:Dictionary=sim.nearest_foe(hero.p,10.)
	if target.is_empty(): fail("Natural target");return
	var hp:float=target.hp
	sim.perform(hero,S.Target.encode(1,target.id))
	if not is_equal_approx(target.hp,hp-22.*1.03): fail("Real trained weapon damage");return
	sim.perform(hero,S.Target.encode(2,target.id))
	if not is_equal_approx(hero.power,5.5*.96): fail("Real trained signature cooldown");return
	realm.close()
	print("PASS: v11 -> v12 exact backup, atomic XP and Aether, level threshold, training combat/replay/write guards, persisted private ranks and actual damage, signature and dodge cooldowns")
	quit()
