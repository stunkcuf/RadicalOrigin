extends "open_reach_qa.gd"
## Real input and exact exported packs; independent TLS authority.
func flag(name_:String):
	var f:=FileAccess.open(OS.get_environment("RO_RELAY_FLAGS").path_join(name_),FileAccess.WRITE)
	f.store_string("ok")
func has_flag(name_:String)->bool:
	return FileAccess.file_exists(OS.get_environment("RO_RELAY_FLAGS").path_join(name_))
func wait_flag(name_:String)->bool:
	return await wait_for(func():return has_flag(name_))
func friend_here(name_:String,d:Vector3)->bool:
	return t.frame.get("players",{}).values().any(func(p):return p.name==name_ and p.p.distance_to(d)<4.)
func run():
	var args:=OS.get_cmdline_user_args()
	if args.size()!=4 or args[0]!="--isolated-local-qa" or not OS.get_environment("XDG_DATA_HOME").contains("commission-tls-client-"):failed("Isolated TLS QA required");return
	var phase:=args[1];var name_:String=args[2];var build:=int(args[3]);var rook:=name_=="Rook"
	g=load("res://main.tscn").instantiate();root.add_child(g);t=g.trial
	t.entry_path="user://test.server";t.hosted_origin="wss://localhost:24781"
	if not g.press_menu_button("Start Game") or not is_instance_valid(t.pass_field):failed("Entry");return
	t.pass_field.text=FileAccess.get_file_as_string("user://test.pass").strip_edges()
	if not g.press_menu_button("Sign in"):failed("Sign in");return
	if not await wait_for(func():return not t.running and not t.selected_hero.is_empty()) or t.selected_hero.name!=name_:failed("Identity");return
	if not g.press_menu_button("Enter Eldryth"):failed("Enter");return
	if not await wait_for(func():return t.joined and t.realm_build==build and t.supplies.size()==3 and hero().has("armor") and hero().has("weapon_choice") and t.advancement.size()==4):failed("Join");return
	var after:bool=phase in ["cold","recovery","forward"]
	var partially:bool=phase=="forward" and rook
	if hero().commissions!=(3 if after else 2) or hero().armor!=[3,2] or hero().weapon_choice!=[1,1] or t.advancement!=[195 if after else 130,0,1,0] or hero().aether!=(1 if after else 0) or hero().commission_active!=partially or hero().ore!=int(partially):failed("Durable fields");return
	if phase=="upgrade":
		if not await walk_to(t.Sim.STEWARD):failed("Steward");return
		await g.send_key_qa(KEY_E)
		if not await wait_for(func():return hero().commission_active):failed("Accept");return
		for i in range(3):
			var node:Vector3=t.Sim.LUMEN_NODES[i]
			if not await walk_to(node):failed("Node approach "+str(i));return
			flag(name_+str(i)+"ready")
			if not await wait_flag(("Aster" if rook else "Rook")+str(i)+"ready"):failed("Partner not ready");return
			if not await wait_for(func():return friend_here("Aster" if rook else "Rook",node)):failed("Friend absent");return
			if rook:
				await g.send_key_qa(KEY_E)
				if not await wait_for(func():return hero().ore==i+1 and t.frame.node_cd[i]>0.):failed("First claimant");return
				flag("Rook"+str(i)+"harvested")
				if not await wait_flag("Aster"+str(i)+"harvested"):failed("Partner failed to harvest");return
				if i==0:
					await create_timer(.32).timeout
					await g.send_key_qa(KEY_E)
					await create_timer(.15).timeout
					if hero().ore!=1 or t.frame.node_cd[i]<=0.:failed("Repeat within timer");return
			else:
				if not await wait_flag("Rook"+str(i)+"harvested"):failed("First claim signal");return
				if not await wait_for(func():return t.frame.players.values().any(func(p):return p.name=="Rook" and p.ore==i+1)):failed("First claim not replicated");return
				if t.frame.node_cd[i]>.01 or hero().ore!=i:failed("Friend's claim blocked or awarded us");return
				await g.send_key_qa(KEY_E)
				if not await wait_for(func():return hero().ore==i+1 and t.frame.node_cd[i]>0.):failed("Second claimant");return
				flag("Aster"+str(i)+"harvested")
		if not await walk_to(t.Sim.WORKSHOP):failed("Forge approach");return
		await g.send_key_qa(KEY_E)
		if not await wait_for(func():return hero().seal==1 and t.advancement==[145,0,1,0]):failed("Forge own seal");return
		if t.armory_open:await g.send_key_qa(KEY_ESCAPE)
		if not await walk_to(t.Sim.STEWARD):failed("Return");return
		await g.send_key_qa(KEY_E)
		if not await wait_for(func():return hero().commissions==3 and hero().aether==1 and t.advancement==[195,0,1,0]):failed("Separate reward");return
		print("PASS: ",name_," gathered own three Lumenstone at same nodes with friend, forged, delivered one Aether and 65 XP")
	elif phase=="recovery" and rook:
		if not await walk_to(t.Sim.STEWARD):failed("Recovery steward");return
		await g.send_key_qa(KEY_E)
		if not await wait_for(func():return hero().commission_active):failed("Recovery accept");return
		if not await walk_to(t.Sim.LUMEN_NODES[0]):failed("Recovery node");return
		await g.send_key_qa(KEY_E)
		if not await wait_for(func():return hero().ore==1):failed("New recovery ore");return
	print("PASS: ",phase," ",name_," exact progression, authority ",build)
	await g.send_key_qa(KEY_ESCAPE)
	if not await wait_for(func():return not t.running):failed("Orderly leave");return
	g.queue_free();await process_frame;quit()
