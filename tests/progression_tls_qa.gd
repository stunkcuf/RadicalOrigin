extends "open_reach_qa.gd"
func run():
	var args:=OS.get_cmdline_user_args()
	if args.size()!=3 or args[0]!="--isolated-local-qa" or not OS.get_environment("XDG_DATA_HOME").contains("progression-client-"): failed("Isolated TLS QA required");return
	var mode:=args[1]
	var name_:String=args[2]
	var creating:=mode=="old"
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	t=g.trial
	t.entry_path="user://test.server"
	t.hosted_origin="wss://localhost:24781"
	if not g.press_menu_button("Start Game") or not is_instance_valid(t.pass_field): failed("TLS sign in");return
	t.pass_field.text=FileAccess.get_file_as_string("user://test.pass").strip_edges()
	if not g.press_menu_button("Sign in"): failed("Admission");return
	if creating:
		if not await wait_for(func():return not t.running and is_instance_valid(t.name_entry)): failed("Create");return
		t.name_entry.text=name_
		t.race_entry.select(4 if name_=="Aster" else 2)
		t.style_entry.select(1 if name_=="Aster" else 0)
	else:
		if not await wait_for(func():return not t.running and not t.selected_hero.is_empty()): failed("Select");return
		if t.selected_hero.name!=name_: failed("Identity");return
	if not g.press_menu_button("Enter Eldryth"): failed("Enter");return
	if not await wait_for(func():return t.joined and t.realm_build==(3019 if creating else 3040) and t.supplies.size()==3 and (creating or t.advancement.size()==4)): failed("Realm feature");return
	await create_timer(.65).timeout
	if creating:
		if not t.advancement.is_empty(): failed("Old host fabricated progression");return
		await g.send_key_qa(KEY_K)
		if not t.skill_view or not t.armory_open: failed("Capability screen");return
		await g.send_key_qa(KEY_1)
		if not t.advancement.is_empty(): failed("Old host trained");return
		await g.send_key_qa(KEY_ESCAPE)
		# Gather a supply with actual movement before migration.
		var c:=Vector2i(0,0) if name_=="Aster" else Vector2i(-1,-1)
		if not await walk_to(t.Sim.Herbs.point(c),1.8): failed("Legacy supply walk");return
		var k:int=t.Sim.Herbs.kind(c)
		await g.send_key_qa(KEY_E)
		if not await wait_for(func():return t.supplies[k]==1): failed("Legacy supply");return
		print("PASS: 3040 client on actual 3019 TLS host, no fabricated XP, existing supply gameplay for ",name_)
	elif mode=="earn":
		if t.advancement!=[0,0,0,0] or t.supplies[0]!=1: failed("Migration baseline");return
		for i in range(2):
			await create_timer(.65).timeout
			if not await walk_to(t.Sim.STEWARD): failed("Steward");return
			await g.send_key_qa(KEY_E)
			if not await wait_for(func():return hero().commission_active): failed("Accept");return
			for j in range(3):
				if not await walk_to(t.Sim.LUMEN_NODES[j]): failed("Ore walk");return
				await g.send_key_qa(KEY_E)
				if not await wait_for(func():return hero().ore==j+1): failed("Gather");return
			if not await walk_to(t.Sim.WORKSHOP): failed("Forge");return
			await g.send_key_qa(KEY_E)
			if not await wait_for(func():return hero().seal==1 and int(t.advancement[0])==i*65+15): failed("Craft XP");return
			if t.armory_open: await g.send_key_qa(KEY_ESCAPE)
			if not await walk_to(t.Sim.STEWARD): failed("Return");return
			await g.send_key_qa(KEY_E)
			if not await wait_for(func():return hero().commissions==i+1 and int(t.advancement[0])==(i+1)*65): failed("Delivery XP");return
		await g.send_key_qa(KEY_K)
		await g.send_key_qa(KEY_1)
		if not await wait_for(func():return t.advancement==[130,1,0,0]): failed("Train");return
		await g.send_key_qa(KEY_ESCAPE)
		print("PASS: actual TLS commission, harvest, craft, level 2 and durable weapon rank")
	else:
		if t.advancement!=([130,1,0,0] if name_=="Aster" else [0,0,0,0]) or t.supplies[0]!=1 or hero().commissions!=(2 if name_=="Aster" else 0): failed("Cold restoration/isolation");return
		print("PASS: restored ",name_," private advancement and old supplies after supervised cold restart")
	await g.send_key_qa(KEY_ESCAPE)
	if not await wait_for(func():return not t.running): failed("Exit");return
	await create_timer(.5).timeout
	g.queue_free()
	await process_frame
	quit()
