extends "open_reach_qa.gd"
## Real mixed-version clients through TLS, with one unconsenting spectator.
func flag(name_:String):
	var f:=FileAccess.open(OS.get_environment("RO_RELAY_FLAGS").path_join(name_),FileAccess.WRITE)
	f.store_string("ok")
func has_flag(name_:String)->bool:
	return FileAccess.file_exists(OS.get_environment("RO_RELAY_FLAGS").path_join(name_))
func wait_flag(name_:String,seconds:=35)->bool:
	for i in range(seconds*4):
		if has_flag(name_):return true
		await create_timer(.25).timeout
	return false
func run():
	var args:=OS.get_cmdline_user_args()
	if args.size()!=4 or args[0]!="--isolated-local-qa" or not OS.get_environment("XDG_DATA_HOME").contains("departure-tls-client-"):failed("Isolated TLS QA required");return
	var phase:=args[1];var name_:String=args[2];var build:=int(args[3])
	var spectator:=name_=="Cedar";var rook:=name_=="Rook"
	g=load("res://main.tscn").instantiate();root.add_child(g);t=g.trial
	t.entry_path="user://test.server";t.hosted_origin="wss://localhost:24781"
	if not g.press_menu_button("Start Game") or not is_instance_valid(t.pass_field):failed("Entry");return
	t.pass_field.text=FileAccess.get_file_as_string("user://test.pass").strip_edges()
	if not g.press_menu_button("Sign in"):failed("Sign in");return
	if not await wait_for(func():return not t.running and not t.selected_hero.is_empty()) or t.selected_hero.name!=name_:failed("Identity");return
	if not g.press_menu_button("Enter Eldryth"):failed("Enter");return
	if not await wait_for(func():return t.joined and t.realm_build==build and t.supplies.size()==3 and hero().has("armor") and hero().has("weapon_choice") and t.advancement.size()==4):failed("Join");return
	var won:bool=not spectator and phase in ["cold","recovery","forward"]
	var partial:bool=rook and phase=="forward"
	if hero().clears!=int(won) or hero().commissions!=2 or hero().armor!=[3,2] or hero().weapon_choice!=[1,1] or t.advancement!=[220 if won else 130,0,1,0] or hero().aether!=(3 if won else 0) or hero().ore!=int(partial) or hero().commission_active!=partial:failed("Durable fields");return
	if phase=="upgrade":
		if not await walk_to(t.Sim.TRIAL_GATE,1.7):failed("Gate approach");return
		flag(name_+"gate")
		for n in ["Rook","Aster","Cedar"]:
			if not await wait_flag(n+"gate"):failed("Partner absent");return
		if not await wait_for(func():return t.frame.players.size()==3 and t.frame.players.values().all(func(p):return p.p.distance_to(t.Sim.TRIAL_GATE)<t.Sim.GATE_REACH)):failed("Real gate roster");return
		if spectator:
			if not await wait_for(func():return t.frame.world_counts==[1,0,2,0,0]):failed("Unready witness blocked departure");return
			if t.frame.phase!="outpost" or hero().trial_opted or hero().clears!=0 or t.frame.players.size()!=1:failed("Spectator transferred or awarded");return
			flag("spectator_stayed")
			if not await wait_flag("Rookwon",180) or not await wait_flag("Asterwon",20):failed("Teammates did not win");return
			if hero().clears!=0 or hero().aether!=0 or t.advancement!=[130,0,1,0]:failed("Reward leaked to spectator");return
			print("PASS: unready Cedar at same gate remained in Waystation without reward")
		else:
			if rook:
				if not t.prompt().contains("8s for friends"):failed("New ready prompt: "+t.prompt());return
				await g.send_key_qa(KEY_E)
				if not await wait_for(func():return hero().trial_opted):failed("First ready");return
				flag("first_ready")
				await create_timer(2.).timeout
				if t.frame.phase!="outpost" or not hero().trial_opted or not t.prompt().contains("departing shortly"):failed("Grace window / prompt");return
			else:
				if not await wait_flag("first_ready"):failed("First ready absent");return
				await create_timer(2.5).timeout
				await g.send_key_qa(KEY_E)
				if not await wait_for(func():return hero().trial_opted):failed("Join ready cohort old client");return
			if not await wait_for(func():return t.frame.phase=="wave" and t.frame.world_counts==[1,0,2,0,0] and t.frame.players.size()==2):failed("Cohort departure");return
			if not await wait_flag("spectator_stayed"):failed("No spectator proof");return
			print("PASS: ",name_," entered same two-hero trial before spectator; server roster excludes Cedar")
			# Actual existing combat bot uses directional/action intents and
			# relay pads, no direct state mutation, teleport or reward grant.
			var deadline:=Time.get_ticks_msec()+165000
			while Time.get_ticks_msec()<deadline and t.frame.phase not in ["victory","defeat","outpost"]:
				t.bot_input()
				await create_timer(.05).timeout
			if t.frame.phase!="victory":failed("Trial did not clear: "+t.frame.phase);return
			if not await wait_for(func():return hero().clears==1 and hero().aether==3 and t.advancement==[220,0,1,0]):failed("Durable victory receipt");return
			flag(name_+"won")
			print("PASS: ",name_," cleared actual three-wave trial with shared relay objectives; earned 3 Aether and 90 XP")
			await g.send_key_qa(KEY_E)
			if not await wait_for(func():return t.frame.phase=="outpost" and hero().clears==1):failed("Return");return
	elif phase=="recovery" and rook:
		if not await walk_to(t.Sim.STEWARD):failed("Recovery steward");return
		await g.send_key_qa(KEY_E)
		if not await wait_for(func():return hero().commission_active):failed("Recovery accept");return
		if not await walk_to(t.Sim.LUMEN_NODES[0]):failed("Recovery Lumenstone");return
		await g.send_key_qa(KEY_E)
		if not await wait_for(func():return hero().ore==1):failed("Recovery reward");return
	print("PASS: ",phase," ",name_," exact progression, authority ",build)
	await g.send_key_qa(KEY_ESCAPE)
	if not await wait_for(func():return not t.running):failed("Orderly leave");return
	g.queue_free();await process_frame;quit()
