extends "open_reach_qa.gd"
## New hero walks from settlement to dusk hunt and Skybreak ruin; uses actual
## movement/action controls throughout, then exits and resumes.
func run():
	var args:=OS.get_cmdline_user_args()
	if not "--isolated-local-qa" in args or not OS.get_environment("XDG_DATA_HOME").contains("route-test-") or FileAccess.file_exists("user://radical_origin_realm_keys.json"): failed("Fresh isolated QA required");return
	if args.size()==2: shots=args[1]
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.legacy_saves=true
	g.main_menu()
	t=g.trial
	if not g.press_menu_button("Play local realm"): failed("Start");return
	t.name_entry.text="Aster"
	t.race_entry.select(4)
	t.style_entry.select(1)
	if not g.press_menu_button("Enter Waystation"): failed("Create");return
	if not await wait_for(func():return t.joined and t.realm_build==3022 and t.supplies==[0,0,0]): failed("Join");return
	# Walk round plaza geometry before approaching the valley.
	for at in [Vector3(26,0,24),Vector3(31,0,-31)]:
		if not await walk_to(at,2.0): failed("East trail");return
	var home:Vector3=t.Sim.HUNTS[1]
	if not await walk_to(home,5.4): failed("Valley approach");return
	if not await wait_for(func():return t.frame.foes.values().any(func(e):return e.profile.id=="dusk" and e.p.distance_to(home)<12.)): failed("Howler spawn");return
	await g.send_key_qa(KEY_TAB)
	t.pitch=3.7;t.distance=8.
	for j in range(150):
		if hero().aether==1 and not t.near_loot.is_empty(): break
		if hero().hp<=0: failed("Defeated");return
		var target:Dictionary=t.selected_target()
		if not target.is_empty() and j==3:
			var d:Vector3=target.p-hero().p
			t.yaw=atan2(-d.x,-d.z)-.28
			await photo("Howler")
		if hero().hp<70: t.input_event(g.qa_key(KEY_3))
		t.input_event(g.qa_key(KEY_2));t.input_event(g.qa_key(KEY_1))
		await create_timer(.24).timeout
	if hero().aether!=1 or t.near_loot.size()!=1 or t.near_loot.values()[0].kind!=t.Sim.Loot.LEAF or t.supplies!=[0,0,0]: failed("Dusk typed reward");return
	var drop:int=t.near_loot.keys()[0]
	var pos:Vector3=t.near_loot[drop].p
	if not await walk_to(pos+Vector3(-2.2,0,0),1.05): failed("Leaf salvage approach");return
	if not await wait_for(func():return t.outpost_art.loot.has(drop) and t.prompt().contains("Recover Dawnleaf")): failed("Visible leaf salvage");return
	t.yaw=-.65;t.pitch=3.7;t.distance=6.2
	await create_timer(.5).timeout
	await photo("DawnleafSalvage")
	await g.send_key_qa(KEY_E)
	if not await wait_for(func():return t.supplies==[1,0,0] and t.near_loot.is_empty()): failed("Leaf pickup");return
	# Walk from the valley to the previously scenic landmark, without teleport.
	for at in [Vector3(68,0,-93),Vector3(79,0,-165)]:
		if not await walk_to(at,2.2): failed("Northbound trail");return
	var site:Vector3=t.Sim.Landmarks.POINTS[0]
	if not await walk_to(site+Vector3(0,0,18),1.8): failed("Landmark vista");return
	await look_at_site(site,"SkybreakVista")
	if not await walk_to(site+Vector3(1.4,0,1.4),1.0): failed("Landmark approach");return
	if not await wait_for(func():return t.near_landmarks.has(0) and not t.near_landmarks[0] and t.outpost_art.provisions.has(0) and t.prompt().contains("Lens salvage")): failed("Provisions visible");return
	await look_at_site(site,"SkybreakSupplies")
	await g.send_key_qa(KEY_E)
	if not await wait_for(func():return t.supplies==[1,1,0] and t.near_landmarks.get(0,false) and not t.outpost_art.provisions.has(0)): failed("Landmark pickup");return
	await look_at_site(site,"SkybreakRecovered")
	await g.send_key_qa(KEY_I)
	await create_timer(.45).timeout
	await photo("FieldInventory")
	await g.send_key_qa(KEY_ESCAPE)
	# Return with U, then at forge brew after collecting a second local leaf.
	await g.send_key_qa(KEY_U)
	await g.send_key_qa(KEY_U)
	if not await wait_for(func():return hero().p.length()<30.): failed("Return to known town");return
	if not await walk_to(t.Sim.Herbs.point(Vector2i(0,0)),1.7): failed("Dawnleaf approach");return
	await g.send_key_qa(KEY_E)
	if not await wait_for(func():return t.supplies==[2,1,0]): failed("Second leaf");return
	for at in [Vector3(8,0,22),t.Sim.WORKSHOP]:
		if not await walk_to(at,1.8): failed("Forge approach");return
	await g.send_key_qa(KEY_I)
	await create_timer(.3).timeout
	var bag=t.hud.bag
	var evt:=InputEventMouseButton.new()
	evt.button_index=MOUSE_BUTTON_LEFT
	evt.position=t.hud.size*.5+(bag.BREW.get_center()-bag.SIZE*.5)*bag.zoom(t.hud.size)
	evt.pressed=true
	Input.parse_input_event(evt)
	Input.flush_buffered_events()
	await process_frame
	evt.pressed=false
	Input.parse_input_event(evt)
	await process_frame
	if not await wait_for(func():return t.supplies==[0,0,1]): failed("Brew from expedition");return
	await photo("Brewed")
	await g.send_key_qa(KEY_ESCAPE)
	await g.send_key_qa(KEY_ESCAPE)
	if not await wait_for(func():return not t.running and not is_instance_valid(t.local_root)): failed("Exit");return
	if not g.press_menu_button("Play local realm") or not g.press_menu_button("Continue local hero"): failed("Resume");return
	if not await wait_for(func():return t.joined and t.supplies==[0,0,1] and hero().name=="Aster" and hero().aether==1): failed("Resume same character and rewards");return
	await g.send_key_qa(KEY_I)
	await create_timer(.4).timeout
	await photo("Resumed")
	await g.send_key_qa(KEY_ESCAPE);await g.send_key_qa(KEY_ESCAPE)
	if not await wait_for(func():return not t.running): failed("Leave");return
	print("PASS: walked from creation to dusk hunt, personal Dawnleaf, Skybreak provisions, safe return, harvested, brewed, exited and resumed same hero and tonic")
	g.queue_free()
	await create_timer(.5).timeout
	quit()
