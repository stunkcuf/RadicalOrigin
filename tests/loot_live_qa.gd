extends "open_reach_qa.gd"
## Exact native certificate-verified authority and exported pack. No server
## process state or credentials besides the isolated client test pass/CA.
func run():
	var args:=OS.get_cmdline_user_args()
	if args.size()!=2 or args[0]!="--isolated-local-qa" or not OS.get_environment("XDG_DATA_HOME").contains("loot-client-"):
		failed("Isolated TLS fixture required");return
	var mode:=args[1]
	if mode not in ["new","rollback","forward"]: failed("Invalid phase");return
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	t=g.trial
	t.entry_path="user://test.server"
	t.hosted_origin="wss://localhost:24781"
	if not g.press_menu_button("Start Game") or not is_instance_valid(t.pass_field): failed("TLS sign in");return
	t.pass_field.text=FileAccess.get_file_as_string("user://test.pass").strip_edges()
	if not g.press_menu_button("Sign in"): failed("Admission");return
	if mode=="new":
		if not await wait_for(func():return not t.running and is_instance_valid(t.name_entry)): failed("Create");return
		t.name_entry.text="Aster"
		t.race_entry.select(4)
		t.style_entry.select(1)
	else:
		if not await wait_for(func():return not t.running and not t.selected_hero.is_empty()): failed("Select returning hero");return
		if t.selected_hero.name!="Aster": failed("Identity");return
	if not g.press_menu_button("Enter Eldryth"): failed("Enter");return
	if not await wait_for(func():return t.joined and t.supplies.size()==3 and t.realm_build==(3019 if mode=="rollback" else preload("res://release_info.gd").BUILD)): failed("Build or join");return
	if preload("res://release_info.gd").BUILD>=3028:
		if not await wait_for(func():return is_instance_valid(t.coast_root)):failed("World art");return
		var modern:=mode!="rollback"
		if t.modern_crossings()!=modern or t.coast_root.get_node("ReedlightBridge").visible!=modern or t.coast_root.get_node("TrailWaymark11").visible!=modern or not t.coast_root.get_node("BellstoneBridge").visible:failed("Authority-aware crossings");return
		var crossing:Vector3=t.Sim.Land.Wild.Bridge.centre(1)
		if (t.realm_height(crossing)>1.)!=modern:failed("Authority-aware height");return
		print("PASS: real authority build ",t.realm_build," selected matching bridge art, trail signs and player height")
	if mode=="new":
		var home:Vector3=t.Sim.HUNTS[0]
		if not await walk_to(home,5.5): failed("Hunt approach");return
		if not await wait_for(func():return t.frame.foes.values().any(func(e):return e.profile.id=="forest" and e.p.distance_to(home)<12.)): failed("Forest spawn");return
		await g.send_key_qa(KEY_TAB)
		for j in range(125):
			if hero().aether==1 and t.near_loot.size()==1: break
			if hero().hp<=0: failed("Hunt defeated player");return
			if hero().hp<65: t.input_event(g.qa_key(KEY_3))
			t.input_event(g.qa_key(KEY_2))
			t.input_event(g.qa_key(KEY_1))
			await create_timer(.24).timeout
		if hero().aether!=1 or t.near_loot.size()!=1 or t.supplies!=[0,0,0]: failed("Personal salvage not awarded");return
		var at:Vector3=t.near_loot.values()[0].p
		if not await walk_to(at,1.8): failed("Loot approach");return
		await g.send_key_qa(KEY_E)
		if not await wait_for(func():return t.supplies==[0,1,0] and t.near_loot.is_empty()): failed("Pickup");return
		print("PASS: native candidate real combat created personal drop; E committed resin, not auto-looted")
	else:
		if t.supplies!=[0,1,0] or hero().name!="Aster" or hero().aether!=1 or not t.near_loot.is_empty(): failed("Rollback identity or loot");return
		if mode=="rollback":
			# The new client inventory is still useful on the deployed predecessor.
			await g.send_key_qa(KEY_I)
			var bag=t.hud.bag
			var rows:Array=bag.listed(hero(),t.frame.story,t.field_mask>=0,t.supplies,1)
			if rows.size()!=1 or rows[0].id!="sunresin" or not t.near_loot.is_empty(): failed("Backward-compatible material view");return
			await g.send_key_qa(KEY_ESCAPE)
			if not await walk_to(t.Sim.STEWARD,1.8): failed("Steward");return
			await g.send_key_qa(KEY_E)
			if not await wait_for(func():return hero().commission_active): failed("Legacy commission");return
			print("PASS: unchanged 3019 native recovered salvaged resin and accepted a commission")
		elif not hero().commission_active: failed("Forward retained commission");return
		else: print("PASS: Candidate cold forward recovered same hero, resin, Aether and older-server commission")
	await g.send_key_qa(KEY_ESCAPE)
	if not await wait_for(func():return not t.running): failed("Exit");return
	await create_timer(.5).timeout
	g.queue_free()
	await create_timer(.5).timeout
	quit()
