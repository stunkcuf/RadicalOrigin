extends "open_reach_qa.gd"

func run():
	var args:=OS.get_cmdline_user_args()
	if args.size()!=2 or args[0]!="--isolated-local-qa" or FileAccess.file_exists("user://radical_origin_realm_keys.json") or FileAccess.file_exists("user://radical_realm_127_0_0_1_24680.json"):
		failed("Fresh isolated data and an output directory required");return
	shots=args[1]
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.legacy_saves=true
	g.main_menu()
	t=g.trial
	if not g.press_menu_button("Play local realm"): failed("Title");return
	t.name_entry.text="Aelia"
	t.style_entry.select(1)
	if not g.press_menu_button("Enter Waystation"): failed("Entry");return
	if not await wait_for(func():return t.joined and t.player_art.has(t.local_id())): failed("Join");return
	await create_timer(.62).timeout
	await g.send_key_qa(KEY_M)
	await photo("first-map")
	await g.send_key_qa(KEY_M)
	if not await walk_to(Vector3(4,0,39),2.): failed("Approach");return
	await look_at_site(t.Sim.HUNTS[2],"cinder")
	for p in [Vector3(-15,0,39),Vector3(-15,0,77),t.Sim.PASSES[3]]:
		if not await walk_to(p,2.1): failed("Detour");return
	if hero().hp!=hero().max_hp or not t.Sim.discovered(hero(),3): failed("Detour damage or route");return
	await g.send_key_qa(KEY_M)
	await photo("road-map")
	await g.send_key_qa(KEY_M)
	await g.send_key_qa(KEY_ESCAPE)
	if not await wait_for(func():return not t.running and not is_instance_valid(t.local_root)): failed("Exit");return
	g.queue_free()
	await process_frame
	await process_frame
	print("PASS: approached the elite and walked around it, charted the route unharmed")
	quit()
