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
	# Approach through open country, beyond the roaming guardians.
	for target in [Vector3(36,0,15),Vector3(107,0,14),t.Sim.Land.START]:
		if not await walk_to(target,2.1): failed("Overlook");return
	t.yaw=-2.37
	t.pitch=4.2
	t.distance=9.5
	await create_timer(.7).timeout
	await photo("realm-overlook")
	await g.send_key_qa(KEY_M)
	if not t.map_open or not t.World.Survey.known(t.frame.chart,t.Sim.Land.START): failed("Personal map missing");return
	await photo("charted")
	await g.send_key_qa(KEY_TAB)
	if not t.continent_map: failed("World zoom");return
	await photo("continent")
	await g.send_key_qa(KEY_M)
	await g.send_key_qa(KEY_ESCAPE)
	if not await wait_for(func():return not t.running and not is_instance_valid(t.local_root)): failed("Exit");return
	g.queue_free()
	await process_frame
	await process_frame
	print("PASS: walked from Waystation to campaign overlook, found it on the personal map and exited")
	quit()
