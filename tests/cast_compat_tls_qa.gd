extends "open_reach_qa.gd"
## Concurrent real clients, prior Windows data on the warrior and candidate
## Windows data on the pure-support cleric. Both use normal input/menu paths.
func run():
	var args:=OS.get_cmdline_user_args()
	if args.size()!=4 or args[0]!="--isolated-local-qa" or not OS.get_environment("XDG_DATA_HOME").contains("hunt-support-tls-client-"): failed("Isolated TLS QA required");return
	var mode:=args[1];var name_:String=args[2];var build:=int(args[3]);var tank:=name_=="Rook"
	g=load("res://main.tscn").instantiate();root.add_child(g);t=g.trial
	t.entry_path="user://test.server";t.hosted_origin="wss://localhost:24781"
	if not g.press_menu_button("Start Game") or not is_instance_valid(t.pass_field): failed("TLS sign in");return
	t.pass_field.text=FileAccess.get_file_as_string("user://test.pass").strip_edges()
	if not g.press_menu_button("Sign in"): failed("Admission");return
	if not await wait_for(func():return not t.running and not t.selected_hero.is_empty()) or t.selected_hero.name!=name_: failed("Select existing hero");return
	if not g.press_menu_button("Enter Eldryth"): failed("Enter");return
	if not await wait_for(func():return t.joined and t.realm_build==build and t.supplies.size()==3 and hero().has("armor") and hero().has("weapon_choice")): failed("Progression");return
	await create_timer(1.3).timeout
	if hero().armor!=([3,1] if tank else [2,2]) or hero().weapon_choice!=([3,1] if tank else [2,2]) or hero().commissions!=2: failed("Identity gear");return
	var home:Vector3=t.Sim.HUNTS[0]
	if mode=="hunt":
		if hero().aether!=0 or t.supplies!=[0,0,0]: failed("Initial rewards");return
		var staging:=home+Vector3(0,0,6)
		if not await walk_to(staging,1.6): failed("Meet at hunt");return
		if not await wait_for(func():return t.frame.players.values().any(func(p):return p.name!=name_ and p.p.distance_to(staging)<4.)): failed("Friend not at same hunt");return
		if tank:
			if not await walk_to(home,2.0): failed("Melee approach");return
			await g.send_key_qa(KEY_TAB)
			var struck:=false
			for i in range(25):
				t.input_event(g.qa_key(KEY_1))
				await create_timer(.1).timeout
				if t.last_combat_report.get("result",-1)==t.Sim.Report.DAMAGE: struck=true;break
			if not struck: failed("Tank basic strike");return
			# Do not deliberately fail mechanics in actual play; this QA waits
			# for one real incoming attack so that healing has work to do.
			if not await wait_for(func():return hero().hp<hero().max_hp-5.): failed("No real wound "+str(hero().hp)+" / "+str(hero().max_hp));return
			var injured:float=hero().hp
			var flag:=FileAccess.open(OS.get_environment("RO_QA_WOUND_READY"),FileAccess.WRITE)
			flag.store_string("wound observed after attack");flag.close()
			if not await wait_for(func():return hero().hp>injured+4.): failed("Friend's pulse did not heal");return
			for i in range(100):
				if hero().aether==1: break
				if hero().hp<=0: failed("Tank downed");return
				t.input_event(g.qa_key(KEY_1))
				t.input_event(g.qa_key(KEY_2))
				await create_timer(.21).timeout
		else:
			# New client observes a cast aimed at the warrior while its own
			# character stands outside the marked footprint. Legacy client
			# loads this same fixture without needing the new script.
			if t.Release.BUILD>=3056:
				var caster=load("res://enemy_cast_readout.gd")
				await g.send_key_qa(KEY_TAB)
				if not await wait_for(func():return not caster.describe(t.selected_target(),hero().p).is_empty()): failed("New client never saw an acknowledged cast");return
				var cue:Dictionary=caster.describe(t.selected_target(),hero().p)
				if cue.name.is_empty() or cue.seconds<=0.: failed("Mixed-version cast readout");return
				print("PASS: current client sees ",cue.name," / ",cue.hint," with previous client in same fight")
			# The only combat action this healer ever sends is key 6.
			if not await wait_for(func():return FileAccess.file_exists(OS.get_environment("RO_QA_WOUND_READY")) and t.frame.players.values().any(func(p):return p.name=="Rook" and p.hp>0 and p.hp<p.max_hp-5.)): failed("No injured ally");return
			await g.send_key_qa(KEY_6)
			if not await wait_for(func():return t.last_combat_report.get("skill",0)==t.Sim.Kit.ALTERNATE and t.last_combat_report.get("result",-1)==t.Sim.Report.CAST): failed("Acknowledged pure healing");return
			for i in range(75):
				if hero().aether==1: break
				if hero().power<=0: t.input_event(g.qa_key(KEY_6))
				await create_timer(.28).timeout
		if not await wait_for(func():return hero().aether==1 and t.near_loot.size()==1): failed("Personal hunt reward "+name_+" "+str(hero().aether));return
		var at:Vector3=t.near_loot.values()[0].p
		if not await walk_to(at,1.8): failed("Personal salvage approach");return
		await g.send_key_qa(KEY_E)
		if not await wait_for(func():return t.supplies==[0,1,0] and t.near_loot.is_empty()): failed("Personal salvage");return
		print("PASS: ",name_," co-op real inputs, Aether ",hero().aether,", XP ",t.advancement[0],", resin ",t.supplies[1],", client ",preload("res://release_info.gd").BUILD)
	elif mode=="verify" and build==3055:
		if hero().aether!=0 or t.supplies!=[0,0,0]: failed("Prior state");return
	else:
		if hero().aether!=1 or t.supplies[1]!=(2 if mode=="forward" else 1) or not t.near_loot.is_empty(): failed("Recovered acknowledged hunt reward");return
		if mode=="recover":
			if not await walk_to(t.Sim.Herbs.point(Vector2i(-1,0) if tank else Vector2i(0,-1)),1.8): failed("Recovery gather");return
			await g.send_key_qa(KEY_E)
			if not await wait_for(func():return t.supplies[1]==2): failed("Recovery reward");return
	print("PASS: ",mode," realm ",build,", same ",name_," and progression")
	await g.send_key_qa(KEY_ESCAPE)
	if not await wait_for(func():return not t.running): failed("Exit");return
	await create_timer(.5).timeout
	g.queue_free();await process_frame;quit()
