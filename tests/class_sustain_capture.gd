extends "open_reach_qa.gd"
## Full local realm journey using normal movement/actions and disposable saves.

func gather(c:Vector2i,index:int)->bool:
	if not await walk_to(t.Sim.Herbs.point(c),1.7): return false
	var before:int=t.supplies[index]
	await g.send_key_qa(KEY_E)
	return await wait_for(func():return t.supplies[index]==before+1)

func forge_tonic()->bool:
	if not await walk_to(t.Sim.WORKSHOP,1.7): return false
	await g.send_key_qa(KEY_I)
	await create_timer(.35).timeout
	t.try_brew()
	if not await wait_for(func():return t.supplies==[0,0,1]): return false
	await photo("Prepared-Tonic")
	await g.send_key_qa(KEY_ESCAPE)
	return true

func run():
	var args:=OS.get_cmdline_user_args()
	if not "--isolated-local-qa" in args or not OS.get_environment("XDG_DATA_HOME").contains("sustain-capture-") or FileAccess.file_exists("user://radical_origin_realm_keys.json"):
		failed("Fresh isolated QA required");return
	if args.size()==2: shots=args[1]
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.legacy_saves=true
	g.main_menu()
	t=g.trial
	if not g.press_menu_button("Play local realm"): failed("Start");return
	t.name_entry.text="Rook"
	t.race_entry.select(1)
	t.style_entry.select(0)
	if not g.press_menu_button("Enter Waystation"): failed("Create");return
	if not await wait_for(func():return t.joined and t.realm_build==t.Release.BUILD and t.supplies==[0,0,0] and hero().style==0): failed("Join");return
	await create_timer(.65).timeout
	await photo("Warrior-Arrival")
	# The reachable starter plants teach the real recipe through play.
	if not await gather(Vector2i(0,0),0): failed("First Dawnleaf");return
	if not await gather(Vector2i(-1,0),1): failed("Sunresin");return
	if not await gather(Vector2i(-1,-1),0): failed("Second Dawnleaf");return
	if not await forge_tonic(): failed("First tonic");return
	# Approach a real Rootguard and use the normal target/action controls. The
	# first warned hit is allowed through, proving Brace is not a heal. The
	# single prepared tonic then restores health and is consumed exactly once.
	var home:Vector3=t.Sim.HUNTS[0]
	if not await walk_to(Vector3(8,0,22),2.0) or not await walk_to(Vector3(-26,0,25),2.0): failed("Hunt trail");return
	if not await walk_to(home,6.0): failed("Hunt approach");return
	if not await wait_for(func():return t.frame.foes.values().any(func(e):return e.profile.id=="forest" and e.p.distance_to(home)<13.0)): failed("Rootguard spawn");return
	await g.send_key_qa(KEY_TAB)
	if t.selected_target().is_empty(): failed("Target");return
	var started_hp:float=hero().hp
	var drank:=false
	var guarded:=false
	var captured:=false
	var balance:int=hero().aether
	for j in range(180):
		if hero().aether>balance: break
		if hero().hp<=0: failed("Defeated");return
		var selected:Dictionary=t.selected_target()
		if selected.is_empty():
			await g.send_key_qa(KEY_TAB)
			selected=t.selected_target()
		var cast:Dictionary=selected.get("cast",{})
		if not cast.is_empty() and not captured:
			var diff:Vector3=selected.p-hero().p
			t.yaw=atan2(-diff.x,-diff.z)-.25
			t.pitch=3.4
			t.distance=9.0
			await photo("Warned-Rootguard")
			captured=true
		if hero().hp<started_hp-1.0 and not drank:
			var damaged:float=hero().hp
			await g.send_key_qa(KEY_5)
			if not await wait_for(func():return t.supplies[2]==0 and hero().hp>damaged): failed("Tonic consumption");return
			drank=true
		elif drank and not cast.is_empty() and float(selected.get("wind",2.0))<.55 and hero().heal<=0 and not guarded:
			var hp_before:float=hero().hp
			await g.send_key_qa(KEY_3)
			if not await wait_for(func():return hero().invuln>.2 and hero().hp==hp_before): failed("Brace");return
			await photo("Warrior-Brace")
			guarded=true
		# Hold damage until the recovery/defense loop is demonstrated. During
		# the tonic cooldown, deliberate dodges keep the wait survivable.
		if drank and not guarded and not cast.is_empty() and float(selected.get("wind",2.0))<.28: t.input_event(g.qa_key(KEY_SHIFT))
		if guarded:
			t.input_event(g.qa_key(KEY_1))
			t.input_event(g.qa_key(KEY_2))
		await create_timer(.20).timeout
	if hero().aether<=balance or not drank or not guarded or not captured: failed("Combat outcome: aether %d/%d drank %s guarded %s captured %s hp %.1f"%[hero().aether,balance,drank,guarded,captured,hero().hp]);return
	print("PASS: natural warned combat damaged Warrior, consumed one tonic, timed Brace and earned reward")
	# Revisit the same renewable plants after the fight. The elapsed journey
	# exceeds their authoritative reform time; make a second tonic and retain it.
	if not await walk_to(Vector3(-26,0,25),2.0): failed("Return trail");return
	if not await gather(Vector2i(0,0),0): failed("Regrown Dawnleaf");return
	if not await gather(Vector2i(-1,0),1): failed("Regrown Sunresin");return
	if not await gather(Vector2i(-1,-1),0): failed("Regrown second Dawnleaf");return
	if not await forge_tonic(): failed("Second tonic");return
	await g.send_key_qa(KEY_ESCAPE)
	if not await wait_for(func():return not t.running and not is_instance_valid(t.local_root)): failed("Leave");return
	await process_frame
	if not g.press_menu_button("Play local realm") or not g.press_menu_button("Continue local hero"): failed("Resume");return
	if not await wait_for(func():return t.joined and hero().name=="Rook" and hero().style==0 and hero().aether>balance and t.supplies==[0,0,1]): failed("Persistent resume");return
	await g.send_key_qa(KEY_I)
	await create_timer(.4).timeout
	await photo("Warrior-Resume")
	await g.send_key_qa(KEY_ESCAPE)
	await g.send_key_qa(KEY_ESCAPE)
	if not await wait_for(func():return not t.running): failed("Final exit");return
	print("PASS: creation, gathering, brewing, damage, exact tonic use, class guard, combat reward, second brew, exit and resume with same Warrior and tonic")
	g.queue_free()
	await create_timer(.4).timeout
	quit()
