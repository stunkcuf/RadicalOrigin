extends SceneTree
## Three independent real loopback clients; seeded already-viewed heroes.
## Server controls nearby and NPC/resource positioning only, not invitations or quest actions.
var g:Node
var t:Node
var role:String
var dir:String
const PORT=24795
const NAMES=["Support Aster","Support Briar","Support Rowan"]
func _initialize():run.call_deferred()
func fail(message:String):
	push_error(role+" "+message);quit(2)
func wait_for(check:Callable,seconds:=40)->bool:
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
		await create_timer(.3).timeout
		return true
	return false
func press(code:Key):
	t.input_event(g.qa_key(code))
	await create_timer(.2).timeout
func track(id:String)->bool:
	await press(KEY_J)
	if not t.adventure_log_page:return false
	t.adventure_log_switch(1)
	for page in range(20):
		if not await wait_for(func():return not t.adventure_log_boxes.is_empty()):return false
		var idx:int=t.adventure_log_drawn.find(id)
		if idx>=0:
			var e:=InputEventMouseButton.new()
			e.button_index=MOUSE_BUTTON_LEFT;e.pressed=true;e.position=t.adventure_log_boxes.buttons[idx].get_center()
			t.input_event(e)
			await process_frame
			return not t.journal_open
		if t.adventure_log_boxes.page+1>=t.adventure_log_boxes.pages:return false
		await press(KEY_PAGEDOWN)
	return false
func run():
	var args:=OS.get_cmdline_user_args()
	if not OS.get_environment("XDG_DATA_HOME").contains("party-quest-isolated") or args.size()<2:quit(3);return
	role=args[0];dir=args[1]
	if "--mount" in args:
		var bridge=load("res://release_bridge.gd").new()
		DirAccess.make_dir_recursive_absolute(bridge.CACHE)
		var flow:String=bridge.install_flow();bridge.free()
		if flow.is_empty() or not ProjectSettings.load_resource_pack(args[args.find("--mount")+1],true) or not ProjectSettings.load_resource_pack(flow,true):fail("mount");return
	g=load("res://main.tscn").instantiate();root.add_child(g);t=g.trial
	Engine.max_fps=30
	if role=="server":
		t.start_dedicated(PORT,"127.0.0.1")
		if not t.running:fail("server not ready");return
		flag("server-ready")
		if not await wait_for(func():return t.sim.players.size()==3):fail("three real clients");return
		var a:=id_in(t.sim.players,NAMES[0]);var b:=id_in(t.sim.players,NAMES[1]);var c:=id_in(t.sim.players,NAMES[2])
		if a*b*c==0:fail("identity missing");return
		t.sim.players[a].p=Vector3(0,0,0);t.sim.players[b].p=Vector3(2,0,0);t.sim.players[c].p=Vector3(4,0,0)
		flag("nearby-ready")
		if not await wait_for(func():return t.party_service.group(a)>0 and t.party_service.group(b)==t.party_service.group(a)):fail("consensual group");return
		if t.party_service.group(c)!=0:fail("outsider joined");return
		if not await wait_for(func():return seen("followed")):fail("quest follow");return
		var p:Dictionary=t.sim.players[a];var ally:Dictionary=t.sim.players[b];var outsider:Dictionary=t.sim.players[c]
		if p.commission_active or ally.commission_active or outsider.commission_active:fail("plan changed quest state");return
		p.p=t.Sim.STEWARD+Vector3(-.5,0,0);ally.p=t.Sim.STEWARD+Vector3(.5,0,0)
		p.travel_lock=0.;ally.travel_lock=0.
		flag("steward-ready")
		if not await wait_for(func():return p.commission_active and ally.commission_active):fail("individual E accept");return
		if outsider.commission_active:fail("outsider state");return
		p.p=t.Sim.LUMEN_NODES[0];ally.p=t.Sim.LUMEN_NODES[1]
		p.hub_cd=0.;ally.hub_cd=0.
		flag("harvest-ready")
		if not await wait_for(func():return p.ore==1 and ally.ore==1):fail("independent harvest");return
		if outsider.ore!=0:fail("outsider ore");return
		print("PASS: real authority, two independent E accepts and harvests; outsider untouched")
		if not await wait_for(func():return seen("left") and t.party_service.group(b)==0):fail("member departure");return
		flag("done")
		await create_timer(1.5).timeout
		t.leave();quit();return
	var i:=int(role)
	if not t.begin(false,"127.0.0.1",PORT,{"name":NAMES[i],"people":4,"style":i},false,true):fail("begin");return
	if not await wait_for(func():return t.joined and t.party_view.has("gid") and t.frame.get("players",{}).size()==3):fail("join and capability");return
	var a:=id_in(t.frame.players,NAMES[0]);var b:=id_in(t.frame.players,NAMES[1]);var c:=id_in(t.frame.players,NAMES[2])
	if i==0:
		if not await wait_for(func():return seen("nearby-ready") and t.party_view.candidates.has(b) and not t.link_stalled):fail("invite candidate");return
		await press(KEY_F2)
		if not await wait_for(func():return t.party_open and t.party_view.candidates.has(b) and not t.link_stalled):fail("party opening");return
		if not await click("invite:"+str(b)):fail("invite click "+str(t.party_view));return
		if not await wait_for(func():return t.party_view.members.has(b)):fail("acceptance");return
		await press(KEY_ESCAPE)
		if not await track("story:0"):fail("J track revealed story");return
		if t.route_mode!="story" or t.story_chapter!=0:fail("wrong story chapter");return
		await press(KEY_F2)
		if not await click("quest_page") or not await click("quest_share"):fail("share story chapter");return
		await press(KEY_ESCAPE)
		if not await wait_for(func():return seen("story-followed")):fail("story follow");return
		await create_timer(1.1).timeout
		if not await track("commission:0"):fail("J track Lumen");return
		if t.route_mode!="commission":fail("tracked wrong quest");return
		await press(KEY_F2)
		if not await click("quest_page") or not await click("quest_share"):fail("share via F2 hitbox");return
		await press(KEY_ESCAPE)
	elif i==1:
		if not await wait_for(func():return t.party_view.mode==1 and t.party_view.other==a):fail("incoming invitation");return
		await press(KEY_F2)
		if not await click("accept:"+str(t.party_view.token)):fail("accept clicked");return
		await press(KEY_ESCAPE)
		if not await wait_for(func():return not t.active_party_quest().is_empty()):fail("private plan");return
		if t.party_quest_offer.id!=a or t.incoming_party_quest().id!="story:0":fail("wrong story sender or row");return
		await press(KEY_F2)
		if not await click("quest_page") or not await click("quest_follow") or t.route_mode!="story" or t.story_chapter!=0:fail("follow exact story");return
		flag("story-followed")
		print("PASS: exact revealed story chapter shared and explicitly followed")
		if not await wait_for(func():return t.active_party_quest().get("mode","")=="commission"):fail("second plan");return
		if t.party_quest_offer.id!=a or t.incoming_party_quest().id!="commission:0":fail("wrong sender or personal row");return
		if t.route_mode=="commission":fail("unsolicited plan changed route");return
		await press(KEY_F2)
		var seq:int=t.action_seq
		if not await click("quest_page") or not await click("quest_follow"):fail("follow via F2 hitbox");return
		if t.route_mode!="commission" or t.action_seq!=seq or not t.party_quest_offer.is_empty():fail("follow must only guide");return
		flag("followed")
	else:
		if not await wait_for(func():return seen("followed")):fail("followed");return
		if not t.party_quest_offer.is_empty() or t.chat_records.any(func(e):return e.channel==3):fail("outsider received private plan");return
	if i<2:
		if not await wait_for(func():return seen("steward-ready") and t.frame.players[t.local_id()].p.distance_to(t.Sim.STEWARD)<2.):fail("steward fixture");return
		await press(KEY_E)
		if not await wait_for(func():return t.frame.players[t.local_id()].commission_active):fail("own NPC acceptance");return
		if not await wait_for(func():return seen("harvest-ready") and t.frame.players[t.local_id()].p.distance_to(t.Sim.LUMEN_NODES[i])<2.):fail("harvest fixture");return
		await press(KEY_E)
		if not await wait_for(func():return t.frame.players[t.local_id()].ore==1):fail("own harvest acknowledgment");return
		print("PASS: ",NAMES[i]," real own quest acceptance and harvest")
		if i==1:
			await press(KEY_F2)
			if not await click("quest_page") or not await click("quest_share"):fail("return plan");return
			if not await wait_for(func():return seen("pending-confirmed")):fail("pending route");return
			if not await click("quest_page"):fail("back");return
			if not await click("leave:"+str(t.party_view.gid)):fail("leave");return
			flag("left")
		else:
			if not await wait_for(func():return t.active_party_quest().get("id",0)==b):fail("incoming return plan");return
			flag("pending-confirmed")
			if not await wait_for(func():return not t.party_view.members.has(b) and t.party_quest_offer.is_empty()):fail("stale plan after leave");return
			print("PASS: departure invalidates unfollowed offer")
	
	if not await wait_for(func():return seen("done")):fail("completion");return
	await press(KEY_ESCAPE)
	if not await wait_for(func():return not t.running):fail("normal exit");return
	print("PASS: ",NAMES[i]," independent mounted client completed")
	g.queue_free();await process_frame;quit()
