extends "open_reach_qa.gd"
func run():
	var args:=OS.get_cmdline_user_args()
	if args.size()!=4 or args[0]!="--isolated-local-qa" or not OS.get_environment("XDG_DATA_HOME").contains("journey-tls-client-"):failed("Isolated TLS QA required");return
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
	var ranks:Array=[130,1,0,0] if old else [130,0,0,0] if phase in ["prior","upgrade"] else [130,0,1,0]
	if hero().aether!=0 or t.advancement!=ranks or hero().armor!=[3,2] or hero().weapon_choice!=[1,1] or hero().commissions!=2:failed("Gear/XP/balance");return
	if phase=="upgrade":
		if not await wait_for(func():return t.frame.get("players",{}).size()==2):failed("Both peers share the hub");return
		if old:
			await create_timer(4.).timeout
		else:
			var seq:int=t.action_seq
			var route:String=t.current_route()
			await g.send_key_qa(KEY_J)
			if not t.journey_page or not t.journal_open or t.journey_cards()[1].action!="skills" or t.current_route()!=route:failed("Shared current advice");return
			t.link_stalled=true
			t.select_journey(1)
			if not t.journal_open or t.action_seq!=seq:failed("Stale suggestion");return
			t.link_stalled=false
			await g.send_key_qa(KEY_2)
			if not t.skill_view or not t.armory_open or t.action_seq!=seq:failed("No action until explicit train");return
			await g.send_key_qa(KEY_2)
			if not await wait_for(func():return t.advancement==[130,0,1,0]):failed("Actual mastery training");return
			await g.send_key_qa(KEY_J)
			if not t.journey_page or t.journey_cards()[1].action!="bag":failed("After training advice");return
			await g.send_key_qa(KEY_4)
			if t.journal_open or t.current_route()!="tideglass":failed("Actual adventure tracking");return
			print("PASS: simultaneous mixed clients, actual journey tracking and explicit mastery training")
	elif phase=="recovery" and old:
		if not await walk_to(t.Sim.Herbs.point(Vector2i(-1,0)),1.6):failed("Recovery gathering");return
		await g.send_key_qa(KEY_E)
		if not await wait_for(func():return t.supplies==[0,1,0]):failed("Recovery material");return
	elif old and phase=="forward" and t.supplies!=[0,1,0]:failed("Forward retains recovery material");return
	print("PASS: ",phase," realm ",build,", same ",name_," counters and gear")
	await g.send_key_qa(KEY_ESCAPE)
	if not await wait_for(func():return not t.running):failed("Exit");return
	g.queue_free();await process_frame;quit()
