extends "open_reach_qa.gd"
## Travel approach may be staged only for screenshots. Full headless path
## walks every leg, including three separate shared veins.
func journey(site:Vector3,reach:=1.5)->bool:
	if not shots.is_empty() and hero().p.distance_to(site)>80.:
		t.local_server.sim.players[t.local_id()].p=site+Vector3(0,0,5.)
		if not await wait_for(func():return hero().p.distance_to(site)<6.): return false
	return await walk_to(site,reach)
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
	t.name_entry.text="Sable"
	t.race_entry.select(2)
	t.style_entry.select(2)
	if not g.press_menu_button("Enter Waystation"): failed("Creation");return
	if not await wait_for(func():return t.joined and t.field_mask>=0 and t.frame.has("chart") and t.player_art.has(t.local_id())): failed("Capability or join");return
	var site:Vector3=t.Sim.Camps.POINTS[0]
	var keeper:Vector3=site+t.Sim.Camps.KEEPER_OFFSET
	if shots.is_empty() and not await walk_to(Vector3(133,0,-92),3.): failed("Waystation approach");return
	if not await journey(keeper): failed("Keeper approach");return
	if not t.prompt().contains("Accept Lumen Commission"): failed("Keeper prompt "+t.prompt());return
	await look_at_site(keeper,"Keeper")
	await g.send_key_qa(KEY_E)
	if not await wait_for(func():return hero().commission_active and t.current_route()=="commission"): failed("Accept or tracking");return
	for j in range(3):
		if t.route().get("p") is Vector3 or not t.route().line.contains("crystal"): failed("Gathering should use environmental clues");return
		var idx:=j
		var vein:Vector3=t.Sim.FieldJobs.point(idx)
		if not await journey(vein): failed("Vein approach");return
		await look_at_site(vein,"Gather"+str(j))
		if not t.prompt().contains("Gather Lumenstone"): failed("Gather prompt "+t.prompt());return
		await g.send_key_qa(KEY_E)
		if not await wait_for(func():return hero().ore==j+1 and t.field_mask&(1<<idx)): failed("Harvest or shared state");return
	await g.send_key_qa(KEY_I)
	await photo("Materials")
	await g.send_key_qa(KEY_ESCAPE)
	var forge:Vector3=site+t.Sim.Camps.FORGE_OFFSET
	if t.route().get("p")!=forge or not await journey(forge): failed("Forge guidance");return
	await look_at_site(forge,"Forge")
	await g.send_key_qa(KEY_E)
	if not await wait_for(func():return hero().seal==1 and hero().ore==0): failed("Craft");return
	await g.send_key_qa(KEY_I)
	await photo("Seal")
	await g.send_key_qa(KEY_ESCAPE)
	if t.route().get("p")!=keeper or not await journey(keeper): failed("Delivery guidance");return
	await g.send_key_qa(KEY_E)
	if not await wait_for(func():return hero().commissions==1 and hero().aether==1 and not hero().commission_active): failed("Delivery");return
	await photo("Delivery")
	await g.send_key_qa(KEY_ESCAPE)
	if not await wait_for(func():return not t.running and not is_instance_valid(t.local_root)): failed("Exit");return
	if not g.press_menu_button("Play local realm") or not g.press_menu_button("Continue local hero"): failed("Resume");return
	if not await wait_for(func():return t.joined and t.field_mask>=0 and t.frame.has("chart") and t.player_art.has(t.local_id())): failed("Rejoin");return
	if hero().name!="Sable" or hero().commissions!=1 or hero().aether!=1 or hero().seal!=0 or not t.Regional.known(t.frame,site): failed("Saved progress");return
	await g.send_key_qa(KEY_I)
	await photo("Resumed")
	await g.send_key_qa(KEY_ESCAPE)
	await g.send_key_qa(KEY_ESCAPE)
	if not await wait_for(func():return not t.running): failed("Leave");return
	print("PASS: new hero walked to camp, accepted optional job, guided to 3 separate shared veins, bag, crafted seal, delivered, rejoined and retained balance, Ward and fog")
	g.queue_free()
	await create_timer(.35).timeout
	quit()
