extends "open_reach_qa.gd"
## Test-server placements skip the long transit legs for screenshots.
## Every tether, reward and restart uses the normal local ENet session.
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
	var ray=t.Sim.RayEvent
	for i in range(2):
		if not g.press_menu_button("Play local realm"): failed("Title");return
		if i==0:
			t.name_entry.text="Aelia"
			t.style_entry.select(1)
		if not g.press_menu_button("Enter Waystation" if i==0 else "Continue local hero"): failed("Enter");return
		if not await wait_for(func():return t.joined and t.player_art.has(t.local_id())): failed("Join");return
		await create_timer(.65).timeout
		if i==0:
			if not await arrive(ray.center(0)+Vector3(-6,0,25),-.33): failed("Bank");return
			var motion:=InputEventMouseMotion.new()
			motion.screen_relative=Vector2(0,-120)
			t.drag=MOUSE_BUTTON_RIGHT
			t.input_event(motion)
			t.drag=0
			if not is_equal_approx(t.pitch,1.35): failed("Low camera");return
			for f in range(6): await process_frame
			if not "Strong" in t.prompt() and not "Fast" in t.prompt(): failed("Current hint");return
			await photo("Riverbank")
			if not await arrive(t.Sim.Dial.SITES[1]+Vector3(0,0,2.5),PI-.31): failed("Bloom");return
			if not "Gather sunweave" in t.prompt(): failed("Rescue hid bloom");return
			await photo("Wildflower")
			if not await arrive(ray.stake(0,0)+Vector3(-.1,0,3.1),-.84): failed("Hook");return
			await photo("FirstCut")
			await g.send_key_qa(KEY_E)
			if not await wait_for(func():return t.frame.ray&1): failed("First cut");return
			if not await arrive(ray.stake(0,1)+Vector3(3.,0,.1),.62): failed("East");return
			await photo("SkyRay")
			await g.send_key_qa(KEY_E)
			if not await wait_for(func():return t.frame.ray&2): failed("Second cut");return
			if not await arrive(ray.stake(0,2)+Vector3(1.4,0,-2.4),PI-.1): failed("North");return
			await photo("FarBank")
			await g.send_key_qa(KEY_E)
			if not await wait_for(func():return hero().aether==ray.REWARD and t.frame.ray&7==7): failed("Reward");return
			await photo("Rescue")
			await create_timer(1.4).timeout
			await photo("LiftOff")
		elif hero().aether!=ray.REWARD:
			failed("Resume");return
		await g.send_key_qa(KEY_ESCAPE)
		if not await wait_for(func():return not t.running and not is_instance_valid(t.local_root)): failed("Exit");return
		await process_frame
	g.queue_free()
	await process_frame
	print("PASS: local realm E cuts, freed sky ray, Aether and restart")
	quit()
