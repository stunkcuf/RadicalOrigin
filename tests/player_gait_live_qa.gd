extends "open_reach_qa.gd"
## Exercise actual client input, host snapshots, interpolation, gait, and resume.
func run():
	var args:=OS.get_cmdline_user_args()
	if args.is_empty() or args[0]!="--isolated-local-qa" or not OS.get_environment("XDG_DATA_HOME").contains("gait-live-qa-") or FileAccess.file_exists("user://radical_origin_realm_keys.json"):
		failed("Fresh isolated local realm required");return
	if args.size()==2: shots=args[1]
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.legacy_saves=true
	g.main_menu()
	t=g.trial
	if not g.press_menu_button("Play local realm"): failed("Local launch");return
	t.name_entry.text="Walker"
	t.race_entry.select(0)
	t.style_entry.select(2)
	if not g.press_menu_button("Enter Waystation"): failed("Enter");return
	if not await wait_for(func():return t.joined and t.player_art.has(t.local_id()) and t.player_art[t.local_id()].has_meta("walk_phase")): failed("No actual rendered player gait");return
	var n:Node3D=t.player_art[t.local_id()]
	var start:Vector3=hero().p
	var initial:=hero().duplicate(true)
	var world:Vector3=n.position
	t.yaw=0.
	key(KEY_W,true)
	var observed:=false
	var phases:=[]
	for i in range(12):
		await create_timer(.10).timeout
		phases.append(n.get_meta("walk_phase"))
		if n.get_meta("walk_weight")>.90: observed=true
	key(KEY_W,false)
	await create_timer(.8).timeout
	if not observed or phases[0]==phases.back() or start.distance_to(hero().p)<3. or world.distance_to(n.position)<3. or n.get_meta("walk_weight")>.08:
		failed("Actual client walk/stop failed: moved %.2f, visual %.2f weight %.3f"%[start.distance_to(hero().p),world.distance_to(n.position),n.get_meta("walk_weight")]);return
	var stop_phase:float=n.get_meta("walk_phase")
	await create_timer(.3).timeout
	if not is_equal_approx(float(n.get_meta("walk_phase")),stop_phase):
		failed("Idle gait advanced without travel");return
	var from:Vector3=hero().p
	key(KEY_D,true)
	await create_timer(.9).timeout
	key(KEY_D,false)
	await create_timer(.8).timeout
	if from.distance_to(hero().p)<2. or n.get_meta("walk_weight")>.08 or hero().hp!=initial.hp or hero().aether!=initial.aether:
		failed("Direction change or server state");return
	await g.send_key_qa(KEY_I)
	if not t.armory_open or not is_instance_valid(t.hud.bag.model): failed("Inventory after walk");return
	await photo("WalkerInventory")
	await g.send_key_qa(KEY_ESCAPE)
	await g.send_key_qa(KEY_ESCAPE)
	if not await wait_for(func():return not t.running): failed("Exit");return
	await create_timer(.65).timeout
	if not g.press_menu_button("Play local realm") or not g.press_menu_button("Continue local hero"): failed("Resume");return
	if not await wait_for(func():return t.joined and hero().name=="Walker" and t.player_art.has(t.local_id())): failed("Resume identity");return
	if hero().hp!=initial.hp or hero().aether!=initial.aether: failed("Resume progress");return
	print("PASS: actual local authority input/interpolated actor walked forward and sideways, independent gait phase advanced with displayed travel, idle settled, no combat/progression change, inventory and same identity resumed")
	await g.send_key_qa(KEY_ESCAPE)
	if not await wait_for(func():return not t.running): failed("Leave realm");return
	g.queue_free()
	await process_frame
	quit()
