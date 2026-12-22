extends SceneTree
## Actual clients perform invitations, consensual pact actions, evidence and
## guardian combat, and choose their own normal chapter reward. Server fixture
## positions characters at existing sites; it never changes combat or quest credit.
var g:Node
var t:Node
var role:String
var dir:String
const PORT=24800
const NAMES=["Mentor Aster","Learner Briar","Learner Rowan"]
func _initialize():run.call_deferred()
func fail(message:String):
	push_error(role+" "+message);quit(2)
func wait_for(check:Callable,seconds:=90)->bool:
	var deadline:=Time.get_ticks_msec()+seconds*1000
	var diagnostic:=Time.get_ticks_msec()+5000
	while Time.get_ticks_msec()<deadline:
		if check.call():return true
		if Time.get_ticks_msec()>diagnostic:
			diagnostic+=5000
			if role=="server":print("server peers=",t.multiplayer.get_peers()," views=",t.sim.players.values().map(func(p):return [p.name,p.get("party_view",false),p.get("story_pact_view",false),p.get("story_mentor_view",false),p.p,p.hp,p.travel_lock,t.sim.zone_of(id_in(t.sim.players,p.name))]))
			else:print("client ",role," active=",t.running," joined=",t.joined," build=",t.realm_build," status=",t.peer.get_connection_status() if t.peer!=null else -1," view=",t.party_view.get("mode",-1)," frame=",t.frame.get("players",{}).size()," party=",t.party_view," pact=",t.story_pact_view," p=",hero().get("p")," blocked=",t.link_stalled," opened=",t.party_open)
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
	if not OS.get_environment("XDG_DATA_HOME").contains("mentor-play-isolated") or args.size()!=4:quit(3);return
	role=args[0];dir=args[1]
	if not ProjectSettings.load_resource_pack(args[2],true) or (args[3]!="none" and not ProjectSettings.load_resource_pack(args[3],true)):fail("mount exact pack");return
	g=load("res://main.tscn").instantiate();root.add_child(g);t=g.trial
	Engine.max_fps=30
	var pact=t.StoryPact
	var story=t.Sim.Story
	var site:Vector3=story.Land.SITES[0]
	var guide:Vector3=site+story.GUIDE
	if role=="server":
		t.start_dedicated(PORT,"127.0.0.1")
		if not t.running:fail("server not ready");return
		flag("server-ready")
		if not await wait_for(func():return t.sim.players.size()==3 and t.sim.players.values().all(func(p):return p.get("story_mentor_view",false) and p.get("party_view",false))):fail("three real clients");return
		var ids:Array=[]
		for name_ in NAMES:ids.append(id_in(t.sim.players,name_))
		if ids.has(0):fail("identity");return
		var a:int=ids[0];var b:int=ids[1];var c:int=ids[2]
		for i in range(3):
			t.sim.players[ids[i]].p=guide+Vector3(i-1,0,0)
			t.sim.players[ids[i]].travel_lock=0.
		print("Guide ready with all negotiated capabilities")
		flag("guide-ready")
		if not await wait_for(func():return t.party_service.group(a)>0 and t.party_service.group(b)==t.party_service.group(a) and t.party_service.group(c)==t.party_service.group(a)):fail("three consenting party members");return
		var gid:int=t.party_service.group(a)
		if not await wait_for(func():return t.story_pact_service.plans.get(gid,{}).get("status",0)==2 and seen("track-0") and seen("track-1") and seen("track-2")):fail("unanimous pact and tracks");return
		if t.story_pact_service.plans[gid].mentors!=[a] or t.sim.players[a].story[0]!=3199 or t.sim.players[b].story[0]!=1083:fail("mentor / learner roles");return
		for i in range(3):
			t.sim.players[ids[i]].p=site+story.SHARDS[2]+Vector3(i-1,0,0)
			t.sim.players[ids[i]].hub_cd=0.
		flag("evidence-ready")
		if not await wait_for(func():return bool(t.sim.players[b].story[0]&4) and bool(t.sim.players[c].story[0]&4)):fail("individual learner evidence");return
		for i in range(3):
			t.sim.players[ids[i]].p=story.home(0,3)+Vector3(i-1,0,5)
		flag("guardian-ready")
		if not await wait_for(func():return t.sim.zones[0].foes.values().any(func(e):return e.get("chapter",-1)==0 and e.get("site",-1)==3 and ids.all(func(id):return e.contributors.has(id))),45):fail("each real combat contribution");return
		flag("fight-ready")
		if not await wait_for(func():return bool(t.sim.players[b].story[0]&64) and bool(t.sim.players[c].story[0]&64) and t.story_pact_service.plans[gid].assists.has(a),80):fail("learner victory and mentor credited");return
		if t.sim.players[a].aether!=2 or t.sim.players[a].advancement[0]!=75:fail("no early mentor reward");return
		print("PASS: all three contributed to a real guardian, two personal learner credits, veteran assist, no early reward")
		for i in range(3):
			t.sim.players[ids[i]].p=guide+Vector3(i-1,0,0)
		flag("return-ready")
		if not await wait_for(func():return bool(t.sim.players[b].story[0]&story.CLAIM)):fail("first personal claim");return
		if t.sim.players[a].aether!=2 or t.sim.players[a].advancement[0]!=75:fail("mentor not yet paid");return
		flag("first-claim")
		if not await wait_for(func():return bool(t.sim.players[c].story[0]&story.CLAIM)):fail("final personal claim");return
		if not ids.all(func(id):return t.sim.players[id].aether==3 and t.sim.players[id].supplies==[0,3,0]):fail("personal Aether and no duplicate salvage");return
		if t.sim.players[a].advancement[0]!=150 or t.sim.players[b].advancement[0]!=125 or t.sim.players[c].advancement[0]!=125:fail("actual XP");return
		if t.story_pact_service.plans[gid].status!=3 or not t.story_pact_service.plans[gid].mentor_paid.has(a):fail("completed");return
		print("PASS: final claim saved mentor 3 Aether / 150 XP, each learner 3 Aether / 125 XP and 3 Sunresin, mentor's story unchanged")
		flag("done")
		if not await wait_for(func():return t.sim.players.is_empty(),25):fail("normal client exits");return
		t.leave();quit();return
	var i:=int(role)
	if not t.begin(false,"127.0.0.1",PORT,{"name":NAMES[i],"people":4,"style":1},false,true):fail("begin");return
	if not await wait_for(func():return t.joined and t.realm_build==3149 and not t.story_pact_view.is_empty() and hero().has("p") and seen("guide-ready") and t.frame.get("players",{}).size()==3 and not t.party_view.is_empty()):fail("join and capability joined=%s build=%s frame=%s pact=%s party=%s"%[t.joined,t.realm_build,t.frame.get("players",{}).size(),t.story_pact_view,t.party_view]);return
	var a:=id_in(t.frame.players,NAMES[0]);var b:=id_in(t.frame.players,NAMES[1]);var c:=id_in(t.frame.players,NAMES[2])
	print("Client ",role," has negotiated party and visible roster")
	if i==0:
		for m in [b,c]:
			if not await wait_for(func():return t.party_view.get("candidates",[]).has(m) and not t.link_stalled):fail("invite candidate");return
			if not t.party_open:await press(KEY_F2)
			if not t.party_open:fail("F2 panel");return
			if not await click("invite:"+str(m)):fail("invite click");return
			if not await wait_for(func():return t.party_view.get("members",{}).has(m)):fail("acceptance");return
			await create_timer(3.7).timeout
		if not await wait_for(func():return t.story_pact_view.can_plan==1):fail("mixed roles plan available");return
		if not await click("pact_page") or not await click("pact_plan:%d:1"%t.party_view.gid):fail("propose");return
	else:
		if not await wait_for(func():return not t.link_stalled and t.party_view.get("mode",0)==1 and t.party_view.get("other",0)==a):fail("incoming invitation");return
		await press(KEY_F2)
		if not t.party_open:fail("F2 recipient panel");return
		if not await click("accept:"+str(t.party_view.token)):fail("accept clicked");return
	if not await wait_for(func():return t.story_pact_view.status==1):fail("consent pending");return
	if i!=0 and not await click("pact_page"):fail("pact page");return
	if not await click("pact_ready:%d:%d"%[t.story_pact_view.gid,t.story_pact_view.token]):fail("confirm clicked");return
	if not await wait_for(func():return t.story_pact_view.status==2):fail("unanimous");return
	if not await click("pact_track"):fail("track click");return
	if i==0:
		if t.route_mode!="party_support" or t.party_focus_id not in [b,c]:fail("mentor follows actual learner");return
	else:
		if t.route_mode!="story" or t.story_chapter!=0:fail("learner actual chapter route");return
	flag("track-"+role)
	if not await wait_for(func():return seen("evidence-ready") and hero().p.distance_to(site+story.SHARDS[2])<2.):fail("evidence fixture");return
	if i>0:
		await press(KEY_E)
		if not await wait_for(func():return t.frame.story[0]&4):fail("own E evidence");return
		if t.journal_open:await press(KEY_ESCAPE)
	if not await wait_for(func():return seen("guardian-ready") and hero().p.distance_to(story.home(0,3))<8.):fail("guardian fixture");return
	for k in range(30):
		var target:Dictionary=t.selected_target()
		if not target.is_empty() and target.get("chapter",-1)==0 and target.get("site",-1)==3:break
		# selector may omit site from network snapshot; only final guardian is active nearby.
		if not target.is_empty() and target.get("chapter",-1)==0 and target.p.distance_to(story.home(0,3))<12.:break
		await press(KEY_TAB)
	# The first input can be sent before the acknowledged target/attack window.
	# Retry ordinary basic attacks while waiting for the others to contribute.
	for k in range(32):
		if seen("fight-ready"):break
		if hero().hp<=0:fail("downed before contribution");return
		t.input_event(g.qa_key(KEY_1))
		if hero().hp<70:t.input_event(g.qa_key(KEY_3))
		await create_timer(.35).timeout
	if not seen("fight-ready"):fail("all hit before combat");return
	for k in range(150):
		if i==0 and t.story_pact_view.members.get(t.local_id(),0)&pact.ASSISTED:break
		if i>0 and t.frame.story[0]&64:break
		if hero().hp<=0:fail("downed");return
		t.input_event(g.qa_key(KEY_1))
		if k>=3:t.input_event(g.qa_key(KEY_2))
		if hero().hp<70:t.input_event(g.qa_key(KEY_3))
		await create_timer(.25).timeout
	if not await wait_for(func():return seen("return-ready") and hero().p.distance_to(guide)<2.):fail("return guide");return
	if i>0:
		if i==2 and not await wait_for(func():return seen("first-claim")):fail("first claim anchor");return
		if t.regional_reward_site()!=0:fail("reward site");return
		await press(KEY_E)
		if not t.journal_open or not t.story_page:fail("normal story reward panel");return
		await press(KEY_2);await press(KEY_ENTER)
		if not await wait_for(func():return t.frame.story[0]&story.CLAIM and hero().aether==3 and t.advancement[0]==125 and t.supplies==[0,3,0]):fail("learner durable credit");return
		await press(KEY_ESCAPE)
	if not await wait_for(func():return seen("done") and t.story_pact_view.status==3 and int(t.story_pact_view.members.get(t.local_id(),0))&24==24):fail("all claims and paid status");return
	if i==0 and (hero().aether!=3 or t.advancement[0]!=150 or t.supplies!=[0,3,0] or t.frame.story[0]!=3199):fail("mentor exact receipt");return
	print("PASS: ",NAMES[i]," actual paid status and durable receipt")
	flag("observed-"+role)
	if not await wait_for(func():return range(3).all(func(n):return seen("observed-"+str(n)))):fail("receipt observation barrier");return
	await press(KEY_ESCAPE)
	if not await wait_for(func():return not t.running):fail("normal exit");return
	g.queue_free();await process_frame;quit()
