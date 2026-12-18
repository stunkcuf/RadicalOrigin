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
	if not await walk_to(Vector3(-40,0,13)) or not await walk_to(Vector3(-97,0,42)): failed("Ridge");return
	await look_at_site(Vector3(-144,0,46),"ridge")
	if not await walk_to(Vector3(-123,0,77)): failed("Bay");return
	await look_at_site(Vector3(-143,0,47),"islands")
	if not await walk_to(Vector3(-133,0,62)): failed("Flats");return
	await look_at_site(Vector3(-144,0,45),"falls")
	if not await walk_to(Vector3(-140,0,34)): failed("Road");return
	await look_at_site(t.Sim.PASSES[1],"rim")
	if not await walk_to(t.Sim.PASSES[1]) or hero().routes!=1: failed("Discovery");return
	await g.send_key_qa(KEY_M)
	await photo("atlas")
	await g.send_key_qa(KEY_M)
	if not await cross_shore(): failed("Walk-through");return
	await look_at_site(Vector3(-143,0,46),"return")
	await g.send_key_qa(KEY_ESCAPE)
	if not await wait_for(func():return not t.running and not is_instance_valid(t.local_root)): failed("Exit");return
	g.queue_free()
	await process_frame
	await process_frame
	print("PASS: entered from title, followed shoreline, discovered west crossing and returned on foot")
	quit()
