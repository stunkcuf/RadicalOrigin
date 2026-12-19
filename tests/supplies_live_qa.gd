extends "open_reach_qa.gd"
## All inputs and observations are through a disposable TLS client, no access
## to the authority's ledger, runtime or position.
func run():
	var args:=OS.get_cmdline_user_args()
	if args.size() not in [2,3] or args[0]!="--isolated-local-qa" or not OS.get_environment("XDG_DATA_HOME").contains("supplies-client-"):
		failed("Isolated TLS fixture required");return
	var mode:=args[1]
	if mode not in ["new","resume","fallback","forward"]: failed("Invalid isolated phase");return
	var resume:=mode!="new"
	var expected_build:=int(OS.get_environment("REALM_EXPECT_BUILD")) if not OS.get_environment("REALM_EXPECT_BUILD").is_empty() else 3019
	if args.size()==3: shots=args[2]
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	t=g.trial
	t.entry_path="user://test.server"
	t.hosted_origin="wss://localhost:24781"
	if not g.press_menu_button("Start Game") or not is_instance_valid(t.pass_field): failed("TLS sign in");return
	t.pass_field.text=FileAccess.get_file_as_string("user://test.pass").strip_edges()
	if not g.press_menu_button("Sign in"): failed("Admission");return
	if resume:
		if not await wait_for(func():return not t.running and not t.selected_hero.is_empty()): failed("Select: "+str(g.find_children("*","Label",true,false).map(func(label):return label.text)));return
		if t.selected_hero.name!="Aster": failed("Resume identity");return
	else:
		if not await wait_for(func():return not t.running and is_instance_valid(t.name_entry)): failed("Create");return
		t.name_entry.text="Aster"
		t.race_entry.select(4)
		t.style_entry.select(1)
	if not g.press_menu_button("Enter Eldryth"): failed("Enter");return
	if not await wait_for(func():return t.joined and t.realm_build==(3018 if mode=="fallback" else expected_build) and (mode=="fallback" or t.supplies.size()==3)): failed("Realm supply feature");return
	if mode=="fallback":
		await create_timer(.6).timeout
		if not t.supplies.is_empty() or hero().name!="Aster" or hero().commission_active: failed("Fallback compatibility");return
		if not await walk_to(t.Sim.STEWARD,1.8): failed("Rollback steward");return
		await g.send_key_qa(KEY_E)
		if not await wait_for(func():return hero().commission_active): failed("Rollback accept");return
		if not await walk_to(t.Sim.LUMEN_NODES[0],1.8): failed("Rollback ore");return
		await g.send_key_qa(KEY_E)
		if not await wait_for(func():return hero().ore==1): failed("Rollback gather");return
		t.send_action(t.Sim.Supplies.BREW)
		t.send_action(t.Sim.Supplies.DRINK)
		await create_timer(.6).timeout
		if not t.supplies.is_empty() or hero().ore!=1: failed("Fallback unsupported intent");return
		await g.send_key_qa(KEY_I)
		await photo("Rollback")
		await g.send_key_qa(KEY_ESCAPE)
		print("PASS: fallback 3018 accepted a real commission and gathered ore; new supply actions unavailable")
	elif resume:
		if t.supplies!=[0,0,1] or hero().name!="Aster" or hero().commission_active!=(mode=="forward") or hero().ore!=int(mode=="forward"): failed("Recovered inventory");return
		print("PASS: same TLS character and crafted tonic after native supervised cold restart")
		await g.send_key_qa(KEY_I)
		await photo("Restored")
		await g.send_key_qa(KEY_ESCAPE)
		var home:Vector3=t.Sim.HUNTS[0]
		if not await walk_to(home,5.): failed("Find combat");return
		if not await wait_for(func():return hero().hp<hero().max_hp and hero().hp>0): failed("Natural combat damage");return
		var before:float=hero().hp
		await g.send_key_qa(KEY_5)
		if not await wait_for(func():return t.supplies[2]==0 and hero().heal>0 and hero().hp>before): failed("Tonic input");return
		print("PASS: combat damage, key 5 consumed tonic and restored HP under authority")
		await photo("Consumed")
	else:
		for c in [Vector2i(0,0),Vector2i(-1,0),Vector2i(-1,-1)]:
			var p:Vector3=t.Sim.Herbs.point(c)
			if not await walk_to(p,1.8): failed("Walk");return
			var k:int=t.Sim.Herbs.kind(c)
			var old:int=t.supplies[k]
			await g.send_key_qa(KEY_E)
			if not await wait_for(func():return t.supplies[k]==old+1): failed("Durable gather");return
		if not await walk_to(t.Sim.WORKSHOP,1.8): failed("Forge");return
		await g.send_key_qa(KEY_I)
		t.try_brew()
		if not await wait_for(func():return t.supplies==[0,0,1]): failed("Durable brew");return
		await g.send_key_qa(KEY_ESCAPE)
		print("PASS: new TLS character gathered three nodes and brewed one tonic through checkpoint")
	await g.send_key_qa(KEY_ESCAPE)
	if not await wait_for(func():return not t.running): failed("Exit");return
	await create_timer(.5).timeout
	g.queue_free()
	await create_timer(.5).timeout
	quit()
