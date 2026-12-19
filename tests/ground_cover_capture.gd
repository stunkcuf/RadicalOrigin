extends "open_reach_qa.gd"
## Real input and actual local authority; no fixtures/teleports or production saves.
func meadow_photo(name_:String):
	t.yaw=-.7
	t.pitch=2.7
	t.distance=9.
	await create_timer(.7).timeout
	await photo(name_)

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
	t.name_entry.text="Soren"
	t.race_entry.select(4)
	t.style_entry.select(1)
	if not g.press_menu_button("Enter Waystation"): failed("Create");return
	if not await wait_for(func():return t.joined and t.realm_build==3025 and t.supplies==[0,0,0] and t.local_server.sim.players.get(t.local_id(),{}).get("expanded_view",false)): failed("Negotiated local join");return
	for at in [Vector3(26,0,24),Vector3(31,0,-31),Vector3(55,0,-92),Vector3(65,0,-160)]:
		if not await walk_to(at,2.5): failed("East trail");return
	await meadow_photo("MeadowRoad")
	for c in [Vector2i(1,-3),Vector2i(0,-3)]:
		var point:Vector3=t.Sim.Herbs.point(c)
		if not await walk_to(point,1.7): failed("Grove approach "+str(c));return
		var kind:int=t.Sim.Herbs.kind(c)
		var n:int=t.supplies[kind]
		if not await wait_for(func():return t.near_herbs.has(c) and not t.near_herbs[c] and t.outpost_art.herbs.has(c) and t.outpost_art.herbs[c].plant.visible): failed("Grove visible");return
		var delta:Vector3=point-hero().p
		t.yaw=atan2(-delta.x,-delta.z)+.85
		t.pitch=3.6
		t.distance=6.1
		await create_timer(.6).timeout
		await photo("WildDawnleaf" if kind==0 else "WildSunresin")
		await g.send_key_qa(KEY_E)
		if not await wait_for(func():return t.supplies[kind]==n+1 and t.near_herbs.get(c,false)): failed("Harvest");return
		print("Gathered ",c," at ",hero().p," with ",t.frame.foes.size()," nearby foes")
	if hero().commission_active or t.supplies!=[1,1,0]: failed("Independent gathering");return
	if not await wait_for(func():return not t.frame.foes.is_empty()): failed("Natural enemies");return
	var target:Dictionary={}
	for e in t.frame.foes.values():
		if target.is_empty() or e.p.distance_to(hero().p)<target.p.distance_to(hero().p): target=e
	var pos:Vector3=target.p
	await look_at_site(pos,"WildernessEncounter")
	if not await walk_to(pos,6.0): failed("Approach wildlife");return
	await g.send_key_qa(KEY_TAB)
	var starting:int=hero().aether
	for j in range(100):
		if hero().aether>starting: break
		if hero().hp<=0: failed("Defeated");return
		if hero().hp<80: t.input_event(g.qa_key(KEY_3))
		t.input_event(g.qa_key(KEY_2))
		t.input_event(g.qa_key(KEY_1))
		if j==1:
			var chosen:Dictionary=t.selected_target()
			if not chosen.is_empty():
				var d:Vector3=chosen.p-hero().p
				t.yaw=atan2(-d.x,-d.z)-.25
				await photo("WildCombat")
		await create_timer(.24).timeout
	if hero().aether<=starting: failed("Wild combat reward");return
	var score:int=hero().aether
	# Walk the northern spur across the streamed basin boundary using
	# ordinary movement. Keep shots close to the player, not a disconnected demo.
	for at in [Vector3(55,0,-212),Vector3(29,0,-270),Vector3(-12,0,-334),Vector3(-46,0,-390)]:
		if not await walk_to(at,2.8):failed("North road beyond basin");return
	await meadow_photo("AcrossBasin")
	var cover:Node=t.coast_root.get_node_or_null("NaturalGroundCover")
	if not is_instance_valid(cover) or cover.patches.size()!=25 or cover.last.distance_to(cover.key_at(hero().p))>1.5:failed("Live streamed cover");return
	await g.send_key_qa(KEY_I)
	await create_timer(.45).timeout
	await photo("ExpeditionBag")
	await g.send_key_qa(KEY_ESCAPE)
	await create_timer(9.0).timeout
	await g.send_key_qa(KEY_U)
	await g.send_key_qa(KEY_U)
	if not await wait_for(func():return hero().p.length()<30.): failed("Return to town");return
	if not await walk_to(t.Sim.Herbs.point(Vector2i(0,0)),1.7):failed("Second herb");return
	await g.send_key_qa(KEY_E)
	if not await wait_for(func():return t.supplies==[2,1,0]):failed("Second herb stock");return
	for at in [Vector3(8,0,22),t.Sim.WORKSHOP]:
		if not await walk_to(at,1.8):failed("Forge");return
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
	if not await wait_for(func():return t.supplies==[0,0,1]):failed("Brewed expedition tonic");return
	await photo("BrewedTonic")
	await g.send_key_qa(KEY_ESCAPE)
	await g.send_key_qa(KEY_ESCAPE)
	if not await wait_for(func():return not t.running and not is_instance_valid(t.local_root)): failed("Exit");return
	await process_frame
	if not g.press_menu_button("Play local realm") or not g.press_menu_button("Continue local hero"): failed("Resume");return
	if not await wait_for(func():return t.joined and hero().name=="Soren" and t.supplies==[0,0,1] and hero().aether==score): failed("Resume rewards");return
	await g.send_key_qa(KEY_I)
	await create_timer(.4).timeout
	await photo("ResumedExpedition")
	await g.send_key_qa(KEY_ESCAPE);await g.send_key_qa(KEY_ESCAPE)
	if not await wait_for(func():return not t.running): failed("Leave");return
	print("PASS: negotiated local realm, walked to two new independent grove sites, gathered, fought wildlife, crossed basin seam, returned, crafted tonic, exited and resumed same identity, Aether and tonic")
	g.queue_free()
	await create_timer(.5).timeout
	quit()
