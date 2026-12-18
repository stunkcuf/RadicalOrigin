extends "open_reach_qa.gd"
## Position the test server's hero at viewpoints for art review, then walk
## through Bellstone Ford via the client and resume using the same local key.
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
	var saved:=Vector3.ZERO
	for i in range(2):
		if not g.press_menu_button("Play local realm"): failed("Title");return
		if i==0:
			t.name_entry.text="Aelia"
			t.style_entry.select(1)
		if not g.press_menu_button("Enter Waystation" if i==0 else "Continue local hero"): failed("Enter");return
		if not await wait_for(func():return t.joined and t.player_art.has(t.local_id())): failed("Join");return
		await create_timer(.6).timeout
		if i==0:
			var river=t.Sim.Land.Wild.River
			for shot in [["Sundial",0.,-501.,0.,3.],["Vale",11.,-432.,.06,5.],["Sunvale",24.,-485.,.45,4.],["Upstream",6990.,river.bed(6990.)+58.,-.61,4.],["Bellstone",-96.,river.bed(-96.)+33.,0.,3.6]]:
				var p:=Vector3(shot[1],0,shot[2])
				t.local_server.sim.players[t.local_id()].p=p
				t.yaw=shot[3]
				t.pitch=shot[4]
				t.distance=10.
				if not await wait_for(func():return hero().p.distance_to(p)<.1): failed("Replication");return
				for frame_n in range(13): await process_frame
				await photo(shot[0])
			if not await walk_to(Vector3(-96.,0,river.bed(-96.)-38.)): failed("Ford");return
			saved=hero().p
			await look_at_site(Vector3(0,0,-569),"FarBank")
		else:
			if hero().p.distance_to(saved)>.3: failed("Resume "+str(hero().p)+" vs "+str(saved));return
			await look_at_site(Vector3(-96,0,-495),"Resumed")
		await g.send_key_qa(KEY_ESCAPE)
		if not await wait_for(func():return not t.running and not is_instance_valid(t.local_root)): failed("Exit");return
		await process_frame
	g.queue_free()
	await process_frame
	print("PASS: rendered realm, walked through Bellstone, shut down and resumed on the far bank")
	quit()
