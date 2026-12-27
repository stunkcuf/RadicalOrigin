extends SceneTree
## Two actual fresh heroes, no fixture positions during the commission.
const Journey=preload("res://realm_journey.gd")
const World=preload("res://realm_world.gd")
const Store=preload("res://realm_store.gd")
const Runtime=preload("res://trial_runtime.gd")
const Log=preload("res://adventure_log.gd")
const S=World.Sim
const Way=Journey.Wayfinder
const PATH="user://first-commission.json"
var world:=World.new()
var store:=Store.new()
var keys:Dictionary={}
var checks:=0
var faults:=0
var seq:Dictionary={1:0,2:0}
var action_seq:Dictionary={1:0,2:0}
func _initialize():run.call_deferred()
func check(ok:bool,label_:String)->bool:
	checks+=1
	if not ok:faults+=1;push_error(label_)
	return ok
func p(id:int)->Dictionary:return world.players[id]
func frame(id:int)->Dictionary:
	var data:=world.snapshot_for(id)
	data.story=p(id).story.duplicate()
	data.regional_quests=true
	return data
func tx(id:int,op:String)->Dictionary:return store.transact(keys[id],op) if keys.has(id) else {}
func move(id:int,delta:Vector2):
	seq[id]+=1
	if not world.movement(id,seq[id],delta):check(false,"authoritative movement rejected")
func act(id:int,code:=5):
	action_seq[id]+=1
	check(world.action(id,action_seq[id],code),"queued E")
	check(not world.action(id,action_seq[id],code),"replay rejected")
func guide(id:int)->Dictionary:return Way.collision_guide(Journey.first_route(frame(id),p(id),Journey.SCENIC_OPENING_BUILD),frame(id),p(id))
func walk_stage(id:int,until:Callable)->bool:
	for tick in range(2000):
		if until.call():move(id,Vector2.ZERO);world.step();return true
		var g:=guide(id)
		if not g.has("onboard") or not g.get("apprentice",false):return false
		var target:Variant=g.get("p")
		if not target is Vector3:move(id,Vector2.ZERO);world.step();continue
		var d:Vector3=target-p(id).p
		if d.length()>(.9 if g.get("detour",false) else 2.1):move(id,Vector2(d.x,d.z).normalized())
		else:
			move(id,Vector2.ZERO)
			if not g.get("detour",false) and p(id).hub_cd<=0.:act(id)
		world.step()
	return false
func run():
	if not "--isolated-local-qa" in OS.get_cmdline_user_args() or not OS.get_environment("XDG_DATA_HOME").contains("firstcommission-qa-"):quit(3);return
	check(Store.atomic_json(PATH,{"version":17,"profiles":{}}) and store.open(PATH),"isolated v17 ledger")
	world.realm_transact=tx
	for i in [1,2]:
		var style:int=3 if i==1 else 0
		var entry:=store.create("Apprentice "+str(i),0,style,str(i).repeat(64))
		keys[i]=entry.hash
		check(world.add_player(i,"Apprentice "+str(i),0,style),"fresh join")
		check(world.personal[i].open("user://apprentice-survey-"+str(i)+".json"),"isolated survey")
		world.apply_profile(p(i),entry.profile);p(i).regional_quests=true
	world.step()
	var base:=store.profiles.duplicate(true)
	for id in [1,2]:
		var goal:=Journey.first_goal(frame(id),p(id),3190)
		check(goal.apprentice and goal.p==S.STEWARD and goal.onboard.task.contains("Ilyra"),"named first contact")
		check(goal.onboard.why.contains("Seal") and goal.onboard.controls.contains("E"),"purpose and interaction")
		check(not Journey.first_goal(frame(id),p(id),3189).get("apprentice",false),"legacy guide unaffected")
		check(Journey.cards(frame(id),p(id),p(id).supplies,p(id).advancement,3190)[0].title.contains("First commission"),"journal recommendation")
		check(Journey.beacon_prompt(frame(id),p(id),3190,"incidental").contains("E to accept"),"prompts agree")
		var f:=frame(id);var copy:=p(id).duplicate(true)
		f.story[0]=S.Story.TALK
		check(not Journey.apprentice_first(f,copy,3190),"already pursuing story bypass")
		f=frame(id);copy.commissions=1
		check(not Journey.apprentice_first(f,copy,3190),"previous commission bypass")
		copy=p(id).duplicate(true);copy.p=Vector3(500,0,500)
		check(not Journey.apprentice_local(f,copy,3190),"no remote precision reveal")
		copy=p(id).duplicate(true);copy.hp=0
		check(not Journey.apprentice_local(f,copy,3190),"downed disables guided interaction")
		copy=p(id).duplicate(true);f.hub_fault=true
		check(not Journey.apprentice_local(f,copy,3190),"fault disables guided interaction")
		check(Journey.apprentice_receipt(p(id),p(id)).is_empty(),"no cold/replayed receipt")
	check(store.profiles==base,"guidance never writes")
	var holder:=Node3D.new();var runtime:=Runtime.new(holder)
	runtime.realm_build=3190;runtime.frame=frame(1);runtime.frame.players={0:p(1)}
	check(runtime.current_route()==Journey.FIRST_MODE and runtime.raw_route().apprentice,"actual runtime default prologue")
	runtime.route_mode="story";check(runtime.current_route()=="story" and not runtime.raw_route().get("apprentice",false),"explicit story overrides")
	runtime.route_mode="free";check(runtime.current_route()=="free","explicit free exploration")
	runtime.route_mode="commission";check(runtime.raw_route().apprentice,"explicit journal commission gets same guide")
	runtime.free();holder.free()
	# Cannot harvest or deliver prior to accepting; route isn't a grant.
	check(store.transact(keys[1],"harvest").is_empty() and store.transact(keys[1],"deliver").is_empty(),"wrong order denied")
	for id in [1,2]:
		check(walk_stage(id,func():return p(id).commission_active),"physically walk to Ilyra and accept")
		check(p(id).ore==0 and p(id).seal==0,"personal acceptance")
		check(Journey.apprentice_receipt(base[keys[id]],p(id)).contains("accepted"),"accept receipt")
	# Test flow after fresh acceptance with all combinations of personal node timers;
	# no marker on a cooling vein, and no globally undiscovered target.
	for mask in range(16):
		var f:=frame(1)
		f.node_cd=[0.,0.,0.,0.]
		for i in range(4):
			if mask&(1<<i):f.node_cd[i]=4.
		var g:=Journey.apprentice_goal(f,p(1))
		if mask==15:check(g.p==null and g.onboard.task.contains("Wait"),"all cooling finite recovery")
		else:check(g.p in S.LUMEN_NODES and f.node_cd[S.LUMEN_NODES.find(g.p)]==0.,"only available personal deposit")
	# Each friend earns the exact same independent progress; no shared quest grant.
	for ore in range(1,4):
		check(walk_stage(1,func():return p(1).ore==ore),"hero one gathers ore "+str(ore))
		check(p(2).ore==ore-1,"other hero never receives passive credit")
		check(walk_stage(2,func():return p(2).ore==ore),"hero two gathers ore "+str(ore))
		var cold:=Store.new()
		check(cold.open(PATH) and cold.profiles==store.profiles,"cold durable harvest "+str(ore))
	for id in [1,2]:
		check(Journey.apprentice_goal(frame(id),p(id)).p==S.WORKSHOP,"Renn forge destination")
		check(walk_stage(id,func():return p(id).seal==1),"physical forge")
		check(p(id).ore==0 and p(id).advancement[0]==15,"exact crafting proof and XP")
		check(Journey.apprentice_goal(frame(id),p(id)).p==S.STEWARD,"return to Ilyra")
	# One full delivery, other hero remains at forged stage.
	check(walk_stage(1,func():return p(1).commissions==1),"physically deliver first seal")
	check(p(1).aether==1 and p(1).supplies==[0,0,1] and p(1).advancement[0]==65 and S.ward_bonus(p(1).commissions)==6,"exact first reward + field tonic")
	check(p(2).commissions==0 and p(2).seal==1 and p(2).supplies==[0,0,0],"no borrowed completion or tonic")
	check(not Journey.first_goal(frame(1),p(1),3190).get("apprentice",false),"automatic Tidewatch transition")
	var done:Dictionary=store.profiles[keys[1]].duplicate(true)
	check(store.transact(keys[1],"deliver").is_empty() and store.profiles[keys[1]]==done,"duplicate delivery cannot mint tonic")
	# Failed durable write leaves the independent pending seal/reward intact.
	var saved:=store.profiles.duplicate(true)
	var bytes:=FileAccess.get_file_as_bytes(PATH)
	store.path="user://nonexistent-commission-dir/ledger.json"
	check(store.transact(keys[2],"deliver").is_empty() and store.last_write_failed,"write failure")
	check(store.profiles==saved and FileAccess.get_file_as_bytes(PATH)==bytes,"failed delivery entirely unchanged")
	store.path=PATH
	check(walk_stage(2,func():return p(2).commissions==1),"retry via physical delivery")
	check(p(2).supplies==[0,0,1] and p(2).advancement[0]==65,"retry issues reward once")
	var cold:=Store.new();check(cold.open(PATH) and cold.profiles==store.profiles,"cold exact two hero v17 ledger")
	# A real new hero travels to the first regional quest after delivery using the
	# normal collision/trail guide, not a teleported fixture.
	var reached:=false
	for t in range(11000):
		if p(1).story[0]&S.Story.TALK:reached=true;break
		var g:=guide(1)
		if not g.get("p") is Vector3 or p(1).hp<=0:break
		var d:Vector3=g.p-p(1).p
		if d.length()>(1.0 if g.get("detour",false) else 2.0):move(1,Vector2(d.x,d.z).normalized())
		else:
			move(1,Vector2.ZERO)
			if not g.get("trail",false) and p(1).hub_cd<=0.:act(1)
		world.step()
	check(reached,"physical march to Lost Wayfarer and start Broken Beacon")
	# Continue the same character's real story, fighting and claiming the
	# first memory, then equip a first relic from earned Aether.
	var used_tonic:=false
	for t in range(11000):
		if Journey.first_stage(frame(1),p(1),3190)!=0 or p(1).hp<=0:break
		var g:=guide(1)
		var at:Variant=g.get("p")
		if not at is Vector3:break
		if p(1).hp<p(1).max_hp-5. and p(1).supplies[2]>0 and p(1).heal<=0.:
			act(1,S.Supplies.DRINK);world.step()
			used_tonic=p(1).supplies[2]==0
		elif p(1).hp<65 and p(1).heal<=0.:act(1,3)
		if g.get("hostile",false):
			var foe:Dictionary={}
			for e in world.zones[0].foes.values():
				if e.get("chapter",-1)==0 and e.home==at:foe=e;break
			var enemy:Vector3=foe.get("p",at)
			var d:Vector3=enemy-p(1).p
			if d.length()>4.5:move(1,Vector2(d.x,d.z).normalized())
			else:move(1,Vector2.ZERO)
			if p(1).power<=0.:act(1,2)
			if p(1).basic<=0.:act(1,1)
		else:
			var d:Vector3=at-p(1).p
			if d.length()>(1.0 if g.get("detour",false) else 2.0):move(1,Vector2(d.x,d.z).normalized())
			else:
				move(1,Vector2.ZERO)
				if not g.get("trail",false) and p(1).hub_cd<=0.:
					act(1,12 if S.Story.ready(int(p(1).story[0]),0) else 5)
		world.step()
	check(Journey.first_stage(frame(1),p(1),3190)==1,"first regional story completed via movement, combat and choice")
	check(used_tonic and p(1).supplies[2]==0,"first earned tonic consumed after actual combat damage")
	check(p(1).aether==3 and p(1).supplies[1]==3,"earned commission + claimed memory")
	for t in range(4500):
		if Journey.first_stage(frame(1),p(1),3190)!=1 or p(1).hp<=0:break
		var g:=guide(1)
		var at:Variant=g.get("p")
		if not at is Vector3:break
		var d:Vector3=at-p(1).p
		if d.length()>(1.0 if g.get("detour",false) else 2.0):move(1,Vector2(d.x,d.z).normalized())
		else:
			move(1,Vector2.ZERO)
			if not g.get("trail",false) and p(1).hub_cd<=0. and world.zones[0].can_change_relic(p(1),1):act(1,S.Gear.action_code(1))
		if p(1).hp<65 and p(1).heal<=0.:act(1,3)
		world.step()
	check(Journey.first_stage(frame(1),p(1),3190)==2 and p(1).relic==1 and p(1).aether==1,"first equipment bought, onward journey active")
	# Repeat commission no starter bonus; full first pouch doesn't consume seal
	# without the other ordinary rewards and cannot exceed capacity.
	var entry:=store.create("Full pouch",1,1,"3".repeat(64))
	var copied:=store.profiles.duplicate(true);copied[entry.hash].supplies[2]=S.Supplies.LIMITS[2]
	check(store.persist(copied),"full capacity fixture")
	for key in [keys[2],entry.hash]:
		for op in ["accept","harvest","harvest","harvest","craft","deliver"]:
			check(not store.transact(key,op).is_empty(),"repeat/capacity ledger "+op)
	check(store.profiles[keys[2]].commissions==2 and store.profiles[keys[2]].supplies[2]==1,"repeat no extra field tonic")
	check(store.profiles[entry.hash].commissions==1 and store.profiles[entry.hash].supplies[2]==S.Supplies.LIMITS[2] and store.profiles[entry.hash].aether==1,"full pouch keeps capacity and other reward")
	print("First Commission QA ",checks-faults,"/",checks," passed; first memory started ",reached," fixture ",ProjectSettings.globalize_path(PATH))
	world.close();quit(0 if faults==0 else 2)
