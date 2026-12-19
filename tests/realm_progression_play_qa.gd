extends "open_reach_qa.gd"
## Actual input/ENet scene in a disposable local authority; no ledger seeding.
func run():
	var args:=OS.get_cmdline_user_args()
	if not "--isolated-local-qa" in args or FileAccess.file_exists("user://radical_origin_realm_keys.json"): failed("Fresh isolated data required");return
	if args.size()==2: shots=args[1]
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.legacy_saves=true
	g.main_menu()
	t=g.trial
	for journey in range(2):
		if not g.press_menu_button("Play local realm"): failed("Local entry");return
		if journey==0:
			t.name_entry.text="Aelia"
			t.race_entry.select(4)
			t.style_entry.select(1)
		if not g.press_menu_button("Enter Waystation" if journey==0 else "Continue local hero"): failed("Enter");return
		if not await wait_for(func():return t.joined and t.player_art.has(t.local_id()) and t.advancement.size()==4): failed("Progressive join");return
		await create_timer(.6).timeout
		if journey==0:
			if t.advancement!=[0,0,0,0]: failed("New progression");return
			for i in range(2):
				await create_timer(.65).timeout
				if not await walk_to(t.Sim.STEWARD): failed("Steward");return
				await g.send_key_qa(KEY_E)
				if not await wait_for(func():return hero().commission_active): failed("Accept");return
				for j in range(3):
					if not await walk_to(t.Sim.LUMEN_NODES[j]): failed("Lumenstone");return
					await g.send_key_qa(KEY_E)
					if not await wait_for(func():return hero().ore==j+1): failed("Gather "+str(j));return
				if not await walk_to(t.Sim.WORKSHOP): failed("Forge");return
				await g.send_key_qa(KEY_E)
				if not await wait_for(func():return hero().seal==1 and int(t.advancement[0])==i*65+15): failed("Craft XP");return
				if t.armory_open: await g.send_key_qa(KEY_ESCAPE)
				if not await walk_to(t.Sim.STEWARD): failed("Return");return
				await g.send_key_qa(KEY_E)
				if not await wait_for(func():return hero().commissions==i+1 and int(t.advancement[0])==(i+1)*65): failed("Delivery XP");return
				print("PASS: commission ",i+1," XP ",t.advancement[0])
			await photo("01-level-up")
			await g.send_key_qa(KEY_K)
			if not t.skill_view or not t.armory_open or t.Sim.Progress.points(t.advancement)!=1: failed("Skill sheet");return
			await photo("02-unspent-point")
			await g.send_key_qa(KEY_1)
			if not await wait_for(func():return t.advancement==[130,1,0,0]): failed("Authority training");return
			await g.send_key_qa(KEY_2)
			await create_timer(.4).timeout
			if t.advancement!=[130,1,0,0]: failed("Overspent");return
			await photo("03-trained")
			await g.send_key_qa(KEY_ESCAPE)
		else:
			if hero().name!="Aelia" or hero().commissions!=2 or t.advancement!=[130,1,0,0]: failed("Cold realm reopen lost advancement");return
			await g.send_key_qa(KEY_K)
			await photo("04-resumed")
			await g.send_key_qa(KEY_ESCAPE)
		await g.send_key_qa(KEY_ESCAPE)
		if not await wait_for(func():return not t.running and not is_instance_valid(t.local_root)): failed("Exit");return
		await process_frame
	print("PASS: actual client input, two commission loops, 130 committed XP, level 2, trained rank, overspend blocked, same identity and rank after local authority shutdown/reopen")
	g.queue_free()
	await process_frame
	quit()
