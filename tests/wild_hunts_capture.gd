extends "open_reach_qa.gd"
## Headless walks to the hunt. Graphical mode stages only the travel leg
## in an isolated realm, then uses real keyboard actions and authoritative combat.
func active_foe()->Dictionary:
	for e in t.frame.foes.values():
		if t.Sim.WildEncounters.foe_name(e).begins_with("Skybreak"): return e
	return {}

func run():
	var args:=OS.get_cmdline_user_args()
	if not "--isolated-local-qa" in args or FileAccess.file_exists("user://radical_origin_realm_keys.json"):
		failed("Isolated QA required");return
	if args.size()==2: shots=args[1]
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.legacy_saves=true
	g.main_menu()
	t=g.trial
	if not g.press_menu_button("Play local realm"): failed("Title");return
	t.name_entry.text="Kestrel"
	t.race_entry.select(3)
	t.style_entry.select(1)
	if not g.press_menu_button("Enter Waystation"): failed("New hero");return
	if not await wait_for(func():return t.joined and t.frame.has("chart") and t.player_art.has(t.local_id())): failed("Join");return
	var home:Vector3=t.Sim.WildEncounters.HOMES[0]
	var approach:=home+Vector3(0,0,16)
	var standing:=home+Vector3(0,0,5.5)
	var before:int=hero().aether
	if shots.is_empty():
		if not await walk_to(Vector3(133,0,-92),3.) or not await walk_to(approach,2.0): failed("Walk to wilderness");return
	else:
		t.local_server.sim.players[t.local_id()].p=approach
		if not await wait_for(func():return hero().p.distance_to(approach)<.1): failed("Capture approach");return
	if not await wait_for(func():return not active_foe().is_empty()): failed("No encounter");return
	await look_at_site(home,"Approach")
	if not await walk_to(standing,1.45): failed("Approach combat");return
	t.pitch=3.7
	t.distance=10.
	t.yaw=0.
	if not await wait_for(func():return not active_foe().is_empty() and not active_foe().cast.is_empty()): failed("No cast");return
	var foe:=active_foe()
	if not t.foe_art.has(foe.id) or not t.warnings.has(foe.id):
		await create_timer(.08).timeout
	if not t.foe_art.has(foe.id) or not t.warnings.has(foe.id): failed("Missing enemy or cast art");return
	var art:Node3D=t.foe_art[foe.id]
	if absf(art.position.y-t.Outpost.Reach.height_at(art.position))>.08: failed("Ungrounded enemy");return
	var warning:MeshInstance3D=t.warnings[foe.id].node
	if not warning.mesh is ArrayMesh: failed("Warning not terrain-draped");return
	var vertices:PackedVector3Array=warning.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for vertex in vertices:
		var world:Vector3=warning.to_global(vertex)
		if absf(world.y-t.Outpost.Reach.height_at(world)-.125)>.025: failed("Ungrounded warning");return
	await photo("Danger")
	# Attacks use the ordinary client input path, not direct damage or currency mutation.
	for j in range(110):
		if hero().aether==before+1: break
		if hero().hp<=0: failed("Hero died");return
		if hero().hp<65: t.input_event(g.qa_key(KEY_3))
		t.input_event(g.qa_key(KEY_2))
		t.input_event(g.qa_key(KEY_1))
		await create_timer(.22).timeout
	if hero().aether!=before+1 or not active_foe().is_empty(): failed("Hunt reward");return
	await create_timer(.35).timeout
	await photo("Victory")
	await g.send_key_qa(KEY_I)
	if not t.inventory_open or not t.hud.bag.stacks(hero(),t.frame.story).any(func(item):return item.id=="aether" and item.n==before+1): failed("Bag reward");return
	await photo("Reward")
	await g.send_key_qa(KEY_ESCAPE)
	var saved_name:String=hero().name
	await g.send_key_qa(KEY_ESCAPE)
	if not await wait_for(func():return not t.running and not is_instance_valid(t.local_root)): failed("Exit");return
	if not g.press_menu_button("Play local realm") or not g.press_menu_button("Continue local hero"): failed("Resume");return
	if not await wait_for(func():return t.joined and t.player_art.has(t.local_id()) and t.frame.has("chart")): failed("Rejoin");return
	if hero().name!=saved_name or hero().aether!=before+1: failed("Persistence");return
	if not await wait_for(func():return t.Regional.known(t.frame,home)): failed("Lost hunt fog");return
	await g.send_key_qa(KEY_ESCAPE)
	if not await wait_for(func():return not t.running): failed("Leave");return
	print("PASS: wilderness approach, terrain-aligned enemy and frozen warning geometry, combat input, hunt Aether in bag, identity, currency and survey after resume")
	g.queue_free()
	await create_timer(.35).timeout
	quit()
