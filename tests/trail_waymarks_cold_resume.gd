extends "open_reach_qa.gd"
func run():
	if not OS.get_environment("XDG_DATA_HOME").contains("route-test-graphics") or not "--isolated-local-qa" in OS.get_cmdline_user_args() or not FileAccess.file_exists("user://radical_origin_realm_keys.json"): failed("Isolation");return
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.legacy_saves=true
	g.main_menu()
	t=g.trial
	if not g.press_menu_button("Play local realm") or not g.press_menu_button("Continue local hero"): failed("Resume button");return
	if not await wait_for(func():return t.joined and t.frame.get("players",{}).has(t.local_id()) and t.supplies==[0,1,0] and not t.my_map.is_empty()):failed("Join and data");return
	await create_timer(1).timeout
	print("Hero ",hero().name," supplies ",t.supplies, " known ",t.Regional.known(t.frame,t.Sim.Landmarks.POINTS[0]), " chart ",t.frame.chart)
	if not t.Regional.known(t.frame,t.Sim.Landmarks.POINTS[0]):failed("Unknown");return
	print("PASS: actual cold resume with known Skybreak, same hero and resin")
	await g.send_key_qa(KEY_ESCAPE)
	if not await wait_for(func():return not t.running and not is_instance_valid(t.local_root)):failed("Exit");return
	await process_frame
	if not g.press_menu_button("Play local realm") or not g.press_menu_button("Continue local hero"):failed("Second resume");return
	if not await wait_for(func():return t.joined and t.frame.get("players",{}).has(t.local_id()) and hero().name=="Orin" and t.supplies==[0,1,0] and t.Regional.known(t.frame,t.Sim.Landmarks.POINTS[0])):failed("Second resume data");return
	print("PASS: same-process local shutdown and resume retained Orin, resin and map")
	await g.send_key_qa(KEY_ESCAPE)
	if not await wait_for(func():return not t.running and not is_instance_valid(t.local_root)):failed("Exit again");return
	quit()
