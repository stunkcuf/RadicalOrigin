extends "open_reach_qa.gd"
## Real local client and authority. Graphical screenshots stage only the
## long travel legs; fighting, forge reach, input, saving and resume are real.
func journey(site:Vector3,reach:float)->bool:
	if shots.is_empty(): return await walk_to(site,reach)
	t.local_server.sim.players[t.local_id()].p=site+Vector3(0,0,reach+2.)
	if not await wait_for(func():return hero().p.distance_to(site)<reach+3.): return false
	return await walk_to(site,reach)

func fight(site:Vector3)->bool:
	if not await journey(site,4.8): return false
	var before:int=hero().aether
	for j in range(150):
		if hero().aether==before+1: return true
		if hero().hp<=0: return false
		if hero().hp<75: t.input_event(g.qa_key(KEY_3))
		t.input_event(g.qa_key(KEY_2))
		t.input_event(g.qa_key(KEY_1))
		await create_timer(.22).timeout
	return false

func run():
	var args:=OS.get_cmdline_user_args()
	if not "--isolated-local-qa" in args or FileAccess.file_exists("user://radical_origin_realm_keys.json"): failed("Fresh isolated QA required");return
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
	if not g.press_menu_button("Enter Waystation"): failed("Creation");return
	if not await wait_for(func():return t.joined and t.camp_services and t.frame.has("chart") and t.player_art.has(t.local_id())): failed("Capability or Join");return
	var site:Vector3=t.Sim.Camps.POINTS[0]
	if not await fight(t.Sim.HUNTS[1]): failed("First hunt");return
	if shots.is_empty() and not await walk_to(Vector3(133,0,-92),3.): failed("Approach");return
	if not await fight(t.Sim.WildEncounters.HOMES[0]): failed("Skybreak hunt");return
	if hero().aether!=2: failed("Earned two Aether");return
	if not await journey(site+Vector3(0,0,12),1.8): failed("Camp approach");return
	await look_at_site(site,"Camp")
	if not await walk_to(site+t.Sim.Camps.REST_OFFSET,1.5): failed("Hearth");return
	await g.send_key_qa(KEY_E)
	if not await wait_for(func():return hero().hp==hero().max_hp): failed("Rest");return
	if not await walk_to(site+t.Sim.Camps.FORGE_OFFSET,1.4): failed("Forge");return
	if not t.can_use_armory() or t.can_fit_stride(): failed("Field only");return
	await g.send_key_qa(KEY_E)
	if not t.armory_open: failed("Open field forge");return
	await photo("FieldForge")
	await g.send_key_qa(KEY_1)
	if not await wait_for(func():return hero().relic==1 and hero().aether==0): failed("Forge reward");return
	await photo("Forged")
	await g.send_key_qa(KEY_ESCAPE)
	await g.send_key_qa(KEY_M)
	await photo("CampChart")
	await g.send_key_qa(KEY_M)
	await g.send_key_qa(KEY_ESCAPE)
	if not await wait_for(func():return not t.running and not is_instance_valid(t.local_root)): failed("Exit");return
	if not g.press_menu_button("Play local realm") or not g.press_menu_button("Continue local hero"): failed("Resume");return
	if not await wait_for(func():return t.joined and t.camp_services and t.frame.has("chart") and t.player_art.has(t.local_id())): failed("Rejoin");return
	if hero().name!="Kestrel" or hero().relic!=1 or hero().aether!=0 or not t.Regional.known(t.frame,site): failed("Saved reward or survey");return
	await g.send_key_qa(KEY_I)
	await photo("ResumedGear")
	await g.send_key_qa(KEY_ESCAPE)
	await g.send_key_qa(KEY_ESCAPE)
	if not await wait_for(func():return not t.running): failed("Leave");return
	print("PASS: character creation, real combat at two habitats, camp hearth, field forge UI and hotkey, spent two earned Aether, durable relic and camp survey on resume")
	g.queue_free()
	await create_timer(.35).timeout
	quit()
