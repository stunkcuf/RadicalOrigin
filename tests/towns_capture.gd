extends "open_reach_qa.gd"
## Stage server positions to inspect the approach, then use E and reconnect.
func arrive(p:Vector3,angle:=0.)->bool:
	t.local_server.sim.players[t.local_id()].p=p
	t.yaw=angle
	t.pitch=2.4
	t.distance=9.7
	if not await wait_for(func():return hero().p.distance_to(p)<.05): return false
	for i in range(9): await process_frame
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
	var land=t.Sim.Land
	var town:Vector3=land.SITES[1]
	for turn in range(2):
		if not g.press_menu_button("Play local realm"): failed("Title");return
		if turn==0:
			t.name_entry.text="Aelia"
			t.race_entry.select(4)
			t.style_entry.select(2)
		if not g.press_menu_button("Enter Waystation" if turn==0 else "Continue local hero"): failed("Entry");return
		if not await wait_for(func():return t.joined and t.player_art.has(t.local_id())): failed("Join");return
		if turn==0:
			if not await arrive(Vector3(-96,0,-915)): failed("Open country");return
			if t.frame.get("towns",0)!=0: failed("Early discovery");return
			await photo("OnTheTrail")
			if not await arrive(town+Vector3(0,0,102)): failed("Approach");return
			if t.frame.get("towns",0)!=0: failed("Early discovery");return
			await photo("Lanterns")
			if not await arrive(town+Vector3(0,0,68)): failed("Town");return
			if not await wait_for(func():return t.frame.get("towns",0)==2): failed("Town fog");return
			await photo("GaiasCrown")
			t.local_server.sim.players[t.local_id()].hp=47
			if not await arrive(town+land.Sites.REST): failed("Hearth");return
			if not "Rest at" in t.prompt(): failed("Rest hint");return
			await photo("Hearth")
			await g.send_key_qa(KEY_E)
			if not await wait_for(func():return hero().hp==hero().max_hp): failed("Rest");return
		else:
			if not await wait_for(func():return t.frame.get("towns",0)==2): failed("Lost map");return
			if hero().p.distance_to(town+land.Sites.REST)>.1 or hero().hp!=hero().max_hp: failed("Lost campsite");return
		await g.send_key_qa(KEY_ESCAPE)
		if not await wait_for(func():return not t.running and not is_instance_valid(t.local_root)): failed("Exit");return
		await process_frame
	g.queue_free()
	for i in range(4): await process_frame
	print("PASS: distant settlement, personal fog, rest and restart")
	quit()
