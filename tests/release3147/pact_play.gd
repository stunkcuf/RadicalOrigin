extends SceneTree
## Actual clients perform invitations, consensual pact actions, evidence and
## guardian combat, and choose their own normal chapter reward. Server fixture
## positions characters at existing sites; it never changes combat or quest credit.
var g:Node
var t:Node
var role:String
var dir:String
const PORT=24795
const NAMES=["Support Aster","Support Briar","Support Rowan"]
func _initialize():run.call_deferred()
func fail(message:String):
	push_error(role+" "+message);quit(2)
func wait_for(check:Callable,seconds:=50)->bool:
	var deadline:=Time.get_ticks_msec()+seconds*1000
	while Time.get_ticks_msec()<deadline:
		if check.call():return true
		await create_timer(.05).timeout
	return false
func id_in(players:Dictionary,name_:String)->int:
	for id in players:
		if players[id].name==name_:return id
	return 0
func flag(name_:String):
	var f:=FileAccess.open(dir.path_join(name_),FileAccess.WRITE);f.store_string("ok");f.close()
func seen(name_:String)->bool:return FileAccess.file_exists(dir.path_join(name_))
func click(action:String)->bool:
	t.party_controls.draw(t.hud,t,false)
	for b in t.party_controls.buttons:
		if b.action!=action:continue
		var e:=InputEventMouseButton.new()
		e.button_index=MOUSE_BUTTON_LEFT;e.position=b.rect.get_center();e.pressed=true
		t.input_event(e)
		await create_timer(.35).timeout
		return true
	return false
func press(code:Key):
	t.input_event(g.qa_key(code))
	await create_timer(.25).timeout
func hero()->Dictionary:return t.frame.get("players",{}).get(t.local_id(),{})
func run():
	var args:=OS.get_cmdline_user_args()
	if not OS.get_environment("XDG_DATA_HOME").contains("story-pact-isolated") or args.size()<4:quit(3);return
	role=args[0];dir=args[1]
	if not ProjectSettings.load_resource_pack(args[2],true):fail("mount base");return
	if args[3]!="none" and not ProjectSettings.load_resource_pack(args[3],true):fail("mount overlay");return
	g=load("res://main.tscn").instantiate();root.add_child(g);t=g.trial
	Engine.max_fps=30
	var story=t.Sim.Story
	var site:Vector3=story.Land.SITES[0]
	var guide:Vector3=site+story.GUIDE
	if role=="server":
		t.start_dedicated(PORT,"127.0.0.1")
		if not t.running:fail("server not ready");return
		flag("server-ready")
		if not await wait_for(func():return t.sim.players.size()==3):fail("three real clients");return
		var ids:Array=[]
		for name_ in NAMES:ids.append(id_in(t.sim.players,name_))
		if ids.has(0):fail("identity missing");return
		var a:int=ids[0];var b:int=ids[1];var c:int=ids[2]
		for i in range(3):
			t.sim.players[ids[i]].p=guide+Vector3(i-1,0,0)
			t.sim.players[ids[i]].travel_lock=0.
		flag("guide-ready")
		if not await wait_for(func():return t.party_service.group(a)>0 and t.party_service.group(b)==t.party_service.group(a)):fail("consensual group");return
		if t.party_service.group(c)!=0:fail("outsider joined");return
		var gid:int=t.party_service.group(a)
		if not await wait_for(func():return t.story_pact_service.plans.get(gid,{}).get("status",0)==2 and seen("track-0") and seen("track-1")):fail("unanimous pact or route");return
		for id in ids:
			if t.sim.players[id].story[0]!=1083 or t.sim.players[id].aether!=0:fail("pact changed personal progress");return
		for i in range(3):
			t.sim.players[ids[i]].p=site+story.SHARDS[2]+Vector3(i-1,0,0)
			t.sim.players[ids[i]].hub_cd=0.
		flag("evidence-ready")
		if not await wait_for(func():return ids.all(func(id):return bool(t.sim.players[id].story[0]&4))):fail("individual final evidence");return
		for i in range(3):
			t.sim.players[ids[i]].p=story.home(0,3)+Vector3(i-1,0,5)
		flag("guardian-ready")
		if not await wait_for(func():return ids.all(func(id):return bool(t.sim.players[id].story[0]&64)),80):fail("individual guardian contribution");return
		print("PASS: three real independent final evidence records and guardian credits")
		for i in range(3):
			t.sim.players[ids[i]].p=guide+Vector3(i-1,0,0)
		flag("return-ready")
		if not await wait_for(func():return ids.all(func(id):return bool(t.sim.players[id].story[0]&story.CLAIM))):fail("ordinary personal chapter claim");return
		if t.sim.players[a].aether!=3 or t.sim.players[b].aether!=3 or t.sim.players[c].aether!=2:fail("wrong Aether "+str(ids.map(func(id):return t.sim.players[id].aether)));return
		if t.sim.players[a].advancement[0]!=125 or t.sim.players[b].advancement[0]!=125 or t.sim.players[c].advancement[0]!=75:fail("wrong XP "+str(ids.map(func(id):return t.sim.players[id].advancement)));return
		if not ids.all(func(id):return t.sim.players[id].supplies==[0,3,0]):fail("ordinary salvage reward");return
		if t.story_pact_service.plans[gid].status!=3:fail("not completed");return
		print("PASS: both pact members 3 Aether / 125 XP, outsider 2 Aether / 75 XP; all 3 Sunresin")
		flag("done")
		await create_timer(2.0).timeout
		t.leave();quit();return
	var i:=int(role)
	if not t.begin(false,"127.0.0.1",PORT,{"name":NAMES[i],"people":4,"style":1},false,true):fail("begin");return
	if not await wait_for(func():return t.joined and t.realm_build==3147 and not t.story_pact_view.is_empty() and hero().has("p") and seen("guide-ready") and t.frame.get("players",{}).size()==3):fail("join and capability");return
	var a:=id_in(t.frame.players,NAMES[0]);var b:=id_in(t.frame.players,NAMES[1])
	if i==0:
		if not await wait_for(func():return t.party_view.candidates.has(b) and not t.link_stalled):fail("invite candidate");return
		await press(KEY_F2)
		if not await click("invite:"+str(b)):fail("invite click");return
		if not await wait_for(func():return t.party_view.members.has(b) and t.story_pact_view.can_plan==1):fail("acceptance / plan available");return
		if not await click("pact_page") or not await click("pact_plan:%d:1"%t.party_view.gid):fail("propose");return
		if not await wait_for(func():return t.story_pact_view.status==1):fail("consent pending");return
	elif i==1:
		if not await wait_for(func():return t.party_view.mode==1 and t.party_view.other==a):fail("incoming invitation");return
		await press(KEY_F2)
		if not await click("accept:"+str(t.party_view.token)):fail("accept clicked");return
		if not await wait_for(func():return t.story_pact_view.status==1):fail("consent pending");return
		if not await click("pact_page"):fail("pact page");return
	if i<2:
		if not await click("pact_ready:%d:%d"%[t.story_pact_view.gid,t.story_pact_view.token]):fail("confirm clicked");return
		if not await wait_for(func():return t.story_pact_view.status==2):fail("unanimous");return
		if not await click("pact_track") or t.route_mode!="story" or t.story_chapter!=0:fail("actual story route");return
		flag("track-"+role)
	else:
		if not await wait_for(func():return seen("track-0") and seen("track-1")):fail("other pact");return
		if t.story_pact_view.gid!=0 or not t.story_pact_view.members.is_empty():fail("outsider leak");return
	if not await wait_for(func():return seen("evidence-ready") and hero().p.distance_to(site+story.SHARDS[2])<2.):fail("evidence fixture");return
	await press(KEY_E)
	if not await wait_for(func():return t.frame.story[0]&4):fail("own E evidence");return
	if t.journal_open:await press(KEY_ESCAPE)
	if not await wait_for(func():return seen("guardian-ready") and hero().p.distance_to(story.home(0,3))<8.):fail("guardian fixture");return
	# Normal Tab targeting and skill inputs. Aim via existing target selector.
	for k in range(150):
		if t.frame.story[0]&64:break
		if hero().hp<=0:fail("downed");return
		var e:Dictionary=t.selected_target()
		if e.is_empty() or e.get("chapter",-1)!=0:t.input_event(g.qa_key(KEY_TAB))
		t.input_event(g.qa_key(KEY_1))
		if k>=3:t.input_event(g.qa_key(KEY_2))
		if hero().hp<70:t.input_event(g.qa_key(KEY_3))
		await create_timer(.25).timeout
	if not t.frame.story[0]&64:fail("guardian credit");return
	if not await wait_for(func():return seen("return-ready") and hero().p.distance_to(guide)<2.):fail("return guide");return
	if t.regional_reward_site()!=0:fail("reward site");return
	await press(KEY_E)
	if not t.journal_open or not t.story_page:fail("normal story reward panel");return
	await press(KEY_2);await press(KEY_ENTER)
	if not await wait_for(func():return t.frame.story[0]&story.CLAIM and hero().aether==(3 if i<2 else 2) and t.advancement[0]==(125 if i<2 else 75) and t.supplies==[0,3,0]):fail("claim credit at client "+str(hero().get("aether"))+" "+str(t.advancement));return
	await press(KEY_ESCAPE)
	if not await wait_for(func():return seen("done")):fail("all claims");return
	if i<2 and not await wait_for(func():return t.story_pact_view.status==3 and t.story_pact_view.members[t.local_id()]&24==24):fail("paid status");return
	print("PASS: ",NAMES[i]," actual chapter claim / personal reward")
	await press(KEY_ESCAPE)
	if not await wait_for(func():return not t.running):fail("normal exit");return
	g.queue_free();await process_frame;quit()
