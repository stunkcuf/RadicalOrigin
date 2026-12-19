extends "ambient_encounter_capture.gd"
## Same natural habitat, authoritative spawn, ordinary movement and combat as
## the established encounter capture, pinned to this release identity.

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
	t.name_entry.text="Vael"
	t.race_entry.select(4)
	t.style_entry.select(1)
	if not g.press_menu_button("Enter Waystation"): failed("Creation");return
	if not await wait_for(func():return t.joined and t.realm_build==t.Release.BUILD and t.frame.has("story")): failed("Admission");return
	var sim=t.local_server.sim.zones[0]
	var named:Array=t.Sim.HUNTS+t.Sim.WildEncounters.HOMES+t.Sim.WildEncounters.PATROL_HOMES
	var route_start:=Vector3(-1042.83,0,-1665.92)
	var route_end:Vector3=t.Sim.Land.SITES[1]+t.Sim.Land.Sites.REST
	var habitat:Dictionary={}
	for i in range(1,40):
		var at:=route_start.lerp(route_end,float(i)/40.)
		for cell in t.Sim.Ecology.candidates(at,named):
			var home:Vector3=t.Sim.Ecology.home(cell)
			if t.Sim.Land.Wild.raw_surface(home+Vector3(0,0,12.))>.8:
				habitat={"cell":cell,"home":home}
				break
		if not habitat.is_empty():break
	if habitat.is_empty():failed("Missing habitat");return
	var home:Vector3=habitat.home
	sim.players[t.local_id()].p=home+Vector3(0,0,16)
	if not await wait_for(func():return hero().p.distance_to(home+Vector3(0,0,16))<.4 and sim.foes.values().any(func(e):return e.get("wildlife")==habitat.cell)):failed("Ambient spawn");return
	var enemy:int=-1
	for e in sim.foes.values():
		if e.get("wildlife")==habitat.cell:enemy=e.id
	if enemy<0 or not await wait_for(func():return t.frame.foes.has(enemy) and t.foe_art.has(enemy)):failed("Replication");return
	var art:Node3D=t.foe_art[enemy]
	if not art.get_node("EncounterRig").get_meta("authored_creature",false):failed("Imported art missing");return
	var initial:float=t.frame.foes[enemy].hp
	if not await walk_to(t.frame.foes[enemy].p,7.4):failed("Viewing approach");return
	var view_diff:Vector3=t.frame.foes[enemy].p-hero().p
	t.yaw=atan2(-view_diff.x,-view_diff.z)-.72
	t.pitch=3.1
	t.distance=9.5
	await create_timer(.35).timeout
	await photo("CreatureApproach")
	if not await walk_to(t.frame.foes[enemy].p,3.1):failed("Approach");return
	await g.send_key_qa(KEY_TAB)
	for i in range(12):
		if not t.frame.foes.has(enemy) or t.frame.foes[enemy].hp<initial:break
		await g.send_key_qa(KEY_2)
		await g.send_key_qa(KEY_1)
		await create_timer(.20).timeout
	if not t.frame.foes.has(enemy) or t.frame.foes[enemy].hp>=initial:failed("Damage");return
	var diff:Vector3=t.frame.foes[enemy].p-hero().p
	t.yaw=atan2(-diff.x,-diff.z)-1.05
	t.pitch=3.4
	t.distance=9.2
	await create_timer(.25).timeout
	await photo("CreatureCombat")
	print("PASS: natural authored creature spawned, replicated, targeted and took authoritative skill damage: ",initial," -> ",t.frame.foes[enemy].hp)
	await g.send_key_qa(KEY_ESCAPE)
	if not await wait_for(func():return not t.running):failed("Exit");return
	quit()
