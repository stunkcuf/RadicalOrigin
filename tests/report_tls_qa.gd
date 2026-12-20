extends "open_reach_qa.gd"
func run():
	var args:=OS.get_cmdline_user_args()
	if args.size()!=4 or args[0]!="--isolated-local-qa" or not OS.get_environment("XDG_DATA_HOME").contains("report-tls-client-"):failed("Isolated TLS QA required");return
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
	var baseline:int=130 if old else 65
	if hero().aether!=0 or t.advancement[0]!=baseline or hero().armor!=[3,2] or hero().weapon_choice!=[1,1] or hero().commissions!=2:failed("Gear/XP/balance");return
	if phase=="upgrade":
		if not await wait_for(func():return t.frame.get("players",{}).size()==2):failed("Both peers share the hub");return
		if old:
			# Stay connected while the newer peer captures its actual snapshot.
			await create_timer(3.).timeout
		else:
			var seq:int=t.action_seq
			await g.send_key_qa(KEY_F8)
			if not await wait_for(func():return not t.field_report_last_path.is_empty() and FileAccess.file_exists(t.field_report_last_path)):failed("Shared F8 report");return
			var body:=FileAccess.get_file_as_string(t.field_report_last_path)
			var report:Dictionary=JSON.parse_string(body)
			if report.mode!="shared" or report.realm_build!=build or report.client_build!=3062 or int(report.nearby_heroes)!=1 or int(report.mastery[0])!=65 or t.action_seq!=seq or body.contains("Rook") or body.contains("Aster") or body.contains("localhost"):failed("Shared report privacy/state "+body);return
			print("PASS: actual TLS F8, other hero visible but unnamed, no network action or progression mutation")
	elif phase=="recovery" and old:
		if not await walk_to(t.Sim.Herbs.point(Vector2i(-1,0)),1.6):failed("Recovery gathering");return
		await g.send_key_qa(KEY_E)
		if not await wait_for(func():return t.supplies==[0,1,0]):failed("Recovery material");return
	elif old and phase=="forward" and t.supplies!=[0,1,0]:failed("Forward retains recovery material");return
	print("PASS: ",phase," realm ",build,", same ",name_," counters and gear")
	await g.send_key_qa(KEY_ESCAPE)
	if not await wait_for(func():return not t.running):failed("Exit");return
	g.queue_free();await process_frame;quit()
