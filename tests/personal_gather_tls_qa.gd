extends "open_reach_qa.gd"
func marker(name_:String)->bool:
	return FileAccess.file_exists(OS.get_environment("RO_QA_SYNC").path_join(name_))
func mark(name_:String):
	var f:=FileAccess.open(OS.get_environment("RO_QA_SYNC").path_join(name_),FileAccess.WRITE)
	f.store_string("ok")
func gather(c:Vector2i,expected:Array)->bool:
	if not await walk_to(t.Sim.Herbs.point(c),1.6):return false
	if not await wait_for(func():return t.near_herbs.has(c) and not t.near_herbs[c]):return false
	await g.send_key_qa(KEY_E)
	return await wait_for(func():return t.supplies==expected and t.near_herbs.get(c,false))
func run():
	var args:=OS.get_cmdline_user_args()
	if args.size()!=4 or args[0]!="--isolated-local-qa" or not OS.get_environment("XDG_DATA_HOME").contains("personal-gather-tls-client-"):failed("Isolated TLS QA required");return
	var mode:=args[1];var name_:String=args[2];var build:=int(args[3]);var tank:=name_=="Rook"
	g=load("res://main.tscn").instantiate();root.add_child(g);t=g.trial
	t.entry_path="user://test.server";t.hosted_origin="wss://localhost:24781"
	if not g.press_menu_button("Start Game") or not is_instance_valid(t.pass_field):failed("TLS sign in");return
	t.pass_field.text=FileAccess.get_file_as_string("user://test.pass").strip_edges()
	if not g.press_menu_button("Sign in"):failed("Admission");return
	if not await wait_for(func():return not t.running and not t.selected_hero.is_empty()) or t.selected_hero.name!=name_:failed("Select existing hero");return
	if not g.press_menu_button("Enter Eldryth"):failed("Enter");return
	if not await wait_for(func():return t.joined and t.realm_build==build and t.supplies.size()==3 and hero().has("armor") and hero().has("weapon_choice")):failed("Progression");return
	await create_timer(1.3).timeout
	if hero().armor!=([3,1] if tank else [2,2]) or hero().weapon_choice!=([3,1] if tank else [2,2]) or hero().commissions!=2:failed("Identity gear");return
	if mode=="gather":
		var c:=Vector2i(0,0)
		if t.supplies!=[0,0,0] or not await walk_to(t.Sim.Herbs.point(c),1.6):failed("Walk to shared gathering point");return
		mark("at-"+name_)
		if not await wait_for(func():return marker("at-"+("Aster" if tank else "Rook")) and t.frame.players.values().any(func(p):return p.name!=name_ and p.p.distance_to(t.Sim.Herbs.point(c))<5.)):failed("Friend not at same node");return
		if not tank and not await wait_for(func():return marker("first-harvest")):failed("First claim");return
		if not await gather(c,[1,0,0]):failed("Each independently gathers same node");return
		if tank:mark("first-harvest")
		await create_timer(.9).timeout
		await g.send_key_qa(KEY_E)
		await create_timer(.6).timeout
		if t.supplies!=[1,0,0]:failed("Repeat claim awarded");return
		mark("repeat-"+name_)
		if not await wait_for(func():return marker("repeat-"+("Aster" if tank else "Rook"))):failed("Companion claim");return
		if not await gather(Vector2i(-1,0),[1,1,0]) or not await gather(Vector2i(-1,-1),[2,1,0]):failed("Both gather independent recipe");return
		# Follow the west side of the outpost rather than cross central solid props.
		if not await walk_to(t.Sim.Herbs.point(Vector2i(-1,0)),1.6):failed("Return along west route");return
		if not await walk_to(t.Sim.WORKSHOP,1.6):failed("Workshop");return
		await g.send_key_qa(KEY_I)
		t.try_brew()
		if not await wait_for(func():return t.supplies==[0,0,1]):failed("Brew recipe");return
		print("PASS: ",name_," same three nodes, repeat denied, brewed tonic, client ",preload("res://release_info.gd").BUILD)
	elif mode=="prior":
		if t.supplies!=[0,0,0]:failed("Prior state");return
	elif mode=="recover":
		if t.supplies!=[0,0,1] or not await gather(Vector2i(-1,0) if tank else Vector2i(0,-1),[0,1,1]):failed("Recovery gathers new acknowledged reward");return
	else:
		if t.supplies!=([0,1,1] if mode=="forward" else [0,0,1]):failed("Acknowledged stock lost");return
	print("PASS: ",mode," realm ",build,", same ",name_," stock ",t.supplies)
	await g.send_key_qa(KEY_ESCAPE)
	if t.running:await g.send_key_qa(KEY_ESCAPE)
	if not await wait_for(func():return not t.running):failed("Exit");return
	await create_timer(.5).timeout
	g.queue_free();await process_frame;quit()
