extends "open_reach_qa.gd"
## Exact exported client data on Linux; independent native TLS authority.
func seen(name_:String)->bool:
	return t.frame.get("players",{}).values().any(func(p):return p.name==name_ and p.p.distance_to(t.meeting.HOME)<5.)
func write_flag(name_:String):
	var f:=FileAccess.open(OS.get_environment("RO_RELAY_FLAGS").path_join(name_),FileAccess.WRITE)
	f.store_string("ok")
func has_flag(name_:String)->bool:
	return FileAccess.file_exists(OS.get_environment("RO_RELAY_FLAGS").path_join(name_))
func wait_flag(name_:String)->bool:
	for i in range(240):
		if has_flag(name_):return true
		await create_timer(.5).timeout
	return false
func got_chat()->bool:
	return t.chat_records.any(func(e):return e.name=="Rook" and e.text=="Meet at the Waystation • H to track" and e.channel==t.Social.REALM)
func run():
	var args:=OS.get_cmdline_user_args()
	if args.size()!=4 or args[0]!="--isolated-local-qa" or not OS.get_environment("XDG_DATA_HOME").contains("meeting-tls-client-"):failed("Isolated TLS QA required");return
	var phase:=args[1];var name_:String=args[2];var build:=int(args[3])
	g=load("res://main.tscn").instantiate();root.add_child(g);t=g.trial
	t.entry_path="user://test.server";t.hosted_origin="wss://localhost:24781"
	if not g.press_menu_button("Start Game") or not is_instance_valid(t.pass_field):failed("Entry");return
	t.pass_field.text=FileAccess.get_file_as_string("user://test.pass").strip_edges()
	if not g.press_menu_button("Sign in"):failed("Sign in");return
	if not await wait_for(func():return not t.running and not t.selected_hero.is_empty()) or t.selected_hero.name!=name_:failed("Identity");return
	if not g.press_menu_button("Enter Eldryth"):failed("Enter");return
	if not await wait_for(func():return t.joined and t.realm_build==build and t.supplies.size()==3 and hero().has("armor") and hero().has("weapon_choice") and t.advancement.size()==4):failed("Join");return
	if hero().commissions!=2 or hero().armor!=[3,2] or hero().weapon_choice!=[1,1] or t.advancement!=[130,0,1,0]:failed("Durable gear/XP");return
	var expected:=0
	if name_=="Rook":expected=2 if phase=="forward" else 1 if phase in ["cold","recovery"] else 0
	if t.supplies!=[0,expected,0]:failed("Durable resin");return
	if phase=="upgrade":
		if name_=="Aster":
			if not await walk_to(Vector3(0,0,-14),1.8) or not await walk_to(t.Sim.WILDS_GATE,1.7):failed("Ashglass known gate approach");return
			await g.send_key_qa(KEY_E)
			if not await wait_for(func():return t.frame.phase=="wilds"):failed("Enter Ashglass unlocked shortcut");return
			await create_timer(1.2).timeout
			write_flag("in_ashglass")
			if not await wait_for(func():return t.meeting.pending.get("home",false) and got_chat()):failed("Cross-zone invite lost");return
			if not t.meeting.target.is_empty():failed("Unsolicited invite forced tracking");return
			await g.send_key_qa(KEY_F)
			if t.meeting.target.get("p")!=t.meeting.HOME or t.route().p!=t.Sim.WILD_CAMP:failed("Return route after F");return
			print("PASS: Aster in Ashglass received Rook’s invite, F accepted real return guidance")
			# Follow actual return beacon in the Ashglass instance.
			t.yaw=0
			for i in range(50):
				var d:Vector3=t.Sim.WILD_CAMP-hero().p
				if d.length()<2.:break
				key(KEY_A,d.x<-.86);key(KEY_D,d.x>.86);key(KEY_W,d.z<-.86);key(KEY_S,d.z>.86)
				await create_timer(.08).timeout
			for code in [KEY_A,KEY_D,KEY_W,KEY_S]:key(code,false)
			await g.send_key_qa(KEY_E)
			if not await wait_for(func():return t.frame.phase=="outpost") or t.meeting.target.get("p")!=t.meeting.HOME:failed("Return or accepted route lost");return
			if not await walk_to(t.meeting.HOME,1.65):failed("Return plaza");return
			if not await wait_for(func():return seen("Rook")):failed("Rook not visible at destination");return
			write_flag("aster_home")
			if not await wait_for(func():return t.meeting.target.is_empty()):failed("Route not cleared on arrival");return
			print("PASS: Aster returned and walked into Rook's actual Waystation roster and previous quest route resumed")
		elif name_=="Cedar":
			write_flag("legacy_ready")
			if not await wait_flag("invited") or not await wait_for(got_chat):failed("Legacy fallback missing");return
			if not t.meeting.pending.is_empty():failed("Old client interpreted unknown event");return
			print("PASS: 3070 client saw normal invitation chat, no unknown event side effects")
			write_flag("legacy_saw")
		else:
			if not await walk_to(t.meeting.HOME,1.6) or not await wait_flag("in_ashglass") or not await wait_flag("legacy_ready"):failed("Wait for separated friends");return
			await g.send_key_qa(KEY_ENTER)
			if not t.chat_open:failed("Real chat composer");return
			t.chat_panel.field.text="/meet"
			t.chat_panel.field.text_submitted.emit("/meet")
			if not await wait_for(func():return got_chat() and t.meeting.target.get("p")==t.meeting.HOME):failed("Own invite not acknowledged");return
			write_flag("invited")
			if not await wait_flag("legacy_saw") or not await wait_flag("aster_home") or not await wait_for(func():return seen("Aster")):failed("Friend did not arrive in same roster");return
			print("PASS: Rook used composer /meet, saw Aster return into same roster")
			if not await walk_to(t.Sim.Herbs.point(Vector2i(-1,0)),1.6):failed("Gather approach");return
			await g.send_key_qa(KEY_E)
			if not await wait_for(func():return t.supplies==[0,1,0]):failed("Acknowledged resin");return
	elif phase=="recovery" and name_=="Rook":
		if not await walk_to(t.Sim.Herbs.point(Vector2i(-1,0)),1.6):failed("Recovery gather");return
		await g.send_key_qa(KEY_E)
		if not await wait_for(func():return t.supplies==[0,2,0]):failed("Recovery reward");return
	print("PASS: ",phase," ",name_," exact progression, authority ",build)
	await g.send_key_qa(KEY_ESCAPE)
	if not await wait_for(func():return not t.running):failed("Orderly leave");return
	g.queue_free();await process_frame;quit()
