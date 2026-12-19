extends "open_reach_qa.gd"
## Stage long travel legs only in an isolated local authority, then use
## ordinary keys, actual map packets, rendering, inventory and reconnect.
func stage(at:Vector3)->bool:
	t.local_server.sim.players[t.local_id()].p=at
	return await wait_for(func():return hero().p.distance_to(at)<.2)

func run():
	var args:=OS.get_cmdline_user_args()
	if not "--isolated-local-qa" in args or FileAccess.file_exists("user://radical_origin_realm_keys.json"): failed("Fresh isolated QA");return
	if args.size()==2: shots=args[1]
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.legacy_saves=true
	g.main_menu()
	t=g.trial
	if not g.press_menu_button("Play local realm"): failed("Title");return
	t.name_entry.text="Aster"
	t.race_entry.select(2)
	t.style_entry.select(2)
	if not g.press_menu_button("Enter Waystation"): failed("Creation");return
	if not await wait_for(func():return t.joined and t.realm_build==3017 and t.player_art.has(t.local_id()) and t.frame.has("story")): failed("Join/version");return
	if t.outpost_art.deposits[0].root.visible: failed("Quest-only resource before mission");return
	if not await walk_to(t.Sim.STEWARD): failed("Steward");return
	await g.send_key_qa(KEY_E)
	if not await wait_for(func():return hero().commission_active and t.outpost_art.deposits[0].root.visible): failed("Quest resource not displayed");return
	var forest:Vector3=t.Sim.Land.SITES[1]+t.Sim.Land.Sites.REST
	if not await stage(forest) or not await wait_for(func():return t.frame.get("towns",0)&2): failed("Discover Mystic Forest");return
	var bridge:=Vector3(t.Sim.Land.Wild.Bridge.X,0,t.Sim.Land.Wild.Bridge.Z+35.)
	if not await stage(bridge): failed("Bridge approach");return
	t.yaw=0.;t.pitch=3.0;t.distance=12.
	await create_timer(.8).timeout
	await photo("BellstoneBridge")
	if not await walk_to(bridge-Vector3(0,0,45.),2.): failed("Walk bridge");return
	var source:=Vector3(-1042.83,0,-1665.92)
	var cell:Vector2i
	var found:=false
	for j in range(1,30):
		var p:=source.lerp(forest,float(j)/30.)
		for c in t.Sim.Veins.nearby(p):
			var pos:Vector3=t.Sim.Veins.point(c)
			if pos.distance_to(source)<500. and t.Sim.Ecology.candidates(pos,t.Sim.HUNTS+t.Sim.WildEncounters.HOMES+t.Sim.WildEncounters.PATROL_HOMES).size()>0:
				cell=c;found=true;break
		if found: break
	if not found: failed("No vein/encounter");return
	var pos:Vector3=t.Sim.Veins.point(cell)
	if not await stage(pos+Vector3(0,0,4.5)) or not await wait_for(func():return t.near_veins.has(cell) and t.outpost_art.local_veins.has(cell)): failed("New local vein replication");return
	await look_at_site(pos,"WildernessVein")
	if not await walk_to(pos,1.8): failed("Vein approach");return
	if not t.prompt().contains("Gather"): failed("Vein prompt: "+t.prompt());return
	await g.send_key_qa(KEY_E)
	if not await wait_for(func():return hero().ore==1 and t.player_art[t.local_id()].get_meta("pose_kind","")=="gather"): failed("Real gather pose/reward");return
	await photo("Gathering")
	if not await wait_for(func():return t.near_veins.get(cell,false)): failed("Depletion");return
	await g.send_key_qa(KEY_I)
	await photo("Bag")
	await g.send_key_qa(KEY_ESCAPE)
	# Stage a safe nearby ledge, then the actual player chooses recall.
	var safe:=source+Vector3(0,0,65)
	if not await stage(safe): failed("Return approach");return
	await create_timer(.5).timeout
	for i in range(12):
		if t.frame.foes.values().all(func(e):return e.p.distance_to(hero().p)>=t.Sim.Recall.SAFE_DISTANCE+3.): break
		safe+=Vector3(28,0,0)
		if not await stage(safe): failed("Safe ledge");return
		await create_timer(.2).timeout
	await g.send_key_qa(KEY_U)
	if not t.gear_notice.contains("Return"): failed("Recall confirmation");return
	await photo("ReturnPrompt")
	await g.send_key_qa(KEY_U)
	if not await wait_for(func():return hero().p.distance_to(forest)<2. and t.gear_notice.contains("Returned")): failed("Recall transaction: "+t.gear_notice);return
	await create_timer(.8).timeout
	await photo("Returned")
	await g.send_key_qa(KEY_ESCAPE)
	if not await wait_for(func():return not t.running and not is_instance_valid(t.local_root)): failed("Exit");return
	if not g.press_menu_button("Play local realm") or not g.press_menu_button("Continue local hero"): failed("Resume");return
	if not await wait_for(func():return t.joined and t.frame.has("story") and t.player_art.has(t.local_id())): failed("Readmit");return
	if hero().p.distance_to(forest)>3. or hero().ore!=1 or hero().name!="Aster": failed("Recall/material persistence");return
	print("PASS: graphical local session with staged long legs, bridge traversal, visible eligible local vein, real gather pose and ore, U confirmation/return and same saved hero")
	await g.send_key_qa(KEY_ESCAPE)
	if not await wait_for(func():return not t.running): failed("Final exit");return
	quit()
