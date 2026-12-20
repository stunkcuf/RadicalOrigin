extends "open_reach_qa.gd"
const Read=preload("res://enemy_cast_readout.gd")

func run():
	if not "--isolated-local-qa" in OS.get_cmdline_user_args() or not OS.get_environment("XDG_DATA_HOME").contains("cast-readout-live-") or FileAccess.file_exists("user://radical_origin_realm_keys.json"): failed("Fresh isolated QA required");return
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.legacy_saves=true
	g.main_menu()
	t=g.trial
	if not g.press_menu_button("Play local realm"): failed("Local entry");return
	t.name_entry.text="Ember"
	t.race_entry.select(0)
	t.style_entry.select(0)
	if not g.press_menu_button("Enter Waystation"): failed("Create");return
	if not await wait_for(func():return t.joined and t.realm_build==t.Release.BUILD and t.frame.players.has(t.local_id())): failed("Join");return
	# Real WASD input and Tab, no authority fixtures for health or coordinates.
	if not await walk_to(t.Sim.HUNTS[0],3.5): failed("Approach");return
	if not await wait_for(func():return t.frame.foes.values().any(func(e):return e.p.distance_to(t.Sim.HUNTS[0])<7.)): failed("Natural encounter");return
	var id:int=0
	for e in t.frame.foes.values():
		if e.p.distance_to(t.Sim.HUNTS[0])<7.: id=e.id;break
	for i in range(10):
		await g.send_key_qa(KEY_TAB)
		if t.target_id==id: break
	if id==0 or t.target_id!=id: failed("Target");return
	if not await wait_for(func():return not Read.describe(t.selected_target(),hero().p).is_empty()): failed("Actual cast");return
	var foe:Dictionary=t.selected_target()
	var first:=Read.describe(foe,hero().p)
	var sequence:int=foe.sequence
	if first.name.is_empty() or not first.inside or first.seconds<=0. or first.fraction<=0.: failed("Actual geometry");return
	if not await wait_for(func():
		var e:Dictionary=t.selected_target()
		var next:=Read.describe(e,hero().p)
		return not next.is_empty() and e.sequence==sequence and next.seconds<first.seconds
	): failed("Countdown on later authority snapshot");return
	print("PASS: genuine ",first.name," shown for selected ",t.Sim.Target.name_for(foe,t.frame.phase)," • ",first.hint)
	# Clear the selection mid-fight and verify the panel's source vanishes.
	await g.send_key_qa(KEY_X)
	if not await wait_for(func():return t.selected_target().is_empty()): failed("Clear target");return
	if not Read.describe(t.selected_target(),hero().p).is_empty(): failed("Stale selected cast");return
	await g.send_key_qa(KEY_ESCAPE)
	if not await wait_for(func():return not t.running): failed("Leave");return
	g.queue_free()
	await process_frame
	print("PASS: actual input, acknowledged selected-foe cast, decreasing countdown, cleared selection and exit")
	quit()
