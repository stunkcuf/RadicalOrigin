extends "open_reach_qa.gd"

func run():
	var args:=OS.get_cmdline_user_args()
	if not "--isolated-local-qa" in args or not OS.get_environment("XDG_DATA_HOME").contains("route-test-") or FileAccess.file_exists("user://radical_origin_realm_keys.json"):
		failed("Fresh isolated data required");return
	if args.size()==2: shots=args[1]
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	t=g.trial
	g.legacy_saves=true
	g.main_menu()
	if not g.press_menu_button("Play local realm"): failed("Local entry");return
	t.name_entry.text="Aster"
	t.race_entry.select(4)
	t.style_entry.select(1)
	if not g.press_menu_button("Enter Waystation"): failed("Enter");return
	if not await wait_for(func():return t.joined and t.frame.has("story") and t.supplies.size()==3 and t.player_art.has(t.local_id())): failed("Join and supply snapshot");return
	if t.supplies!=[0,0,0] or hero().commission_active: failed("Starting supplies");return
	for c in [Vector2i(0,0),Vector2i(-1,0),Vector2i(-1,-1)]:
		var point:Vector3=t.Sim.Herbs.point(c)
		if not await walk_to(point,1.7) or hero().p.distance_to(point)>t.Sim.Herbs.REACH: failed("Walk to material");return
		if not await wait_for(func():return t.near_herbs.has(c)): failed("Nearby visibility");return
		var kind:int=t.Sim.Herbs.kind(c)
		var n:int=t.supplies[kind]
		if not await wait_for(func():return t.outpost_art.get("herbs",{}).has(c) and t.outpost_art.herbs[c].plant.visible): failed("Plant art");return
		if c in [Vector2i(0,0),Vector2i(-1,0)]:
			var delta:Vector3=point-hero().p
			t.yaw=atan2(-delta.x,-delta.z)+1.2
			t.pitch=5.3
			t.distance=6.5
			await create_timer(.65).timeout
			await photo("Dawnleaf" if kind==0 else "Sunresin")
		await g.send_key_qa(KEY_E)
		if not await wait_for(func():return t.supplies[kind]==n+1 and t.near_herbs.get(c,false)): failed("Harvest "+str(c));return
		await create_timer(.65).timeout
		if t.outpost_art.herbs[c].plant.visible: failed("Harvest art remains visible");return
		if c==Vector2i(0,0): await photo("Gathered")
	if t.supplies!=[2,1,0] or hero().commission_active: failed("Independent materials");return
	if not await walk_to(t.Sim.WORKSHOP,1.8): failed("Return to forge");return
	await g.send_key_qa(KEY_I)
	await create_timer(.5).timeout
	if not t.armory_open or not t.inventory_open or not t.can_use_armory(): failed("Open bag near workshop");return
	await photo("Alchemy")
	var bag=t.hud.bag
	var origin:Vector2=(t.hud.size-bag.SIZE*bag.zoom(t.hud.size))*.5
	var click:=InputEventMouseButton.new()
	click.button_index=MOUSE_BUTTON_LEFT
	click.pressed=true
	click.position=origin+bag.BREW.get_center()*bag.zoom(t.hud.size)
	t.input_event(click)
	if not await wait_for(func():return t.supplies==[0,0,1]): failed("Brew from bag");return
	await create_timer(.5).timeout
	await photo("Crafted")
	await g.send_key_qa(KEY_ESCAPE)
	await g.send_key_qa(KEY_ESCAPE)
	if not await wait_for(func():return not t.running): failed("Exit");return
	await create_timer(.65).timeout
	g.main_menu()
	if not g.press_menu_button("Play local realm") or not g.press_menu_button("Continue local hero"): failed("Resume");return
	if not await wait_for(func():return t.joined and t.supplies==[0,0,1] and t.player_art.has(t.local_id())): failed("Persistent stack");return
	if hero().name!="Aster" or hero().commission_active: failed("Identity");return
	await g.send_key_qa(KEY_I)
	await create_timer(.5).timeout
	await photo("Resumed")
	await g.send_key_qa(KEY_ESCAPE)
	# New and legacy inventory loops must coexist on the same character.
	if not await walk_to(t.Sim.STEWARD,1.8): failed("Commission approach");return
	await g.send_key_qa(KEY_E)
	if not await wait_for(func():return hero().commission_active): failed("Accept on return");return
	if not await walk_to(t.Sim.LUMEN_NODES[0],1.8): failed("Commission ore approach");return
	var delta:Vector3=t.Sim.LUMEN_NODES[0]-hero().p
	t.yaw=atan2(-delta.x,-delta.z)+.75
	t.pitch=4.5
	await create_timer(.45).timeout
	await photo("Commission")
	await g.send_key_qa(KEY_E)
	if not await wait_for(func():return hero().ore==1 and t.supplies==[0,0,1]): failed("Quest and supply coexistence");return
	await g.send_key_qa(KEY_I)
	await create_timer(.5).timeout
	await photo("Coexist")
	await g.send_key_qa(KEY_ESCAPE)
	await g.send_key_qa(KEY_ESCAPE)
	if not await wait_for(func():return not t.running): failed("Final exit");return
	await create_timer(.5).timeout
	g.queue_free()
	await create_timer(.5).timeout
	print("PASS: new Aster, walk/gather three independent nodes using E, shared cooldown replication, inventory brew button, exit and resume same tonic, then accept commission and gather quest ore without losing supplies")
	quit()
