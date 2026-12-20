extends "open_reach_qa.gd"
## Real isolated TLS realm, no simulated HP changes in this test.
func friend(name_:String)->Dictionary:
	for p in t.frame.get("players",{}).values():
		if p.name==name_:return p
	return {}
func run():
	var args:=OS.get_cmdline_user_args()
	if args.size()!=4 or args[0]!="--isolated-local-qa" or not OS.get_environment("XDG_DATA_HOME").contains("revive-tls-client-"):failed("Isolated TLS QA required");return
	var phase:=args[1];var name_:String=args[2];var build:=int(args[3]);var tank:=name_=="Rook"
	g=load("res://main.tscn").instantiate();root.add_child(g);t=g.trial
	t.entry_path="user://test.server";t.hosted_origin="wss://localhost:24781"
	if not g.press_menu_button("Start Game") or not is_instance_valid(t.pass_field):failed("Entry");return
	t.pass_field.text=FileAccess.get_file_as_string("user://test.pass").strip_edges()
	if not g.press_menu_button("Sign in"):failed("Sign in");return
	if not await wait_for(func():return not t.running and not t.selected_hero.is_empty()) or t.selected_hero.name!=name_:failed("Identity");return
	if not g.press_menu_button("Enter Eldryth"):failed("Enter");return
	if not await wait_for(func():return t.joined and t.realm_build==build and t.supplies.size()==3 and hero().has("armor") and hero().has("weapon_choice") and t.advancement.size()==4):failed("Join");return
	if hero().commissions!=2 or hero().armor!=[3,2] or hero().weapon_choice!=[1,1] or t.advancement!=[130,0,1,0]:failed("Durable gear/XP");return
	var expected:=(2 if phase=="forward" else 1 if phase in ["cold","recovery"] else 0) if tank else 0
	if t.supplies!=[0,expected,0]:failed("Durable resin");return
	if phase=="rescue":
		var home:Vector3=t.Sim.HUNTS[2]
		var staging:=home+Vector3(0,0,-15)
		if not await walk_to(staging,1.6):failed("Hunt approach");return
		if not await wait_for(func():return not friend("Aster" if tank else "Rook").is_empty() and friend("Aster" if tank else "Rook").p.distance_to(staging)<4.):failed("Meet at hunt");return
		if tank:
			if not await walk_to(home,1.8):failed("Approach enemy");return
			await g.send_key_qa(KEY_TAB)
			await g.send_key_qa(KEY_1)
			for i in range(80):
				if hero().hp<=0:break
				if i%10==0:print("Waiting for real enemy damage; HP ",hero().hp)
				await create_timer(.6).timeout
			if hero().hp>0:failed("No actual downed state, HP "+str(hero().hp));return
			print("PASS: prior client Rook downed by actual enemies at ",hero().p)
			if not await wait_for(func():return hero().hp>0.):failed("No rescue received");return
			print("PASS: old client observed authoritative rescue, HP ",hero().hp)
			if not await walk_to(staging+Vector3(0,0,-9),2.):failed("Retreat");return
		else:
			for i in range(100):
				if not friend("Rook").is_empty() and friend("Rook").hp<=0.:break
				await create_timer(.6).timeout
			if friend("Rook").is_empty() or friend("Rook").hp>0.:failed("Friend did not go down");return
			if not await walk_to(friend("Rook").p,1.5):failed("Approach fallen hero");return
			if not await wait_for(func():return t.prompt()=="E   Revive Rook"):failed("Rescue prompt eclipsed by encounter: "+t.prompt());return
			await g.send_key_qa(KEY_E)
			if not await wait_for(func():return not friend("Rook").is_empty() and friend("Rook").hp>0.):failed("Exact E rescue not applied");return
			print("PASS: current client E prompt and reliable 64-bit intent rescued Rook, HP ",friend("Rook").hp)
			if not await walk_to(staging+Vector3(0,0,-9),2.):failed("Retreat");return
		if hero().hp<=0 or hero().p.distance_to(staging+Vector3(0,0,-9))>=4.:failed("Did not safely retreat");return
		if tank:
			if not await walk_to(t.Sim.Herbs.point(Vector2i(-1,0)),1.6):failed("Gather approach");return
			await g.send_key_qa(KEY_E)
			if not await wait_for(func():return t.supplies==[0,1,0]):failed("Acknowledged resin reward");return
	elif phase=="recovery" and tank:
		if not await walk_to(t.Sim.Herbs.point(Vector2i(-1,0)),1.6):failed("Recovery gather approach");return
		await g.send_key_qa(KEY_E)
		if not await wait_for(func():return t.supplies==[0,2,0]):failed("New recovery reward");return
	elif phase=="forward" and tank and t.supplies!=[0,2,0]:
		failed("Forward recovery reward");return
	print("PASS: ",phase," ",name_," exact progression, authority ",build)
	await g.send_key_qa(KEY_ESCAPE)
	if not await wait_for(func():return not t.running):failed("Orderly leave");return
	g.queue_free();await process_frame;quit()
