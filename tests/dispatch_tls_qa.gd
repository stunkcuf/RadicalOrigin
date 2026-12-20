extends "open_reach_qa.gd"
func run():
	var args:=OS.get_cmdline_user_args()
	if args.size()!=4 or args[0]!="--isolated-local-qa" or not OS.get_environment("XDG_DATA_HOME").contains("dispatch-tls-client-"):failed("Isolated TLS QA required");return
	var phase:=args[1];var name_:String=args[2];var build:=int(args[3]);var old:=name_=="Rook"
	g=load("res://main.tscn").instantiate();root.add_child(g);t=g.trial
	t.entry_path="user://test.server";t.hosted_origin="wss://localhost:24781"
	if not g.press_menu_button("Start Game") or not is_instance_valid(t.pass_field):failed("TLS entry");return
	t.pass_field.text=FileAccess.get_file_as_string("user://test.pass").strip_edges()
	if not g.press_menu_button("Sign in"):failed("Admission");return
	if not await wait_for(func():return not t.running and not t.selected_hero.is_empty()) or t.selected_hero.name!=name_:failed("Select hero");return
	if not g.press_menu_button("Enter Eldryth"):failed("Enter");return
	if not await wait_for(func():return t.joined and t.realm_build==build and t.supplies.size()==3 and hero().has("armor") and hero().has("weapon_choice") and t.player_art.has(t.local_id())):failed("Profile");return
	await create_timer(.8).timeout
	var supported:bool=t.Release.BUILD>=3061 and build>=3061
	var baseline:int=130 if old else 65
	var earned:bool=not old and phase in ["restart","recovery","forward"]
	if hero().aether!=int(earned) or t.advancement[0]!=baseline+(25 if earned else 0) or hero().armor!=[3,2] or hero().weapon_choice!=[1,1] or hero().commissions!=2:failed("Gear/XP/balance");return
	if supported:
		if not await wait_for(func():return t.dispatch_view.get("stage",-1)==0):failed("Private inactive receipt");return
	elif not old and not t.dispatch_view.is_empty():failed("Old host must not fabricate dispatch");return
	if phase=="upgrade":
		# The first route is reached using ordinary movement and real E.
		if not await walk_to(Vector3(25,0,-30),1.7):failed("Plaza exit");return
		if not await walk_to(Vector3(40,0,-90),1.6):failed("Southroad courier");return
		if old:
			if t.prompt().contains("Dispatch"):failed("Legacy unseen interaction");return
			await g.send_key_qa(KEY_E);await create_timer(.6).timeout
			if hero().aether!=0 or t.advancement[0]!=baseline:failed("Legacy unadvertised reward");return
			print("PASS: legacy peer walked to courier; no invisible task or extra reward")
		else:
			if not await wait_for(func():return t.prompt().contains("Accept Sunvale Dispatch")):failed("Visible real dispatch prompt "+t.prompt());return
			await g.send_key_qa(KEY_E)
			if not await wait_for(func():return t.dispatch_view.get("stage",0)==1 and t.route().p==Vector3(58,0,-154)):failed("Pickup and route guidance "+str(t.dispatch_view));return
			if not await walk_to(Vector3(58,0,-154),1.6):failed("Relay approach");return
			if not t.prompt().contains("Stamp dispatch"):failed("Relay prompt "+t.prompt());return
			await g.send_key_qa(KEY_E)
			if not await wait_for(func():return t.dispatch_view.stage==2 and t.route().p==Vector3(77,0,-180)):failed("Acknowledged stamp");return
			if not await walk_to(Vector3(77,0,-180),1.6):failed("Receiver approach");return
			if not t.prompt().contains("Deliver stamped dispatch"):failed("Receiver prompt "+t.prompt());return
			await g.send_key_qa(KEY_E)
			if not await wait_for(func():return t.dispatch_view.stage==3 and hero().aether==1 and t.advancement[0]==90):failed("Committed progression "+str(t.dispatch_view));return
			await create_timer(.65).timeout
			await g.send_key_qa(KEY_E)
			await create_timer(.5).timeout
			if hero().aether!=1 or t.advancement[0]!=90:failed("Duplicate reward");return
			print("PASS: real courier pickup, guided relay, receiver and one Aether/25 XP via actual TLS keyboard input")
	elif phase=="recovery" and old:
		if not await walk_to(t.Sim.Herbs.point(Vector2i(-1,0)),1.6):failed("Recovery gathering");return
		await g.send_key_qa(KEY_E)
		if not await wait_for(func():return t.supplies==[0,1,0]):failed("Recovery material");return
	elif old and phase=="forward" and t.supplies!=[0,1,0]:failed("Forward retains recovery material");return
	print("PASS: ",phase," realm ",build,", same ",name_," counters and gear")
	await g.send_key_qa(KEY_ESCAPE)
	if not await wait_for(func():return not t.running):failed("Exit");return
	g.queue_free();await process_frame;quit()
