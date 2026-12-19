extends "open_reach_qa.gd"
## Actual local authority and ordinary input along the new (unforced)
## eastward road. Long approach to distant Highreach is deliberately staged
## ONLY in disposable local QA after completing the natural Reedlight route.
const W=preload("res://continent.gd")
const B=W.Bridge

func interact(at:Vector3,check:Callable)->bool:
	if not await walk_to(at,1.7):return false
	await g.send_key_qa(KEY_E)
	return await wait_for(check)

func free_route()->bool:
	# The headless runner has no rendered hit target. Use the same route
	# selection state directly there; graphical QA clicks the real M row.
	if DisplayServer.get_name()=="headless":
		t.route_mode="free"
		t.map_open=false
		print("QA headless route choice set directly; graphical input checked separately")
		return t.current_route()=="free" and t.route().is_empty()
	await g.send_key_qa(KEY_M)
	await create_timer(.25).timeout
	var row:Rect2=t.hud.wayfinder_layout(t.hud.size).rows[t.Wayfinder.KEYS.find("free")]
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
	return t.current_route()=="free" and not t.map_open and t.route().is_empty()

func stage(at:Vector3)->bool:
	t.local_server.sim.players[t.local_id()].p=at
	return await wait_for(func():return hero().p.distance_to(at)<.4)

func bridge_pass(i:int,staged:bool)->bool:
	var center:=B.centre(i)
	var axis:=B.axis(i)
	var start:=center+axis*(B.half(i)+8.)
	var finish:=center-axis*(B.half(i)+8.)
	if staged:
		if not await stage(start):return false
		print("QA staged distant Highreach approach ONLY, then walks actual deck")
	else:
		if not await walk_to(start,2.):return false
	await look_at_site(center,"ReedlightArrival" if i==1 else "HighreachArrival")
	if not await walk_to(center,1.4):return false
	if B.crossing(hero().p)!=i or W.River.force(hero().p)!=0.:return false
	await create_timer(.6).timeout
	var actor:Node3D=t.player_art[t.local_id()]
	# Client feet reflect curved visible deck rather than walking in water.
	if absf(actor.position.y-W.surface(hero().p))>.35 or actor.position.y<2.:return false
	await look_at_site(finish,"ReedlightDeck" if i==1 else "HighreachDeck")
	if not await walk_to(finish,2.):return false
	if B.crossing(hero().p)>=0:return false
	print("PASS: walked ",B.NAMES[i]," both shores connected, deck matched rendered player, no current")
	return true

func run():
	var args:=OS.get_cmdline_user_args()
	if not "--isolated-local-qa" in args or not OS.get_environment("XDG_DATA_HOME").contains("route-test-") or FileAccess.file_exists("user://radical_origin_realm_keys.json"):failed("Fresh isolated QA required");return
	if args.size()==2: shots=args[1]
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
	if not await wait_for(func():return t.joined and t.realm_build==preload("res://release_info.gd").BUILD and t.supplies==[0,0,0] and is_instance_valid(t.hud)):failed("Join");return
	await create_timer(.65).timeout
	if not await interact(t.Sim.STEWARD,func():return hero().commission_active):failed("Commission");return
	for j in range(3):
		if not await interact(t.Sim.LUMEN_NODES[j],func():return hero().ore==j+1):failed("Commission harvest");return
	if not await interact(t.Sim.WORKSHOP,func():return hero().seal==1):failed("Craft seal");return
	if not await interact(t.Sim.STEWARD,func():return not hero().commission_active and hero().aether==1):failed("Claim reward");return
	if not await interact(Vector3(-26,0,25),func():return t.supplies==[0,1,0]):failed("Resin");return
	if not await interact(Vector3(-28,0,-33),func():return t.supplies==[1,1,0]):failed("Dawnleaf");return
	if not await hunt(0):failed("Combat reward");return
	if not await interact(Vector3(27,0,28),func():return t.supplies==[2,1,0]):failed("Second Dawnleaf");return
	if not await free_route():failed("Optional route");return
	for at in [Vector3(26,0,24),Vector3(31,0,-31),Vector3(55,0,-92),Vector3(65,0,-160),Vector3(55,0,-212),Vector3(84,0,-238)]:
		if not await walk_to(at,2.):failed("North route");return
	await look_at_site(Vector3(190,0,-350),"NewTrail")
	# Real sign card appears as a traveler approaches the existing post.
	if t.nearby_waymark(hero().p)!=11:failed("Nearby route sign");return
	await photo("TrailSign")
	for at in [Vector3(190,0,-350),Vector3(305,0,-545),Vector3(400,0,-740)]:
		if not await walk_to(at,2.):failed("Eastern trail");return
	if not await bridge_pass(1,false):failed("Reedlight");return
	# From bridge's north end, continue to existing ruins on new path.
	for at in [Vector3(300,0,-1000),Vector3(132,0,-1072)]:
		if not await walk_to(at,2.4):failed("Pilgrim trail");return
	await look_at_site(Vector3(132,0,-1072),"PilgrimArch")
	if not t.Regional.known(t.frame,B.centre(1)):failed("Survey");return
	await g.send_key_qa(KEY_M)
	await create_timer(.25).timeout
	for j in range(3):
		if t.regional_map: break
		await g.send_key_qa(KEY_TAB)
	if not t.regional_map:failed("Regional map");return
	await photo("SurveyedTrail")
	await g.send_key_qa(KEY_M)
	# Return through actual safe recall; forge and durable resume.
	await g.send_key_qa(KEY_U);await g.send_key_qa(KEY_U)
	if not await wait_for(func():return hero().p.length()<30.):failed("Return");return
	if not await walk_to(t.Sim.WORKSHOP,1.7):failed("Forge");return
	await g.send_key_qa(KEY_I)
	await create_timer(.3).timeout
	t.try_brew()
	if not await wait_for(func():return t.supplies==[0,0,1]):failed("Brew");return
	var earned:int=hero().aether
	await g.send_key_qa(KEY_ESCAPE);await g.send_key_qa(KEY_ESCAPE)
	if not await wait_for(func():return not t.running and not is_instance_valid(t.local_root)):failed("Leave");return
	await process_frame
	if not g.press_menu_button("Play local realm") or not g.press_menu_button("Continue local hero"):failed("Resume");return
	if not await wait_for(func():return t.joined and hero().name=="Seren" and hero().commissions==1 and hero().aether==earned and t.supplies==[0,0,1] and t.Regional.known(t.frame,B.centre(1))):failed("Durable progress");return
	await g.send_key_qa(KEY_I)
	await create_timer(.4).timeout
	await photo("Resumed")
	await g.send_key_qa(KEY_ESCAPE)
	# An explicitly staged long approach verifies the distant bridge itself;
	# no test claim of an exhaustive 6 km walk across intervening geography.
	if not await bridge_pass(2,true):failed("Highreach");return
	await g.send_key_qa(KEY_ESCAPE)
	if not await wait_for(func():return not t.running and not is_instance_valid(t.local_root)):failed("Final exit");return
	print("PASS: real local commission, gathering, combat, free exploration 1.1km trail and Reedlight crossing, survey, safe return, tonic, resume, staged approach to distant bridge + actual walking")
	g.queue_free()
	await create_timer(.5).timeout
	quit()
