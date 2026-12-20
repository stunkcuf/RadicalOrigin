extends "open_reach_qa.gd"
## Two actual encrypted clients, one returning at the stamped courier post.
func flag(name_:String):
	var f:=FileAccess.open(OS.get_environment("RO_RELAY_FLAGS").path_join(name_),FileAccess.WRITE)
	f.store_string("ok")
func wait_flag(name_:String,seconds:=45)->bool:
	for i in range(seconds*4):
		if FileAccess.file_exists(OS.get_environment("RO_RELAY_FLAGS").path_join(name_)):return true
		await create_timer(.25).timeout
	return false
func enter(name_:String,build:int,first:bool)->bool:
	if not g.press_menu_button("Start Game"):return false
	if first:
		if not is_instance_valid(t.pass_field):return false
		t.pass_field.text=FileAccess.get_file_as_string("user://test.pass").strip_edges()
		if not g.press_menu_button("Sign in"):return false
	if not await wait_for(func():return not t.running and not t.selected_hero.is_empty()) or t.selected_hero.name!=name_:return false
	if not g.press_menu_button("Enter Eldryth"):return false
	return await wait_for(func():return t.joined and t.realm_build==build and t.supplies.size()==3 and hero().has("armor") and hero().has("weapon_choice") and t.advancement.size()==4)
func run():
	var args:=OS.get_cmdline_user_args()
	if args.size()!=4 or args[0]!="--isolated-local-qa" or not OS.get_environment("XDG_DATA_HOME").contains("dispatch-return-tls-client-"):failed("Isolated TLS QA required");return
	var phase:=args[1];var name_:String=args[2];var build:=int(args[3]);var rook:=name_=="Rook"
	g=load("res://main.tscn").instantiate();root.add_child(g);t=g.trial
	t.entry_path="user://test.server";t.hosted_origin="wss://localhost:24781"
	if not await enter(name_,build,true):failed("Admission");return
	var earned:=phase!="prior" and phase!="upgrade"
	var base_xp:=130 if rook else 65
	if hero().aether!=int(earned) or t.advancement[0]!=base_xp+(25 if earned else 0) or hero().armor!=[3,2] or hero().weapon_choice!=[1,1] or hero().commissions!=2:failed("Durable counters/gear");return
	var expected_stock:=[0,1,0] if rook and phase=="forward" else [0,0,0]
	if t.supplies!=expected_stock:failed("Stock");return
	if not await wait_for(func():return t.dispatch_view.get("stage",-1)==0):failed("Initial private inactive receipt");return
	if phase=="upgrade":
		if not await walk_to(Vector3(25,0,-30),1.7) or not await walk_to(Vector3(40,0,-90),1.6):failed("Courier approach");return
		if not await wait_for(func():return t.prompt().contains("Accept Sunvale Dispatch")):failed("Accept prompt");return
		await g.send_key_qa(KEY_E)
		if not await wait_for(func():return t.dispatch_view.get("stage",0)==1 and t.route().p==Vector3(58,0,-154)):failed("Pickup and guidance");return
		if not await walk_to(Vector3(58,0,-154),1.6):failed("Relay approach");return
		await g.send_key_qa(KEY_E)
		if not await wait_for(func():return t.dispatch_view.stage==2 and t.route().p==Vector3(77,0,-180)):failed("Stamp");return
		flag(name_+"stamped")
		if not await wait_flag(("Aster" if rook else "Rook")+"stamped"):failed("Companion stamp");return
		if rook:
			if not await wait_for(func():return t.frame.players.values().all(func(p):return p.name!="Aster")):failed("No departure witness");return
			flag("departed")
			if not await wait_for(func():return t.frame.players.values().any(func(p):return p.name=="Aster" and p.p.distance_to(Vector3(58,0,-154))<4.)):failed("No return witness");return
			flag("returned")
		else:
			var prev:Vector3=hero().p
			var remaining:int=t.dispatch_view.seconds
			await g.send_key_qa(KEY_ESCAPE)
			if not await wait_for(func():return not t.running) or not await wait_flag("departed"):failed("Leave/witness");return
			await create_timer(.8).timeout
			if not await enter(name_,build,false):failed("Reenter");return
			if not await wait_for(func():return t.dispatch_view.get("stage",0)==2 and t.route().get("p")==Vector3(77,0,-180)):failed("Resume stamped objective");return
			if hero().p.distance_to(prev)>.5 or t.dispatch_view.seconds>remaining or t.dispatch_view.seconds<remaining-20 or hero().aether!=0:failed("Position/deadline/reward on short return");return
			if not await wait_flag("returned"):failed("Friend missing");return
			print("PASS: same Aster resumed stamped waypoint (",hero().p.distance_to(prev)," m), countdown ",remaining," -> ",t.dispatch_view.seconds,", old companion witnessed")
		if not await walk_to(Vector3(77,0,-180),1.6):failed("Receiver");return
		await g.send_key_qa(KEY_E)
		if not await wait_for(func():return t.dispatch_view.stage==3 and hero().aether==1 and t.advancement[0]==base_xp+25):failed("Independent committed reward");return
		flag(name_+"earned")
		if not await wait_flag(("Aster" if rook else "Rook")+"earned"):failed("Friend reward");return
		if not rook:
			# Walk back by the same posts. The receipt may expire; cooldown must not.
			if not await walk_to(Vector3(58,0,-154),1.6) or not await walk_to(Vector3(40,0,-90),1.6):failed("Return to courier");return
			if not await wait_for(func():return t.dispatch_view.get("rests",[0,0])[0]>0):failed("First cooldown");return
			var left:int=t.dispatch_view.rests[0]
			await g.send_key_qa(KEY_ESCAPE)
			if not await wait_for(func():return not t.running):failed("Exit completed");return
			if not await enter(name_,build,false):failed("Reenter completed");return
			if not await wait_for(func():return t.dispatch_view.get("rests",[0,0])[0]>0):failed("Cooldown lost");return
			if t.dispatch_view.rests[0]>left:failed("Cooldown extended");return
			await g.send_key_qa(KEY_E);await create_timer(.7).timeout
			if t.dispatch_view.stage!=0 or hero().aether!=1 or t.advancement[0]!=base_xp+25:failed("Duplicate route after reconnect");return
			print("PASS: delivered route cooldown retained on second admission, repeat denied")
	elif phase=="recovery" and rook:
		if not await walk_to(t.Sim.Herbs.point(Vector2i(-1,0)),1.6):failed("Recovery resin");return
		await g.send_key_qa(KEY_E)
		if not await wait_for(func():return t.supplies==[0,1,0]):failed("Recovery reward");return
	print("PASS: ",phase," realm ",build,", same ",name_," counters and equipment")
	await g.send_key_qa(KEY_ESCAPE)
	if not await wait_for(func():return not t.running):failed("Exit");return
	g.queue_free();await process_frame;quit()
