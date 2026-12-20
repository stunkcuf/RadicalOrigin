extends SceneTree
const S=preload("res://trial_sim.gd")
const L=S.ChampionLink
const W=preload("res://realm_world.gd")
const Store=preload("res://realm_store.gd")
var realm:RefCounted
var ledger:=Store.new()
var keys:Dictionary={}
var errors:=0
func _initialize():run.call_deferred()
func check(ok:bool,msg:String):
	if not ok:
		errors+=1
		push_error(msg)
func transact(id:int,op:String)->Dictionary:return ledger.transact(keys[id].sha256_text(),op)
func champion(sim,i:int)->Dictionary:
	var home:Vector3=S.Champions.HOMES[i]
	for p in sim.players.values():
		p.p=home+Vector3(0,0,2)
		p.travel_lock=0.
		p.hp=p.max_hp
		p.invuln=0.
		p.expanded_view=true
		p.counter_view=true
		p.champion_link_view=p.id in [2,3]
	sim.update_hunts()
	sim.encounter_views.clear() # QA placed players directly; real movement refreshes this each tick.
	for e in sim.foes.values():
		if e.get("champion",-1)==i:
			e.p=home
			e.alert=true
			e.cd=99.
			return e
	return {}
func arm_both(sim,e:Dictionary,ids:Array):
	e.p=e.home
	e.cast=S.Combat.cast("hammer" if e.champion==0 else "howl",e.p,e.p)
	e.wind=.05
	e.sequence+=1
	for id in ids:
		var p:Dictionary=sim.players[id]
		p.p=e.p+Vector3(0,0,1)
		p.move=Vector2.ZERO
		p.yaw=0.
		p.dodge=0.
		p.basic=0.
		p.travel_lock=0.
		p.invuln=0.
		p.hp=p.max_hp
		S.Counter.clear(p)
		sim.perform(p,4)
	sim.step()
	for id in ids: check(S.Counter.ready(sim.players[id],e,sim.tick),"Actual Shift and warning opening "+str(id))
func hit(sim,e:Dictionary,id:int):
	var p:Dictionary=sim.players[id]
	p.p=e.p+Vector3(0,0,1)
	p.basic=0.
	sim.perform(p,S.Target.encode(1,e.id))
func status(sim,id:int)->Dictionary:return L.read(L.packet(sim.players[id],sim.foes,sim.players,sim.tick,true))
func run():
	if not "--isolated-local-qa" in OS.get_cmdline_user_args() or FileAccess.file_exists("user://champion-link.json"):quit(3);return
	if not ledger.open("user://champion-link.json"):quit(3);return
	realm=W.new()
	realm.realm_transact=transact
	var sim:RefCounted=realm.zones[0]
	for id in [2,3,4,5]:
		var n:="LinkQA"+str(id)
		var entry:=ledger.create(n,0,1)
		if entry.is_empty() or not realm.add_player(id,n,0,1):quit(3);return
		keys[id]=entry.key
		sim.apply_profile(realm.players[id],entry.profile)
	for i in [0,1]:
		var e:=champion(sim,i)
		if e.is_empty():quit(3);return
		check(status(sim,2).stage==L.OPEN,"Initial co-op guide")
		# Solo and old clients cannot trigger link, even with real counters.
		arm_both(sim,e,[2,4])
		hit(sim,e,2)
		check(status(sim,2).stage==L.WAITING and status(sim,2).own and not status(sim,3).own,"Personal counter window")
		hit(sim,e,4)
		check(L.participants(e,sim.players).is_empty(),"Legacy counter cannot link")
		arm_both(sim,e,[2])
		hit(sim,e,2)
		check(L.participants(e,sim.players).is_empty(),"Repeat same hero cannot link")
		sim.tick+=L.WINDOW
		arm_both(sim,e,[3])
		hit(sim,e,3)
		check(L.participants(e,sim.players).is_empty(),"Expired counter cannot link")
		check(status(sim,2).stage==L.WAITING and not status(sim,2).own and status(sim,3).own,"Wait for another counter")
		# Now perform the real dodge and basic hit; final blow must also qualify.
		arm_both(sim,e,[2])
		if i==0:e.hp=1.
		hit(sim,e,2)
		if i==1:
			check(status(sim,2).stage==L.LINKED and status(sim,3).stage==L.LINKED,"Both heroes linked")
			check(status(sim,5).stage!=L.LINKED,"Witness not linked")
			sim.players[3].p=e.home+Vector3(40,0,0)
			check(L.participants(e,sim.players).size()==1,"Leaving arena removes eligibility")
			sim.enemy_damage(e,1000.,sim.players[2])
		check(not sim.foes.has(e.id),"Champion defeated")
		var want2:=3 if i==0 else 5
		check(sim.players[2].aether==want2,"Participant reward 2 "+str(sim.players[2].aether))
		check(sim.players[3].aether==3 and sim.players[4].aether==(i+1)*2 and sim.players[5].aether==0,"Pair, legacy and witness reward")
		if i==0:check(status(sim,2).stage==L.EARNED and status(sim,3).stage==L.EARNED,"Personal receipt")
		check(L.read(L.packet(sim.players[2],sim.foes,sim.players,sim.tick,false)).stage==L.CLEAR,"Travel clears receipt")
		sim.players[3].erase("champion_link_receipt")
	var reopened:=Store.new()
	check(reopened.open("user://champion-link.json"),"Cold ledger")
	for id in [2,3,4,5]:
		var profile:Dictionary=reopened.resume(keys[id]).profile
		var expected:Array={2:[5,125],3:[3,75],4:[4,100],5:[0,0]}[id]
		check(profile.aether==expected[0] and profile.advancement[0]==expected[1],"Durable correct rewards "+str([id,profile.aether,profile.advancement]))
		check(not profile.has("champion_link_receipt"),"No schema change")
	for bad in [[L.FEATURE,0,L.WAITING,13,1],[L.FEATURE,0,L.LINKED,1,1],[L.FEATURE,2,L.OPEN,0,0],[L.FEATURE,0,L.CLEAR,0,0],[L.FEATURE,0,L.EARNED,0,0],[L.FEATURE,0,L.OPEN,0,1]]:
		check(L.read(PackedInt32Array(bad)).is_empty(),"Malformed packet")
	realm.close()
	print("Champion link QA: ",errors," errors; real dodge and basic attacks, same-hero and legacy rejection, expiry, final-blow coordination, abandonment, private receipt and exact durable personal rewards.")
	quit(2 if errors else 0)
