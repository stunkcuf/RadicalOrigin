extends "open_reach_qa.gd"
## Real local realm; screenshot mode uses explicit QA placements for the
## distant travel legs. With no output path, walks from spawn to a landmark.
func map_pin(point:Vector3)->bool:
	if not t.regional_map:
		for i in range(3):
			if t.regional_map: break
			await g.send_key_qa(KEY_TAB)
	if not t.regional_map: return false
	var click:=InputEventMouseButton.new()
	click.button_index=MOUSE_BUTTON_LEFT
	click.pressed=true
	click.position=t.Regional.project(t.hud.chart_rect(true),t.regional_center,point)
	t.input_event(click)
	return not t.map_open and t.meeting.target.get("scout",false) and t.route().p.distance_to(point)<.1

func arrive(p:Vector3,angle:float)->bool:
	t.local_server.sim.players[t.local_id()].p=p
	t.yaw=angle
	t.pitch=3.5
	t.distance=11.
	if not await wait_for(func():return hero().p.distance_to(p)<.05): return false
	await create_timer(.8).timeout
	return true

func approach(site:Vector3)->bool:
	var best:=-INF
	var pos:=site
	var yaw_:=0.
	var relief=t.Regional.Relief
	for i in range(16):
		var angle:=TAU*i/16.
		var offset:=Vector3.BACK.rotated(Vector3.UP,angle)
		var p:=site+offset*20.
		var height:float=relief.height_at(p)
		var back:float=relief.height_at(p+offset*14.)
		var grade:float=height-relief.height_at(site)
		var score:float=-absf(grade-1.)-maxf(0.,back-height)*4.
		if score>best:
			best=score
			yaw_=angle
			pos=p
	if not await arrive(pos,yaw_): return false
	t.pitch=1.4
	t.distance=14.8
	await create_timer(.7).timeout
	return true

func run():
	var args:=OS.get_cmdline_user_args()
	if not "--isolated-local-qa" in args or FileAccess.file_exists("user://radical_origin_realm_keys.json"):
		failed("Fresh isolated directories required");return
	if args.size()==2: shots=args[1]
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.legacy_saves=true
	g.main_menu()
	t=g.trial
	if not g.press_menu_button("Play local realm"): failed("Title");return
	t.name_entry.text="Aelia"
	t.style_entry.select(1)
	if not g.press_menu_button("Enter Waystation"): failed("Enter");return
	if not await wait_for(func():return t.joined and t.player_art.has(t.local_id()) and t.frame.has("chart")): failed("Join");return
	await create_timer(.6).timeout
	var marks=t.Landmarks
	if t.outpost_art.landmarks.size()!=3: failed("No landmarks");return
	var start:Vector3=hero().p
	var before:int=t.action_seq
	await g.send_key_qa(KEY_M)
	if not await map_pin(Vector3(18,0,10)): failed("Set pin from atlas");return
	if t.action_seq!=before or hero().p.distance_to(start)>1.: failed("Pin altered gameplay");return
	if not await walk_to(Vector3(18,0,10),2.): failed("Walk to map pin");return
	if not await wait_for(func():return t.meeting.target.is_empty()): failed("Arrival didn't restore story");return
	if t.current_route()!="story": failed("Previous route");return
	if shots.is_empty():
		if not await walk_to(Vector3(95,0,-96),3.) or not await walk_to(marks.POINTS[0]+Vector3(0,0,16),3.): failed("Walk to Skybreak");return
	else:
		if not await approach(marks.POINTS[0]): failed("Skybreak");return
	if not marks.NOTES[0] in t.prompt(): failed("Landmark lore "+t.prompt());return
	if shots.is_empty():
		t.pitch=3.5
		t.distance=11
	await create_timer(.6).timeout
	await photo("Skybreak")
	var personal:=hero().duplicate(true)
	await g.send_key_qa(KEY_M)
	if not t.regional_map:
		for i in range(3):
			if t.regional_map: break
			await g.send_key_qa(KEY_TAB)
	if not t.regional_map: failed("Regional scale");return
	await photo("Regional")
	var rect:Rect2=t.hud.chart_rect(true)
	var rejected:=false
	for side in [Vector2(.1,.1),Vector2(.1,.9),Vector2(.9,.1),Vector2(.9,.9)]:
		var at:Vector2=rect.position+rect.size*side
		if t.Regional.pin(t.frame,rect,t.regional_center,at)!=null: continue
		var click:=InputEventMouseButton.new()
		click.button_index=MOUSE_BUTTON_LEFT
		click.pressed=true
		click.position=at
		t.input_event(click)
		rejected=t.map_open and t.meeting.target.is_empty()
		break
	if not rejected: failed("Fog click");return
	await g.send_key_qa(KEY_M)
	if not shots.is_empty():
		if not await approach(marks.POINTS[1]): failed("Windharp");return
		await photo("Windharp")
		await g.send_key_qa(KEY_M)
		if not t.regional_map: failed("Outer map default");return
		await photo("WildChart")
		await g.send_key_qa(KEY_M)
		if not await approach(marks.POINTS[2]): failed("Pilgrim");return
		await photo("Pilgrim")
	if hero().aether!=personal.aether or hero().ore!=personal.ore or hero().name!=personal.name: failed("Sightseeing changed progression");return
	await g.send_key_qa(KEY_ESCAPE)
	if not await wait_for(func():return not t.running and not is_instance_valid(t.local_root)): failed("Exit");return
	if not g.press_menu_button("Play local realm") or not g.press_menu_button("Continue local hero"): failed("Resume");return
	if not await wait_for(func():return t.joined and t.player_art.has(t.local_id()) and t.frame.has("chart")): failed("Rejoin");return
	if hero().name!=personal.name or hero().aether!=personal.aether: failed("Identity or progression");return
	if not await wait_for(func():return t.Regional.known(t.frame,marks.POINTS[0])): failed("Lost survey");return
	await g.send_key_qa(KEY_ESCAPE)
	if not await wait_for(func():return not t.running): failed("Exit two");return
	print("PASS: title, real map click, no action or teleport, walked to pin, resumed story, landmark lore, chart scale, separate progression and retained survey")
	g.queue_free()
	await process_frame
	quit()
