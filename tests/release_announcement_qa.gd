extends "open_reach_qa.gd"
const Release=preload("res://release_info.gd")
const Protocol=preload("res://trial_protocol.gd")

func run():
	var args:=OS.get_cmdline_user_args()
	if args.is_empty() or args[0]!="--isolated-local-qa" or FileAccess.file_exists("user://radical_origin_realm_keys.json"): failed("Fresh isolated QA required");return
	if args.size()==2: shots=args[1]
	if Release.read(Release.packet())!=Release.BUILD or not Protocol.decode_map(Release.packet()).is_empty(): failed("Release or legacy decode");return
	for pin in [[Release.FEATURE],[Release.FEATURE,-1],[Release.FEATURE,1000000000],[370141,1],[Release.FEATURE,3015,0]]:
		if Release.read(PackedInt32Array(pin))!=-1: failed("Malformed announcement");return
	if not Release.status(-1).contains("unreported") or not Release.services(false,false).contains("unavailable"): failed("Legacy messaging");return
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.legacy_saves=true
	g.main_menu()
	t=g.trial
	if not g.press_menu_button("Play local realm"): failed("Title");return
	t.name_entry.text="Vesper"
	t.race_entry.select(1)
	t.style_entry.select(1)
	if not g.press_menu_button("Enter Waystation"): failed("Creation");return
	if not await wait_for(func():return t.joined and t.realm_build==Release.BUILD and t.field_mask>=0 and t.frame.has("story") and t.player_art.has(t.local_id())): failed("No build advertisement");return
	await look_at_site(t.Sim.STEWARD,"Waystation")
	if not await walk_to(t.Sim.STEWARD): failed("Walk to steward");return
	await g.send_key_qa(KEY_E)
	if not await wait_for(func():return hero().commission_active): failed("Commission");return
	if not await walk_to(t.Sim.LUMEN_NODES[0]): failed("Walk to stone");return
	await g.send_key_qa(KEY_E)
	if not await wait_for(func():return hero().ore==1): failed("Gather");return
	await g.send_key_qa(KEY_I)
	await photo("Version")
	await g.send_key_qa(KEY_ESCAPE)
	await g.send_key_qa(KEY_ESCAPE)
	if not await wait_for(func():return not t.running and not is_instance_valid(t.local_root)): failed("Exit");return
	if t.realm_build!=-1: failed("Build retained between sessions");return
	if not g.press_menu_button("Play local realm") or not g.press_menu_button("Continue local hero"): failed("Resume");return
	if not await wait_for(func():return t.joined and t.realm_build==Release.BUILD and t.field_mask>=0 and t.frame.has("story") and t.player_art.has(t.local_id())): failed("Readvertisement");return
	if hero().name!="Vesper" or hero().ore!=1 or not hero().commission_active: failed("Identity or progress");return
	await g.send_key_qa(KEY_I)
	await photo("ResumedVersion")
	await g.send_key_qa(KEY_ESCAPE)
	await g.send_key_qa(KEY_ESCAPE)
	if not await wait_for(func():return not t.running): failed("Leave");return
	print("PASS: old map decoder ignores announcement, malformed values rejected, fresh hero real inputs and retained ore, realm version cleared and readvertised after rejoin")
	g.queue_free()
	await create_timer(.35).timeout
	quit()
