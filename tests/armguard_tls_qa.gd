extends "open_reach_qa.gd"
func mark(label:String):
	var f:=FileAccess.open(OS.get_environment("RO_RELAY_FLAGS").path_join(label),FileAccess.WRITE)
	f.store_string("observed");f.close()
func marked(label:String)->bool:return FileAccess.file_exists(OS.get_environment("RO_RELAY_FLAGS").path_join(label))
func run():
	var args:=OS.get_cmdline_user_args()
	if args.size()!=4 or args[0]!="--isolated-local-qa" or not OS.get_environment("XDG_DATA_HOME").contains("armguard-tls-client-"):failed("Isolated TLS QA required");return
	var phase:=args[1];var name_:String=args[2];var build:=int(args[3]);var rich:=name_=="Rook"
	g=load("res://main.tscn").instantiate();root.add_child(g);t=g.trial
	t.entry_path="user://test.server";t.hosted_origin="wss://localhost:24781"
	if not g.press_menu_button("Start Game") or not is_instance_valid(t.pass_field):failed("TLS entry");return
	t.pass_field.text=FileAccess.get_file_as_string("user://test.pass").strip_edges()
	if not g.press_menu_button("Sign in"):failed("Admission");return
	if not await wait_for(func():return not t.running and not t.selected_hero.is_empty()) or t.selected_hero.name!=name_:failed("Select hero");return
	if not g.press_menu_button("Enter Eldryth"):failed("Enter");return
	if not await wait_for(func():return t.joined and t.realm_build==build and t.supplies.size()==3 and hero().has("armor") and hero().has("weapon_choice") and t.player_art.has(t.local_id())):failed("Profile");return
	await create_timer(1.1).timeout
	var gear:Array=[3,1] if rich else [2,2]
	if hero().armor!=gear or hero().weapon_choice!=gear or hero().expeditions!=1 or hero().heartwood!=int(not rich) or hero().commissions!=2:failed("Gear or progression");return
	if t.supplies!=[0,int(rich and phase=="forward"),0]:failed("Initial stock");return
	var modern:bool=t.Release.BUILD>=3058 and build>=3058
	var mesh_path:="Rig/ArmL/EarnedArmguard"
	if t.player_art[t.local_id()].has_node(mesh_path)!=modern:failed("Expected local armguard mount");return
	if t.hud.bag.equipment(hero(),build).any(func(item):return item.id=="armguard")!=modern:failed("Slot gate");return
	if modern:
		await g.send_key_qa(KEY_I)
		if not await wait_for(func():return t.hud.bag.appearance.size()==12 and is_instance_valid(t.hud.bag.model)):failed("Paper doll");return
		if t.hud.bag.appearance[11]!=2:failed("Concord paper doll rank");return
		await g.send_key_qa(KEY_ESCAPE)
	if phase=="upgrade":
		if not await walk_to(Vector3(31,0,18 if rich else 20),1.6):failed("Walk outside sanctuary");return
		mark(name_+"-ready")
		if not await wait_for(func():return marked("Rook-ready") and marked("Aster-ready")):failed("Two players ready");return
		if not await wait_for(func():return t.frame.players.size()>=2):failed("Both visible");return
		for other in t.frame.players.values():
			if not await wait_for(func():return t.player_art.has(other.id)):failed("Both models");return
			if t.player_art[other.id].has_node(mesh_path)!=modern:failed("Mixed version remote mesh");return
		await g.send_key_qa(KEY_SHIFT)
		if not await wait_for(func():return hero().action==4 and hero().invuln>(.79 if rich else .89)):failed("Real extended dodge receipt "+str(hero().invuln));return
		print("PASS: actual Shift dodge snapshot ",hero().invuln," seconds left for ",name_," on client ",t.Release.BUILD)
		mark(name_+"-done")
		if not await wait_for(func():return marked("Rook-done") and marked("Aster-done")):failed("Both real dodge receipts");return
	elif phase=="recovery" and rich:
		if not await walk_to(t.Sim.Herbs.point(Vector2i(-1,0)),1.6):failed("Recovery gathering");return
		await g.send_key_qa(KEY_E)
		if not await wait_for(func():return t.supplies==[0,1,0]):failed("Recovery material");return
	print("PASS: ",phase," realm ",build,", same ",name_," counters and correct slot and model gate ",modern)
	await g.send_key_qa(KEY_ESCAPE)
	if not await wait_for(func():return not t.running):failed("Exit");return
	g.queue_free();await process_frame;quit()
