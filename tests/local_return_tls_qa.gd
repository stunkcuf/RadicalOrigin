extends "open_reach_qa.gd"
## Two actual TLS clients, one on the old pack; return to the same live
## authority through normal Start Game / Enter, then cold recovery/forward.
func flag(name_:String):
	var f:=FileAccess.open(OS.get_environment("RO_RELAY_FLAGS").path_join(name_),FileAccess.WRITE)
	f.store_string("ok")
func wait_flag(name_:String,seconds:=45)->bool:
	for i in range(seconds*4):
		if FileAccess.file_exists(OS.get_environment("RO_RELAY_FLAGS").path_join(name_)):return true
		await create_timer(.25).timeout
	return false
func enter(name_:String,build:int,first:bool)->bool:
	if not g.press_menu_button("Start Game"):return false
	if first:
		if not is_instance_valid(t.pass_field):return false
		t.pass_field.text=FileAccess.get_file_as_string("user://test.pass").strip_edges()
		if not g.press_menu_button("Sign in"):return false
	if not await wait_for(func():return not t.running and not t.selected_hero.is_empty()) or t.selected_hero.name!=name_:return false
	if not g.press_menu_button("Enter Eldryth"):return false
	return await wait_for(func():return t.joined and t.realm_build==build and t.supplies.size()==3 and hero().has("armor") and hero().has("weapon_choice") and t.advancement.size()==4)
func run():
	var args:=OS.get_cmdline_user_args()
	if args.size()!=4 or args[0]!="--isolated-local-qa" or not OS.get_environment("XDG_DATA_HOME").contains("local-return-tls-client-"):failed("Isolated TLS QA required");return
	var phase:=args[1];var name_:String=args[2];var build:=int(args[3]);var rook:=name_=="Rook"
	g=load("res://main.tscn").instantiate();root.add_child(g);t=g.trial
	t.entry_path="user://test.server";t.hosted_origin="wss://localhost:24781"
	if not await enter(name_,build,true):failed("Admission");return
	var earned:bool=rook and phase in ["cold","recovery","forward"]
	if hero().aether!=int(earned) or t.supplies!=([0,1,0] if earned else [0,0,0]) or hero().armor!=[3,2] or hero().weapon_choice!=[1,1] or t.advancement!=[155 if earned else 130,0,1,0] or hero().ore!=int(rook and phase=="forward"):failed("Durable progression");return
	if phase=="upgrade":
		var home:Vector3=t.Sim.HUNTS[0]
		if not await walk_to(home,5.5):failed("Hunt approach");return
		flag(name_+"arrived")
		if not await wait_flag(("Aster" if rook else "Rook")+"arrived"):failed("Second client missing");return
		if rook:
			if not await wait_for(func():return t.frame.foes.values().any(func(e):return e.profile.id=="forest" and e.p.distance_to(home)<12.)):failed("Forest spawn");return
			await g.send_key_qa(KEY_TAB)
			for j in range(125):
				if hero().aether==1 and t.near_loot.size()==1:break
				if hero().hp<=0:failed("Hunt downed hero");return
				t.input_event(g.qa_key(KEY_6))
				t.input_event(g.qa_key(KEY_1))
				if hero().hp<65:t.input_event(g.qa_key(KEY_3))
				await create_timer(.24).timeout
			if hero().aether!=1 or t.near_loot.size()!=1 or t.supplies!=[0,0,0]:failed("Earn real salvage");return
			var drop_id:int=t.near_loot.keys()[0]
			var at:Vector3=t.near_loot[drop_id].p
			flag("earned")
			if not await walk_to(at,1.6):failed("Approach drop");return
			# Leave without picking up; the second client stays connected.
			var previous_position:Vector3=hero().p
			var previous_hp:float=hero().hp
			await g.send_key_qa(KEY_ESCAPE)
			if not await wait_for(func():return not t.running):failed("Leave");return
			if not await wait_flag("observed_exit"):failed("No independent exit witness");return
			await create_timer(.7).timeout
			if not await enter(name_,build,false):failed("Reconnect same hero");return
			if hero().p.distance_to(previous_position)>0.5 or hero().hp>previous_hp+0.1:failed("Field position or HP not preserved");return
			print("PASS: same-runtime local return within ",hero().p.distance_to(previous_position),"m of last field position; HP ",previous_hp," -> ",hero().hp)
			if not await wait_for(func():return t.near_loot.has(drop_id) and hero().aether==1):failed("Same live salvage after reconnect");return
			if t.near_loot[drop_id].p!=at or t.supplies!=[0,0,0]:failed("Wrong original drop or auto-award");return
			await g.send_key_qa(KEY_E)
			if not await wait_for(func():return t.supplies==[0,1,0] and t.near_loot.is_empty()):failed("Recovered resin");return
			await create_timer(.8).timeout
			await g.send_key_qa(KEY_E)
			if t.supplies!=[0,1,0]:failed("Duplicate pickup");return
			flag("picked")
			if not await wait_flag("observed_return"):failed("Friend did not see return");return
			print("PASS: Rook real forest kill, exit, same character reconnect, unchanged personal drop, E commits exactly one resin")
		else:
			if not await wait_flag("earned"):failed("Hunter did not succeed");return
			if hero().aether!=0 or not t.near_loot.is_empty():failed("Uninvolved Aster saw reward");return
			if not await wait_for(func():return t.frame.players.values().all(func(p):return p.name!="Rook")):failed("Did not witness Rook leave");return
			flag("observed_exit")
			if not await wait_for(func():return t.frame.players.values().any(func(p):return p.name=="Rook" and p.p.distance_to(home)<12.)):failed("Friend not back at hunt");return
			flag("observed_return")
			if not await wait_flag("picked"):failed("Hunter did not recover salvage");return
			if hero().aether!=0 or t.supplies!=[0,0,0] or not t.near_loot.is_empty():failed("Reward leaked");return
			print("PASS: old 3074 client Aster stayed on realm, observed departure, no private loot/reward visibility")
	elif phase=="recovery" and rook:
		if not await walk_to(t.Sim.STEWARD):failed("Recovery steward");return
		await g.send_key_qa(KEY_E)
		if not await wait_for(func():return hero().commission_active):failed("Recovery accept");return
		if not await walk_to(t.Sim.LUMEN_NODES[0]):failed("Recovery Lumenstone");return
		await g.send_key_qa(KEY_E)
		if not await wait_for(func():return hero().ore==1):failed("Recovery ore");return
	if phase!="upgrade" and not t.near_loot.is_empty():failed("Transient stash persisted across cold process");return
	print("PASS: ",phase," ",name_," authority ",build," same durable gear and progression")
	await g.send_key_qa(KEY_ESCAPE)
	if not await wait_for(func():return not t.running):failed("Orderly exit");return
	g.queue_free();await process_frame;quit()
