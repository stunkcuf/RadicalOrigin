extends "open_reach_qa.gd"
func mask()->int:return int(t.near_relays.get(0,{}).get("mask",-1))
func run():
	if not "--isolated-local-qa" in OS.get_cmdline_user_args() or not OS.get_environment("XDG_DATA_HOME").contains("relay-puzzle-live-") or FileAccess.file_exists("user://radical_origin_realm_keys.json"):failed("Fresh isolated QA");return
	g=load("res://main.tscn").instantiate()
	root.add_child(g);g.legacy_saves=true;g.main_menu();t=g.trial
	if not g.press_menu_button("Play local realm"):failed("Local realm");return
	t.name_entry.text="Ember";t.race_entry.select(0);t.style_entry.select(1)
	if not g.press_menu_button("Enter Waystation"):failed("Create");return
	if not await wait_for(func():return t.joined and t.realm_build==t.Release.BUILD and t.supplies.size()==3):failed("Join");return
	var R=t.Sim.Relays
	if not await walk_to(R.point(0,R.WEST),1.4):failed("Real approach");return
	if not await wait_for(func():return mask()==0 and t.outpost_art.get("relays",[]).size()==3 and t.outpost_art.relays[0].root.visible):failed("Nearby state and visible art");return
	if not t.prompt().contains("Light west"):failed("West prompt");return
	await g.send_key_qa(KEY_E)
	if not await wait_for(func():return mask()==1 and t.outpost_art.relays[0].lights[0].visible):failed("West real E");return
	if not await walk_to(R.point(0,R.EAST),1.4) or not t.prompt().contains("Light east"):failed("East approach and prompt");return
	await g.send_key_qa(KEY_E)
	if not await wait_for(func():return mask()==3 and t.outpost_art.relays[0].unlocked.visible):failed("Open cache");return
	if not await walk_to(R.point(0,R.CACHE),1.4) or not t.prompt().contains("Recover your Wayfarer tonic"):failed("Cache prompt");return
	await g.send_key_qa(KEY_E)
	if not await wait_for(func():return mask()==4 and t.supplies==[0,0,1] and not t.outpost_art.relays[0].unlocked.visible):failed("Real durable salvage");return
	await g.send_key_qa(KEY_E)
	if t.supplies!=[0,0,1]:failed("Repeated reward");return
	print("PASS: actual new hero walked to Bellstone Signal Shelter, lit both posts, observed open cache, recovered one Wayfarer tonic, shared cooldown")
	await g.send_key_qa(KEY_ESCAPE)
	if not await wait_for(func():return not t.running):failed("Leave");return
	await create_timer(.65).timeout
	if not g.press_menu_button("Play local realm") or not g.press_menu_button("Continue local hero"):failed("Resume");return
	if not await wait_for(func():return t.joined and t.supplies==[0,0,1] and hero().name=="Ember"):failed("Durable reward");return
	await g.send_key_qa(KEY_ESCAPE)
	if not await wait_for(func():return not t.running):failed("Exit");return
	g.queue_free();await process_frame
	print("PASS: saved tonic retained after real exit and resume")
	quit()
