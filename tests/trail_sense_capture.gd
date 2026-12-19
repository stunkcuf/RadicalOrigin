extends "bridge_routes_capture.gd"
## Actual local authority and ordinary movement. The resource is discovered
## through the received area-of-interest state; no production save or hero is
## read, and no exact destination is injected into the player's route.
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
	t.name_entry.text="Nysa"
	t.race_entry.select(2)
	t.style_entry.select(3)
	if not g.press_menu_button("Enter Waystation"): failed("Create");return
	if not await wait_for(func():return t.joined and t.realm_build==preload("res://release_info.gd").BUILD and t.supplies==[0,0,0] and is_instance_valid(t.hud)): failed("Join");return
	if not await free_route(): failed("Free exploration");return
	var cell:=Vector2i(0,-1)
	var resource:Vector3=t.Sim.Herbs.point(cell)
	if not await walk_to(Vector3(27,0,-11),2.0): failed("Road approach");return
	if not await wait_for(func():return t.near_herbs.has(cell) and not t.near_herbs[cell]): failed("AOI resource");return
	var clue:Dictionary=t.hud.trail_opportunity(hero(),t.frame)
	if clue.get("title","")!="Sunresin signs" or clue.get("band","")!="nearby": failed("Approximate clue");return
	await look_at_site(resource,"TrailSenseDetour")
	if not await walk_to(resource,1.7): failed("Find resource");return
	await g.send_key_qa(KEY_E)
	if not await wait_for(func():return t.supplies==[0,1,0] and t.near_herbs.get(cell,false)): failed("Gather");return
	await create_timer(.4).timeout
	await photo("TrailSenseGathered")
	await g.send_key_qa(KEY_ESCAPE)
	if not await wait_for(func():return not t.running and not is_instance_valid(t.local_root)): failed("Exit");return
	if not g.press_menu_button("Play local realm") or not g.press_menu_button("Continue local hero"): failed("Resume");return
	if not await wait_for(func():return t.joined and hero().name=="Nysa" and t.supplies==[0,1,0]): failed("Resume identity and stock");return
	await g.send_key_qa(KEY_ESCAPE)
	if not await wait_for(func():return not t.running): failed("Leave");return
	print("PASS: fresh Nysa followed an approximate trail-sense sector, found and gathered Sunresin, exited and resumed the same identity and stock")
	g.queue_free()
	await create_timer(.5).timeout
	quit()
