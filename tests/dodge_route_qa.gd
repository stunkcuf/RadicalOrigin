extends "open_reach_qa.gd"
# Stage a nearby patrol in an isolated local authority. The attack, damage
# geometry, warning, input and movement use the normal game loop.
func run():
	var args:=OS.get_cmdline_user_args()
	if not "--isolated-local-qa" in args or not OS.get_environment("XDG_DATA_HOME").contains("route-test-"):
		failed("Isolated home required");return
	if args.size()>1: shots=args[1]
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	t=g.trial
	g.legacy_saves=true
	g.main_menu()
	if not g.press_menu_button("Play local realm"): failed("Local realm");return
	t.name_entry.text="Oryn"
	t.race_entry.select(4)
	t.style_entry.select(1)
	if not g.press_menu_button("Enter Waystation"): failed("Enter");return
	if not await wait_for(func():return t.joined and t.frame.has("story") and t.player_art.has(t.local_id())): failed("Spawn");return

	var home:Vector3=t.Sim.Story.home(0,0)
	t.local_server.sim.players[t.local_id()].p=home+Vector3(0,0,4)
	t.pitch=4.3
	t.distance=7.2
	t.yaw=.34
	if not await wait_for(func():return not t.danger.is_empty() and t.danger.seconds>.48 and t.danger.direction>=0): failed("No warning");return
	var cue:Dictionary=t.danger
	if not is_instance_valid(t.vane) or not t.vane.visible: failed("No chevrons");return
	if not shots.is_empty():
		await RenderingServer.frame_post_draw
		if root.get_texture().get_image().save_png(shots.path_join("TidalRake.png"))!=OK: failed("Capture");return
		# Wait for another cast after slower software capture.
		await create_timer(1.).timeout
		if not await wait_for(func():return not t.danger.is_empty() and t.danger.seconds>.55 and t.danger.direction>=0): failed("Repeat warning");return
		cue=t.danger
	var hp:float=hero().hp
	var origin:Vector3=hero().p
	var input:Array=[[KEY_W],[KEY_W,KEY_D],[KEY_D],[KEY_S,KEY_D],[KEY_S],[KEY_S,KEY_A],[KEY_A],[KEY_W,KEY_A]][cue.direction]
	for code in input: key(code,true)
	await create_timer(.09).timeout
	t.input_event(g.qa_key(KEY_SHIFT))
	await create_timer(.1).timeout
	for code in input: key(code,false)
	await create_timer(.85).timeout
	if hero().hp!=hp or hero().p.distance_to(origin)<3.6 or hero().dodge<=0 or t.vane.visible: failed("Dodge did not clear the attack");return
	print("PASS: displayed escape direction, physical movement and Shift, health retained, warning cleared")
	await g.send_key_qa(KEY_ESCAPE)
	if not await wait_for(func():return not t.running): failed("Exit");return
	g.queue_free()
	for i in range(12): await process_frame
	quit()
