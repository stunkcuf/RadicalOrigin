extends "bridge_routes_capture.gd"
## Fast graphical check of the corrected HUD, isolated QA only. The full
## natural travel session is separately checked by bridge_routes_capture.
func run():
	var args:=OS.get_cmdline_user_args()
	if args.size()!=2 or args[0]!="--isolated-local-qa" or not OS.get_environment("XDG_DATA_HOME").contains("route-test-") or FileAccess.file_exists("user://radical_origin_realm_keys.json"):failed("Isolated display QA required");return
	shots=args[1]
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.legacy_saves=true
	g.main_menu()
	t=g.trial
	if not g.press_menu_button("Play local realm"):failed("Start");return
	t.name_entry.text="Seren"
	t.race_entry.select(3)
	t.style_entry.select(1)
	if not g.press_menu_button("Enter Waystation"):failed("Create");return
	if not await wait_for(func():return t.joined and t.realm_build==preload("res://release_info.gd").BUILD and is_instance_valid(t.hud)):failed("Join");return
	await create_timer(.4).timeout
	if not await free_route():failed("Free exploration");return
	# Stage the approach in the isolated authority, intentionally injured
	# but safely out of combat to reproduce the first graphical defect.
	var post:Node3D=t.coast_root.get_node("TrailWaymark11")
	if not await stage(Vector3(post.position.x,0,post.position.z)+Vector3(-2,0,5)):failed("Sign approach");return
	t.local_server.sim.players[t.local_id()].hp=76
	if not await wait_for(func():return hero().hp==76 and t.nearby_waymark(hero().p)==11 and not t.hud.exploring()):failed("Injured explorer");return
	await look_at_site(Vector3(190,0,-350),"InjuredExplorerSign")
	# Staged start for the map view, then actual movement between the
	# two landmarks so personal fog is earned through the normal survey.
	if not await stage(Vector3(84,0,-1014)):failed("Pilgrim approach");return
	if not await walk_to(Vector3(132,0,-1072),2.4):failed("Pilgrim walk");return
	await g.send_key_qa(KEY_M)
	await create_timer(.25).timeout
	for j in range(3):
		if t.regional_map:break
		await g.send_key_qa(KEY_TAB)
	if not t.regional_map:failed("Regional map");return
	await photo("RegionalLabels")
	await g.send_key_qa(KEY_M)
	await g.send_key_qa(KEY_ESCAPE)
	if not await wait_for(func():return not t.running and not is_instance_valid(t.local_root)):failed("Exit");return
	print("PASS: staged isolated sign approach while injured, real route selection, actual movement at Pilgrim's Arch, regional chart capture, clean menu exit")
	g.queue_free()
	await create_timer(.5).timeout
	quit()
