extends SceneTree
const W=preload("res://realm_world.gd")
const Pact=preload("res://realm_story_pact.gd")
const Store=preload("res://realm_store.gd")
const Story=Pact.Story
var world:=W.new()
var party:=Pact.Party.new()
var pact:=Pact.new()
var now:=10000
var checks:=0
var errors:=0
func _initialize():run.call_deferred()
func check(ok:bool,msg:String):
	checks+=1
	if not ok:errors+=1;push_error(msg)
func command(id:int,msg:String)->bool:
	now+=220
	return pact.command(world,party,id,msg,now)
func v(id:int)->Dictionary:return Pact.read(pact.packet(world,party,id,now),id)
func place(id:int,r:int):
	world.players[id].p=Story.Land.SITES[r]+Story.GUIDE
	world.players[id].travel_lock=0.
func setup(region:int,members:int):
	pact.reset();party.reset()
	party.groups[1]={"leader":2,"members":[]}
	for i in range(2,6):
		var p:Dictionary=world.players[i]
		p.story=Story.EMPTY.duplicate()
		p.story_pact_view=true;p.aether=0;p.hp=p.max_hp;place(i,region)
		if i<2+members:
			party.groups[1].members.append(i);party.member_of[i]=1
func activate(region:int,members:int)->int:
	check(command(2,"plan:1:"+str(region+1)),"leader proposes")
	var token:int=v(2).token
	for id in range(2,2+members):check(command(id,"ready:1:"+str(token)),"explicit confirmation")
	check(v(2).status==Pact.ACTIVE,"active only unanimous")
	return token
func complete(id:int,region:int):
	world.players[id].story[region]=Story.complete(region)|Story.TALK
func run():
	if not OS.get_environment("XDG_DATA_HOME").contains("story-pact-isolated"):quit(3);return
	for id in range(2,6):
		check(world.add_player(id,"Traveler "+str(id),0,id%4),"admit")
		world.players[id].party_view=true
	for r in range(6):
		for count in range(2,5):
			setup(r,count)
			check(v(2).can_plan==r+1 and v(3).can_plan==0,"only leader plans")
			check(not command(3,"plan:1:"+str(r+1)),"nonleader denied")
			check(not command(2,"plan:1:7"),"core denied")
			var token:=activate(r,count)
			check(not pact.eligible(world,party,2,r,now),"no shared credit")
			for id in range(2,2+count):complete(id,r)
			# Temporary departure/downed member blocks a claim, but may return.
			world.players[3].hp=0
			check(not pact.eligible(world,party,2,r,now),"downed ally")
			world.players[3].hp=world.players[3].max_hp
			world.players[3].p+=Vector3(10,0,0)
			check(not pact.eligible(world,party,2,r,now),"far ally")
			place(3,r)
			check(not pact.eligible(world,party,2,(r+1)%6,now),"wrong chapter")
			if count<4:check(v(5).gid==0 and not command(5,"ready:1:"+str(token)) and not pact.eligible(world,party,5,r,now),"outsider isolated")
			for id in range(2,2+count):
				check(pact.eligible(world,party,id,r,now),"personal eligibility")
				pact.claimed(world,party,id,r,true,now)
				world.players[id].story[r]|=Story.CLAIM
				check(not pact.eligible(world,party,id,r,now),"no duplicate")
			check(v(2).status==Pact.COMPLETE,"all personally claimed")
			for id in range(2,2+count):check(v(2).members[id]&24==24,"paid status")
			check(not command(2,"plan:1:"+str(r+1)),"no completed chapter farm")
	setup(0,2)
	world.players[3].story_pact_view=false
	check(v(2).can_plan==0 and not command(2,"plan:1:1"),"legacy member cannot be enrolled")
	setup(0,2)
	check(command(2,"plan:1:1"),"cancel setup")
	check(command(3,"cancel:1:"+str(v(2).token)) and v(2).status==Pact.FAILED,"any member can end consent")
	setup(0,2)
	var token:=activate(0,2)
	complete(2,0)
	pact.claimed(world,party,2,0,false,now)
	check(v(2).status==Pact.FAILED,"early ordinary claim ends pact")
	setup(0,2)
	check(command(2,"plan:1:1"),"consent plan")
	token=v(2).token
	check(not command(3,"ready:1:"+str(token+1)),"stale token")
	check(command(2,"ready:1:"+str(token)) and v(2).status==Pact.CHECK,"no automatic consent")
	check(command(2,"ready:1:"+str(token)) and not v(2).members[2]&1,"revoke consent")
	now+=Pact.WAIT_MS;pact.step(world,party,now)
	check(v(2).status==Pact.FAILED,"consent timeout")
	setup(0,2)
	activate(0,2)
	party.groups[1].members.append(4);party.member_of[4]=1
	pact.step(world,party,now)
	check(v(2).status==Pact.IDLE,"roster change invalidates")
	setup(0,2)
	activate(0,2)
	for id in [2,3]:complete(id,0)
	world.players[2].aether=999998
	check(not pact.eligible(world,party,2,0,now),"bonus capacity")
	pact.claimed(world,party,2,0,false,now)
	world.players[2].story[0]|=Story.CLAIM
	check(pact.eligible(world,party,3,0,now),"other personal bonus remains")
	world.hub_fault=true
	check(not pact.eligible(world,party,3,0,now),"storage fault")
	world.hub_fault=false
	setup(0,2);activate(0,2)
	now+=Pact.RUN_MS;pact.step(world,party,now)
	check(v(2).status==Pact.FAILED,"adventure timeout")
	var raw:=pact.packet(world,party,2,now)
	for i in range(raw.size()):check(Pact.read(raw.slice(0,i),2).is_empty(),"truncation")
	var bad:=raw.duplicate();bad[8]=3
	check(Pact.read(bad,2).is_empty(),"duplicate participant")
	bad=raw.duplicate();bad[9]=16
	check(Pact.read(bad,2).is_empty(),"impossible paid")
	# Exact v17-compatible durable store: bonus in same validated transaction.
	var store:=Store.new()
	var file:="user://story-pact-ledger.json"
	if FileAccess.file_exists(file):DirAccess.remove_absolute(file)
	check(store.open(file),"isolated store")
	var identity:=store.create("Pact tester",4,2)
	var hash_:String=identity.hash
	check(store.transact(hash_,"gather_dawnleaf",true).is_empty(),"no arbitrary bonus operation")
	for r in range(6):
		for bit in range(10):
			if Story.complete(r)&(1<<bit):check(not store.transact(hash_,"story_%d_%d"%[r,1<<bit]).is_empty(),"individual evidence")
		check(not store.transact(hash_,"story_%d_%d"%[r,Story.TALK]).is_empty(),"guide")
		var before:Dictionary=store.profiles[hash_].duplicate(true)
		var op:="story_choice_%d_2"%r
		var after:Dictionary=store.transact(hash_,op,true)
		check(not after.is_empty() and after.aether==before.aether+3 and after.advancement[0]==before.advancement[0]+200 and after.story[r]&Story.CLAIM,"one atomic personal claim + bonus")
		check(store.transact(hash_,op,true).is_empty(),"no repeated claim")
	var fail_identity:=store.create("Pact write fault",1,0)
	var fault_hash:String=fail_identity.hash
	for bit in range(10):
		if Story.complete(0)&(1<<bit):check(not store.transact(fault_hash,"story_0_%d"%(1<<bit)).is_empty(),"fault setup")
	check(not store.transact(fault_hash,"story_0_%d"%Story.TALK).is_empty(),"fault guide")
	var safe_path:String=store.path
	var prior:Dictionary=store.profiles[fault_hash].duplicate(true)
	store.path="user://missing-parent-for-pact/ledger.json"
	check(store.transact(fault_hash,"story_choice_0_1",true).is_empty() and store.last_write_failed and store.profiles[fault_hash]==prior,"atomic failure retains entire prior profile")
	store.path=safe_path
	var restored:=Store.new()
	check(restored.open(file) and restored.resume(identity.key).profile==store.profiles[hash_],"cold durable identical")
	print("Regional Story Pact checks: ",checks," failures: ",errors)
	quit(0 if errors==0 else 2)
