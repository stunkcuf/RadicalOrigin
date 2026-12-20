extends "open_reach_qa.gd"
## Test-server placements skip the long transit legs for screenshots.
## Every pickup, journal and craft uses the normal local ENet session.
func arrive(p:Vector3,angle:=0.)->bool:
	t.local_server.sim.players[t.local_id()].p=p
	t.yaw=angle
	t.pitch=3.
	t.distance=6.3
	if not await wait_for(func():return hero().p.distance_to(p)<.05): return false
	# Placement skips travel, so explicitly allow the real interaction
	# cooldown to expire instead of assuming 12 rendered frames are enough.
	await create_timer(.45).timeout
	for i in range(12): await process_frame
	return true

func run():
	var args:=OS.get_cmdline_user_args()
	if args.size()!=2 or args[0]!="--isolated-local-qa" or FileAccess.file_exists("user://radical_origin_realm_keys.json") or FileAccess.file_exists("user://radical_realm_127_0_0_1_24680.json"):
		failed("Fresh isolated data and output path required");return
	shots=args[1]
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.legacy_saves=true
	g.main_menu()
	t=g.trial
	var dial=t.Sim.Dial
	for i in range(3):
		if not g.press_menu_button("Play local realm"): failed("Title");return
		if i==0:
			t.name_entry.text="Aelia"
			t.style_entry.select(1)
		if not g.press_menu_button("Enter Waystation" if i==0 else "Continue local hero"): failed("Enter");return
		if not await wait_for(func():return t.joined and t.player_art.has(t.local_id())): failed("Join");return
		await create_timer(.65).timeout
		if i==0:
			if not await arrive(dial.SITES[0]+Vector3(-1.6,0,2.6),-.2): failed("River");return
			await photo("Sunweave")
			await g.send_key_qa(KEY_E)
			if not await wait_for(func():return hero().glass==1): failed("First bloom");return
			if not await arrive(dial.DIAL+Vector3(-1.9,0,2.4),-.31): failed("Sundial");return
			await photo("Sundial")
			await g.send_key_qa(KEY_E)
			if not await wait_for(func():return hero().glass==33): failed("Memory");return
			await g.send_key_qa(KEY_J)
			if not t.memory_page or not t.journal_open: failed("Journal");return
			await photo("Promise")
			await g.send_key_qa(KEY_TAB)
			if t.memory_page: failed("Journal switch");return
			await g.send_key_qa(KEY_J)
		elif i==1:
			if hero().glass!=33 or hero().p.distance_to(dial.DIAL)>3.6: failed("Partial resume");return
			if not await walk_to(dial.SITES[4]+Vector3(1,0,1.4),1.25): failed("Walk to bloom");return
			await g.send_key_qa(KEY_E)
			if not await wait_for(func():return dial.ready(hero().glass)): failed("Second bloom");return
			await create_timer(4.8).timeout
			await look_at_site(dial.DIAL,"Homeward")
			if not await arrive(t.Sim.WORKSHOP+Vector3(0,0,2)): failed("Renn");return
			await g.send_key_qa(KEY_E)
			if not t.armory_open: failed("Forge");return
			await photo("Forge")
			await g.send_key_qa(KEY_4)
			if not await wait_for(func():return hero().glass==96): failed("Craft");return
			await photo("Fitted")
			await g.send_key_qa(KEY_ESCAPE)
		else:
			if hero().glass!=96 or not t.player_art[t.local_id()].has_node("Riverstride"): failed("Boot resume");return
			if not await arrive(Vector3(-91,0,-498),.12): failed("Ford");return
			await photo("Riverstride")
		await g.send_key_qa(KEY_ESCAPE)
		if not await wait_for(func():return not t.running and not is_instance_valid(t.local_root)): failed("Exit");return
		await process_frame
	g.queue_free()
	await process_frame
	print("PASS: live local pickup, story panel, partial trail resume, walk to second bloom, Renn forge and equipped restart")
	quit()
