extends "open_reach_qa.gd"
## Actual input and rendering in a disposable local session. Only the long
## approach is staged; spawn, enemy actions, damage and retreat are live.
func run():
	var args:=OS.get_cmdline_user_args()
	if not "--isolated-local-qa" in args or FileAccess.file_exists("user://radical_origin_realm_keys.json"): failed("Fresh isolated QA required");return
	if args.size()==2: shots=args[1]
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.legacy_saves=true
	g.main_menu()
	t=g.trial
	if not g.press_menu_button("Play local realm"): failed("Title");return
	t.name_entry.text="Aster"
	t.race_entry.select(2)
	t.style_entry.select(2)
	if not g.press_menu_button("Enter Waystation"): failed("Creation");return
	if not await wait_for(func():return t.joined and t.realm_build>=t.Sim.Target.BUILD and t.frame.has("story")): failed("Admission");return
	var sim=t.local_server.sim.zones[0]
	var named:Array=t.Sim.HUNTS+t.Sim.WildEncounters.HOMES+t.Sim.WildEncounters.PATROL_HOMES
	var origin:=Vector3(-1042.83,0,-1665.92)
	var town:Vector3=t.Sim.Land.SITES[1]+t.Sim.Land.Sites.REST
	var habitat:Dictionary={}
	for i in range(1,40):
		var at:=origin.lerp(town,float(i)/40.)
		for cell in t.Sim.Ecology.candidates(at,named):
			var home:Vector3=t.Sim.Ecology.home(cell)
			if t.Sim.Land.Wild.raw_surface(home+Vector3(0,0,12.))>.8 and t.Sim.Land.Wild.raw_surface(home+Vector3(0,0,24.))>.8:
				habitat={ "cell":cell, "home":home }
				break
		if not habitat.is_empty(): break
	if habitat.is_empty(): failed("Missing traversable habitat");return
	var home:Vector3=habitat.home
	sim.players[t.local_id()].p=home+Vector3(0,0,16.)
	if not await wait_for(func():return hero().p.distance_to(home+Vector3(0,0,16.))<.4 and sim.foes.values().any(func(e):return e.get("wildlife")==habitat.cell)): failed("Ambient spawn");return
	var enemy:int=-1
	for e in sim.foes.values():
		if e.get("wildlife")==habitat.cell: enemy=e.id
	if enemy<0 or not await wait_for(func():return t.frame.foes.has(enemy) and t.foe_art.has(enemy)): failed("Ambient replication");return
	var initial:float=t.frame.foes[enemy].hp
	var diff:Vector3=t.frame.foes[enemy].p-hero().p
	t.yaw=atan2(-diff.x,-diff.z)-.31
	t.pitch=6.
	t.distance=8.5
	await create_timer(.65).timeout
	await g.send_key_qa(KEY_TAB)
	if t.target_id!=enemy: failed("Tab target");return
	await photo("TargetApproach")
	var click:=InputEventMouseButton.new()
	click.button_index=MOUSE_BUTTON_LEFT
	click.pressed=true
	var n:Node3D=t.foe_art[enemy]
	click.position=g.cam.unproject_position(n.to_global(Vector3.UP*float(t.frame.foes[enemy].profile.plate)*.55))
	await g.send_key_qa(KEY_X)
	t.input_event(click)
	if t.target_id!=enemy: failed("Mouse target");return
	await g.send_key_qa(KEY_1)
	await create_timer(.35).timeout
	if t.frame.foes[enemy].hp!=initial: failed("Range must be enforced");return
	if not await walk_to(t.frame.foes[enemy].p,2.6): failed("Approach");return
	# The second click is an explicit attack request, still subject to the
	# authority's selected ID, range and cooldown validation.
	n=t.foe_art[enemy]
	click.position=g.cam.unproject_position(n.to_global(Vector3.UP*float(t.frame.foes[enemy].profile.plate)*.55))
	click.double_click=true
	t.input_event(click)
	await create_timer(.35).timeout
	if t.frame.foes[enemy].hp>=initial: failed("Double-click selected attack");return
	for i in range(8):
		if t.frame.foes[enemy].hp<initial: break
		await g.send_key_qa(KEY_1)
		await create_timer(.20).timeout
	if not t.frame.foes.has(enemy) or t.frame.foes[enemy].hp>=initial: failed("Selected foe must take damage");return
	t.yaw=atan2(-(t.frame.foes[enemy].p-hero().p).x,-(t.frame.foes[enemy].p-hero().p).z)-.48
	await create_timer(.16).timeout
	await photo("TargetCombat")
	var remaining:float=t.frame.foes[enemy].hp
	await g.send_key_qa(KEY_X)
	if t.target_id!=0: failed("Clear lock");return
	print("PASS: Tab, direct click, range rejection, normal movement, actual selected skill damage ",initial," -> ",remaining,", cleared lock")
	await g.send_key_qa(KEY_ESCAPE)
	if not await wait_for(func():return not t.running): failed("Exit");return
	quit()
