extends SceneTree
## Three independent real loopback clients; seeded already-viewed heroes.
## Server sets only the controlled injury/zone test scenario, not party or rescue.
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
func run():
	var args:=OS.get_cmdline_user_args()
	if not OS.get_environment("XDG_DATA_HOME").contains("party-support-isolated") or args.size()<2:quit(3);return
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
		if not await wait_for(func():return t.party_service.group(a)>0 and t.party_service.group(b)==t.party_service.group(a)):fail("consensual group");return
		if t.party_service.group(c)!=0:fail("outsider joined");return
		if not await wait_for(func():return seen("focus-selected")):fail("focus control");return
		var p:Dictionary=t.sim.players[a];var ally:Dictionary=t.sim.players[b];var outsider:Dictionary=t.sim.players[c]
		p.p=Vector3(0,0,0);ally.p=Vector3(2,0,0);outsider.p=Vector3(1,0,0)
		p.travel_lock=0.;ally.travel_lock=0.;outsider.travel_lock=0.
		ally.hp=0.;outsider.hp=0.
		flag("injury-ready")
		if not await wait_for(func():return ally.hp>0):fail("selected revive never reached authority");return
		if outsider.hp!=0. or p.revives!=1:fail("wrong target or duplicate revive");return
		print("PASS: actual server accepted exactly one explicit rescue for selected Briar; nearer outsider Rowan remained down")
		if not await wait_for(func():return seen("rescue-confirmed")):fail("client receipt");return
		if not t.sim.transfer(b,t.World.FRONTIER):fail("controlled cross-zone fixture");return
		flag("zone-ready")
		if not await wait_for(func():return seen("route-confirmed")):fail("cross-zone route");return
		if not await wait_for(func():return t.party_service.group(b)==0 and seen("focus-cleared")):fail("leave removed selection");return
		print("PASS: authoritative departure and session-scoped focus removal")
		flag("done")
		await create_timer(1.5).timeout
		t.leave();quit();return
	var i:=int(role)
	if not t.begin(false,"127.0.0.1",PORT,{"name":NAMES[i],"people":4,"style":i},false,true):fail("begin");return
	if not await wait_for(func():return t.joined and t.party_view.has("gid") and t.frame.get("players",{}).size()==3):fail("join and capability");return
	var a:=id_in(t.frame.players,NAMES[0]);var b:=id_in(t.frame.players,NAMES[1]);var c:=id_in(t.frame.players,NAMES[2])
	if i==0:
		if not await wait_for(func():return t.party_view.candidates.has(b)):fail("invite candidate");return
		await press(KEY_F2)
		if not await click("invite:"+str(b)):fail("invite click");return
		if not await wait_for(func():return t.party_view.members.has(b)):fail("acceptance");return
		if not await click("focus:"+str(b)) or t.current_route()!="party_support" or t.party_focus_id!=b:fail("focus click");return
		flag("focus-selected")
		if not await wait_for(func():return seen("injury-ready") and t.frame.players[b].hp==0 and t.frame.players[c].hp==0 and not t.selected_party_rescue().is_empty()):fail("eligible selective revive");return
		if t.nearby_rescue().get("id",0)!=c or t.route().get("p")!=t.frame.players[b].p:fail("closer outsider vs exact focus");return
		await press(KEY_F6)
		if not await wait_for(func():return t.frame.players[b].hp>0 and t.frame.players[c].hp==0):fail("wrong target revived");return
		var seq:int=t.action_seq
		await press(KEY_F6)
		if t.action_seq!=seq:fail("F6 fell through to nearer outsider");return
		print("PASS: client focus, explicit F6, acknowledged selected revival; repeat F6 did not send")
		flag("rescue-confirmed")
		if not await wait_for(func():return seen("zone-ready") and t.party_view.members.get(b,{}).get("zone",-1)==3 and not t.frame.players.has(b)):fail("remote roster");return
		var goal:Dictionary=t.route()
		if goal.get("dynamic",false) or not goal.get("p") is Vector3 or not goal.get("detail","").contains("Heartwood"):fail("cross-zone route "+str(goal));return
		seq=t.action_seq
		await press(KEY_F6)
		if t.action_seq!=seq:fail("remote F6 sent action");return
		print("PASS: cross-zone coarse Heartwood roster, actual gate guidance, no remote position or rescue")
		flag("route-confirmed")
		if not await wait_for(func():return not t.party_view.members.has(b) and t.party_focus_id==0 and t.current_route()!="party_support"):fail("stale focus after leave");return
		flag("focus-cleared")
	elif i==1:
		if not await wait_for(func():return t.party_view.mode==1 and t.party_view.other==a):fail("incoming invitation");return
		await press(KEY_F2)
		if not await click("accept:"+str(t.party_view.token)):fail("accept clicked");return
		await press(KEY_ESCAPE)
		if not await wait_for(func():return seen("route-confirmed") and t.frame.phase=="frontier"):fail("wait for regroup");return
		await press(KEY_F2)
		if not await click("leave:"+str(t.party_view.gid)):fail("leave click");return
	else:
		if t.party_view.members.has(a) or t.party_view.members.has(b):fail("outsider initially saw roster");return
	if not await wait_for(func():return seen("done")):fail("completion");return
	await press(KEY_ESCAPE)
	if not await wait_for(func():return not t.running):fail("normal exit");return
	print("PASS: ",NAMES[i]," independent mounted client completed")
	g.queue_free();await process_frame;quit()
