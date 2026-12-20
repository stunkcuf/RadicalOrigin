extends "open_reach_qa.gd"
## Real TLS client. Outage controlled outside Godot by a transparent TCP proxy.
func marker(name_:String)->bool:
	return FileAccess.file_exists(OS.get_environment("RO_QA_SYNC").path_join(name_))

func mark(name_:String):
	var f:=FileAccess.open(OS.get_environment("RO_QA_SYNC").path_join(name_),FileAccess.WRITE)
	f.store_string("ok")

func roster_id(name_:String)->int:
	for id in t.frame.get("players",{}):
		if t.frame.players[id].name==name_:return id
	return 0

func progress_ok(name_:String,previous:int)->bool:
	return t.joined and hero().name==name_ and hero().armor==[3,2] and hero().weapon_choice==[1,1] and hero().commissions==2 and t.advancement==[130,0,1,0] and t.supplies==[0,previous if name_=="Rook" else 0,0]

func gather(previous:int)->bool:
	if not await walk_to(t.Sim.Herbs.point(Vector2i(-1,0)),1.6):return false
	await g.send_key_qa(KEY_E)
	return await wait_for(func():return t.supplies==[0,previous+1,0])

func run():
	var args:=OS.get_cmdline_user_args()
	if args.size()!=5 or args[0]!="--isolated-local-qa" or not OS.get_environment("XDG_DATA_HOME").contains("silent-socket-") or OS.get_environment("RO_QA_SYNC").is_empty():
		failed("Isolated silent socket QA required");return
	var phase:=args[1]
	var name_:String=args[2]
	var build:=int(args[3])
	var prior:=int(args[4])
	g=load("res://main.tscn").instantiate();root.add_child(g);t=g.trial
	t.entry_path="user://test.server"
	t.hosted_origin="wss://localhost:24782" if phase=="fault" and name_=="Rook" else "wss://localhost:24781"
	if not g.press_menu_button("Start Game") or not is_instance_valid(t.pass_field):failed("Entry");return
	t.pass_field.text=FileAccess.get_file_as_string("user://test.pass").strip_edges()
	if not g.press_menu_button("Sign in"):failed("Admission");return
	if not await wait_for(func():return not t.running and not t.selected_hero.is_empty()) or t.selected_hero.name!=name_:failed("Select same hero");return
	if not g.press_menu_button("Enter Eldryth"):failed("Enter");return
	if not await wait_for(func():return t.joined and t.realm_build==build and t.supplies.size()==3 and t.player_art.has(t.local_id()) and hero().has("weapon_choice") and hero().has("armor") and t.advancement.size()==4):
		failed("Join");return
	if not progress_ok(name_,prior):failed("Existing progression");return
	if phase=="fault":
		if not await wait_for(func():return t.frame.players.size()==2):failed("Roster");return
		var old_id:=roster_id("Rook")
		if name_=="Rook":
			if not await gather(prior):failed("Gather before fault");return
			if not await wait_for(func():return marker("observer-ready")):failed("Observer ready");return
			t.route_mode="story";t.yaw=.7;t.pitch=4.;t.distance=9.5
			mark("cut")
			if not await wait_for(func():return t.link_stalled):failed("Client did not freeze stale view");return
			var seq:int=t.action_seq;var movement:int=t.input_seq
			t.send_action(1);t.send_move(Vector2.RIGHT);t.send_chat(t.Social.REALM,"Must not transmit")
			if t.action_seq!=seq or t.input_seq!=movement:failed("Stalled intents not blocked");return
			print("PASS: stale view suppressed actions and movement")
			if not await wait_for(func():return not t.reconnect_hero.is_empty() and t.reconnect_index>0):failed("Automatic reconnect not started");return
			if not await wait_for(func():return t.joined and t.local_id()!=old_id and t.realm_build==build and t.supplies.size()==3 and t.advancement.size()==4 and hero().has("armor") and hero().has("weapon_choice")):failed("Automatic return failed");return
			if not progress_ok(name_,prior+1) or t.route_mode!="story" or absf(t.yaw-.7)>.01 or not marker("backend-released"):failed("Recovered hero or presentation mismatch");return
			print("PASS: same character, prior reward and route/camera restored after half-open socket")
		else:
			mark("observer-ready")
			if not await wait_for(func():return marker("cut")):failed("No outage");return
			if not await wait_for(func():return t.joined and not t.frame.players.has(old_id)):failed("Old connection never released");return
			if not await wait_for(func():return roster_id("Rook")!=0 and roster_id("Rook")!=old_id):failed("Peer did not return");return
			if not progress_ok(name_,0) or not t.reconnect_hero.is_empty():failed("Healthy observer interrupted");return
			print("PASS: healthy stationary old client stayed connected and saw same hero return")
		var msg:="After reconnect"
		t.send_chat(t.Social.REALM,msg)
		if not await wait_for(func():return t.chat_records.filter(func(e):return e.text==msg).size()==2):failed("Shared realm chat after recovery");return
		mark(name_+"-done")
		if not await wait_for(func():return marker("Rook-done") and marker("Aster-done")):failed("Completion barrier");return
	elif phase=="recovery" and name_=="Rook":
		if not await gather(prior):failed("New recovery reward");return
	print("PASS: ",phase," ",name_," build ",build," exact progression")
	await create_timer(.7).timeout
	await g.send_key_qa(KEY_ESCAPE)
	if not await wait_for(func():return not t.running):failed("Exit");return
	g.queue_free();await process_frame;quit()
