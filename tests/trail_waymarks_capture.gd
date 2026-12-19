extends "open_reach_qa.gd"
const Signs=preload("res://trail_waymarks.gd")
func read_sign(i:int,name_:String)->bool:
	var n:Node3D=t.coast_root.get_node_or_null("TrailWaymark"+str(i))
	if not is_instance_valid(n) or not n.has_node("Directions"):return false
	var label:Label3D=n.get_node("Directions")
	if label.text!=Signs.lines(Signs.SIGNS[i]):return false
	var at:Vector3=n.position
	at.y=0
	if at.distance_to(hero().p)>13.:return false
	await look_at_site(at,name_)
	return true

func run():
	var args:=OS.get_cmdline_user_args()
	if not "--isolated-local-qa" in args or not OS.get_environment("XDG_DATA_HOME").contains("route-test-") or FileAccess.file_exists("user://radical_origin_realm_keys.json"):failed("Fresh isolated QA");return
	if args.size()==2:shots=args[1]
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.legacy_saves=true
	g.main_menu()
	t=g.trial
	if not g.press_menu_button("Play local realm"):failed("Title");return
	t.name_entry.text="Orin"
	t.race_entry.select(0)
	t.style_entry.select(0)
	if not g.press_menu_button("Enter Waystation"):failed("Create");return
	if not await wait_for(func():return t.joined and t.realm_build==3023 and t.frame.has("chart") and t.player_art.has(t.local_id())):failed("Join");return
	# Choose Explore freely in the actual M screen, not a debug route.
	await g.send_key_qa(KEY_M)
	await create_timer(.3).timeout
	var index:int=t.Wayfinder.KEYS.find("free")
	var row:Rect2=t.hud.wayfinder_layout(t.hud.size).rows[index]
	var event:=InputEventMouseButton.new()
	event.button_index=MOUSE_BUTTON_LEFT
	event.pressed=true
	event.position=row.get_center()
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await process_frame
	event.pressed=false
	Input.parse_input_event(event)
	await process_frame
	if t.current_route()!="free" or t.map_open or not t.route().is_empty():failed("Choose exploration without GPS");return
	if not await walk_to(Vector3(26,0,24),1.7):failed("Waystation junction");return
	if not await read_sign(0,"WaystationJunction"):failed("Waystation sign");return
	# The sign points toward the actual northbound connector. Walk these
	# successive road junctions, not staged coordinates or teleports.
	for at in [Vector3(31,0,-31),Vector3(55,0,-92),Vector3(65,0,-160)]:
		if not await walk_to(at,2.0):failed("North road");return
	if not await read_sign(1,"NorthRoad"):failed("North road sign");return
	if not await walk_to(Vector3(55,0,-212),1.8):failed("Lenswatch");return
	if not await read_sign(2,"LenswatchCrossroads"):failed("Lenswatch sign");return
	var landmark:Vector3=t.Sim.Landmarks.POINTS[0]
	if not await walk_to(Vector3(69,0,-224),1.8):failed("Skybreak branch");return
	await look_at_site(landmark,"SkybreakTrail")
	if not await walk_to(landmark+Vector3(1.1,0,1.1),1.0):failed("Skybreak approach");return
	if not await wait_for(func():return t.near_landmarks.has(0) and t.prompt().contains("Lens salvage")):failed("Landmark supply");return
	await g.send_key_qa(KEY_E)
	if not await wait_for(func():return t.supplies==[0,1,0]):failed("Recover resin");return
	await g.send_key_qa(KEY_M)
	await create_timer(.3).timeout
	await photo("SurveyedMap")
	if not t.regional_map:
		for j in range(3):
			if t.regional_map:break
			await g.send_key_qa(KEY_TAB)
	if not t.regional_map:failed("Regional map");return
	await photo("RegionalRoads")
	# Return and leave; no progression or quest was artificially granted.
	await g.send_key_qa(KEY_M)
	await g.send_key_qa(KEY_U)
	await g.send_key_qa(KEY_U)
	if not await wait_for(func():return hero().p.length()<30.):failed("Return");return
	await g.send_key_qa(KEY_ESCAPE)
	if not await wait_for(func():return not t.running and not is_instance_valid(t.local_root)):failed("Exit");return
	await process_frame
	if not g.press_menu_button("Play local realm") or not g.press_menu_button("Continue local hero"):failed("Resume");return
	if not await wait_for(func():return t.joined and t.frame.get("players",{}).has(t.local_id()) and hero().name=="Orin" and t.supplies==[0,1,0] and not t.my_map.is_empty() and t.Regional.known(t.frame,landmark)):
		print("Resume state: joined ",t.joined," running ",t.running," stock ",t.supplies," chart known ",t.Regional.known(t.frame,landmark))
		failed("Durable survey and resin");return
	await g.send_key_qa(KEY_I)
	await photo("ResumedWayfarer")
	await g.send_key_qa(KEY_ESCAPE)
	await g.send_key_qa(KEY_ESCAPE)
	if not await wait_for(func():return not t.running and not is_instance_valid(t.local_root)):failed("Exit again");return
	print("PASS: created Orin, selected Explore freely via map, walked signed road from Waystation through Lenswatch to Skybreak, picked up resin, surveyed both maps, returned, exited and resumed same hero, resin and survey")
	g.queue_free()
	await create_timer(.5).timeout
	quit()
