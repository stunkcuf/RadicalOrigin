extends SceneTree
const W=preload("res://realm_world.gd")
const P=preload("res://realm_story_pact.gd")
const DB=preload("res://realm_store.gd")
const S=P.Story
var errors:=0
var checks:=0
var now:=10000
var world:=W.new()
var party:=W.Sim.Party.new()
var pact:=P.new()
var db:=DB.new()
var keys:Dictionary={}
func _initialize():run.call_deferred()
func check(ok:bool,label:String):
	checks+=1
	if not ok:errors+=1;push_error(label)
func place(id:int,pos:Vector3):world.players[id].p=pos;world.players[id].travel_lock=0.
func send(id:int,op:String)->bool:
	now+=300
	return pact.command(world,party,id,op,now)
func roster(members:Array):
	party.groups={4:{"leader":members[0],"members":members}}
	party.member_of.clear()
	for id in members:party.member_of[id]=4
func start(members:Array)->bool:
	roster(members)
	pact.reset()
	if not send(members[0],"plan:4:1"):return false
	var token:int=pact.plans[4].token
	for id in members:
		if not send(id,"ready:4:"+str(token)):return false
	return pact.plans[4].status==P.ACTIVE
func frame(id:int)->Dictionary:return P.read(pact.packet(world,party,id,now),id,true)
func prepare_book(id:int,claim:bool):
	var key:String=keys[id]
	# Actual validated existing ledger operations, not invented proof.
	for bit in range(3+S.Lore.REGIONS[0].count):
		if not claim and bit==6:continue
		check(not db.transact(key,"story_0_"+str(1<<bit)).is_empty(),"personal prerequisite")
	check(not db.transact(key,"story_0_"+str(S.TALK)).is_empty(),"guide")
	if claim:check(not db.transact(key,"story_choice_0_1").is_empty(),"mentor historic chapter")
	world.apply_profile(world.players[id],db.profiles[key])
func run():
	if not "--isolated-local-qa" in OS.get_cmdline_user_args() or not OS.get_environment("XDG_DATA_HOME").contains("mentor-qa-"):quit(3);return
	check(db.open("user://mentor.json"),"isolated ledger")
	var site:Vector3=S.Land.SITES[0];var guide:Vector3=site+S.GUIDE
	for id in range(2,7):
		var record:=db.create("Hero "+str(id),4,1);keys[id]=record.hash
		check(world.add_player(id,"Hero "+str(id),4,1),"actual hero")
		prepare_book(id,id in [2,3,6])
		world.players[id].story_pact_view=true;world.players[id].story_mentor_view=true
		place(id,guide)
	roster([2,3,6])
	check(pact.available(world,party,2)==-1,"all veterans cannot farm")
	roster([2,4,5]);world.players[4].story_mentor_view=false
	check(pact.available(world,party,2)==-1,"old mixed clients cannot receive extended roles")
	world.players[4].story_mentor_view=true
	check(pact.available(world,party,2)==0,"mixed modern roles")
	check(send(2,"plan:4:1"),"proposal")
	check(not send(6,"ready:4:1"),"outsider cannot confirm")
	check(send(2,"ready:4:1") and send(4,"ready:4:1"),"two confirmations")
	check(frame(2).status==P.CHECK,"all must confirm")
	place(5,guide+Vector3(15,0,0));pact.step(world,party,now)
	check(frame(2).status==P.FAILED,"departed confirmation fails")
	place(5,guide)
	check(start([2,3,4,5]),"four member two mentors two learners")
	check(frame(2).members[2]&P.MENTOR!=0,"mentor status authorized")
	check(P.read(pact.packet(world,party,2,now),2).is_empty(),"legacy decoder rejects extended roles")
	check(frame(6).gid==0,"private pact state")
	var home:=S.home(0,3)
	var e={"chapter":0,"site":3,"home":home,"contributors":{2:true,3:true}}
	for id in range(2,7):place(id,home)
	pact.guardian(world,party,e,18.,now)
	check(not frame(2).members[2]&P.ASSISTED,"mentor-only guardian cannot grant assist")
	e.contributors={2:true,4:true,6:true}
	e.chapter=1;pact.guardian(world,party,e,18.,now);e.chapter=0
	check(not frame(2).members[2]&P.ASSISTED,"wrong region")
	world.players[2].hp=0.;pact.guardian(world,party,e,18.,now)
	check(not frame(2).members[2]&P.ASSISTED,"downed mentor")
	world.players[2].hp=world.players[2].max_hp
	place(2,home+Vector3(50,0,0));pact.guardian(world,party,e,18.,now)
	check(not frame(2).members[2]&P.ASSISTED,"remote mentor")
	place(2,home)
	e.contributors={2:true,4:true,5:true,6:true}
	pact.guardian(world,party,e,18.,now)
	check(frame(2).members[2]&P.ASSISTED!=0 and not frame(2).members[3]&P.ASSISTED,"only participating veteran")
	check(frame(6).gid==0,"outsider doesn't receive assist")
	# Actual durable guardian credit through existing store operations.
	for id in [4,5]:
		check(not db.transact(keys[id],"story_0_64").is_empty(),"personal victory")
		world.apply_profile(world.players[id],db.profiles[keys[id]])
	for id in range(2,7):place(id,guide)
	check(pact.eligible(world,party,4,0,now),"learner normal bonus")
	check(not pact.eligible(world,party,2,0,now),"mentor cannot claim own chapter again")
	check(pact.mentor_awards(world,party,4,0,now).is_empty(),"no payout until final learner")
	check(not db.transact(keys[4],"story_choice_0_1",true).is_empty(),"first learner claim")
	pact.claimed(world,party,4,0,true,now)
	world.apply_profile(world.players[4],db.profiles[keys[4]])
	check(frame(2).status==P.ACTIVE and db.profiles[keys[2]].aether==2,"no early payout")
	place(2,guide+Vector3(6,0,0))
	check(pact.mentor_awards(world,party,5,0,now).is_empty(),"mentor away no award")
	place(2,guide)
	check(pact.mentor_awards(world,party,5,0,now)==[2],"final learner anchor")
	var op:="story_choice_0_1"
	var before:=db.profiles.duplicate(true)
	for bad in [[keys[5]],[keys[4],keys[4]],[keys[6],"missing"],[keys[4],keys[5]],[keys[2],keys[2]]]:
		check(db.transact(keys[5],op,true,bad).is_empty() and db.profiles==before,"invalid reward list atomic reject")
	check(db.transact(keys[5],op,false,[keys[2]]).is_empty() and db.profiles==before,"cannot give mentor without pact bonus")
	# Force a local persistence failure, verify no in-memory rewards or claim.
	var old_path:=db.path;db.path="user://unavailable-dir/mentor.json"
	check(db.transact(keys[5],op,true,[keys[2]]).is_empty() and db.last_write_failed and db.profiles==before,"failed write does not mutate ledger")
	db.path=old_path
	var paid:Array=pact.mentor_awards(world,party,5,0,now)
	check(not db.transact(keys[5],op,true,[keys[2]]).is_empty(),"atomic final claim and mentor reward")
	pact.claimed(world,party,5,0,true,now,paid)
	world.apply_profile(world.players[5],db.profiles[keys[5]])
	var final:=db.profiles.duplicate(true)
	check(frame(2).status==P.COMPLETE and frame(2).members[2]&24==24 and frame(2).members[3]&24==8,"correct paid / nonpaid mentor status")
	check(final[keys[2]].aether==3 and final[keys[2]].advancement[0]==150 and final[keys[2]].supplies==[0,3,0],"mentor +1 Aether / 75 XP, no story/salvage duplicate")
	check(final[keys[3]].aether==2 and final[keys[3]].advancement[0]==75 and final[keys[6]].aether==2,"idle mentor and outsider earn nothing")
	check(final[keys[4]].aether==3 and final[keys[5]].aether==3 and final[keys[5]].advancement[0]==125,"both normal learner bonuses")
	check(db.transact(keys[5],op,true,[keys[2]]).is_empty() and db.profiles==final,"durable replay rejection")
	var cold:=DB.new();check(cold.open(old_path) and cold.profiles==final,"cold v17 ledger exact")
	check(pact.available(world,party,2)==-1,"all complete cannot re-propose")
	roster([4,5]);pact.reset()
	for id in [4,5]:world.players[id].story[0]=S.TALK
	world.players[4].story_mentor_view=false;world.players[5].story_mentor_view=false
	check(start([4,5]),"legacy learner-only pact compatible")
	check(not P.read(pact.packet(world,party,4,now),4).is_empty(),"legacy packet still valid")
	world.close()
	print("Story mentor checks: ",checks," failures: ",errors)
	quit(0 if errors==0 else 2)
