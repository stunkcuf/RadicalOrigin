extends "open_reach_qa.gd"
func click(box:Rect2):
	var bag=t.hud.bag
	var event:=InputEventMouseButton.new()
	event.button_index=MOUSE_BUTTON_LEFT
	event.position=t.hud.size*.5+(box.get_center()-bag.SIZE*.5)*bag.zoom(t.hud.size)
	event.pressed=true
	t.input_event(event)
	await create_timer(.20).timeout
func mark(label:String):
	var f:=FileAccess.open(OS.get_environment("RO_RELAY_FLAGS").path_join(label),FileAccess.WRITE)
	f.store_string("observed");f.close()
func marked(label:String)->bool:return FileAccess.file_exists(OS.get_environment("RO_RELAY_FLAGS").path_join(label))
func run():
	var args:=OS.get_cmdline_user_args()
	if args.size()!=4 or args[0]!="--isolated-local-qa" or not OS.get_environment("XDG_DATA_HOME").contains("loadout-tls-client-"):failed("Isolated TLS QA required");return
	var phase:=args[1];var name_:String=args[2];var build:=int(args[3]);var old:=name_=="Rook"
	g=load("res://main.tscn").instantiate();root.add_child(g);t=g.trial
	t.entry_path="user://test.server";t.hosted_origin="wss://localhost:24781"
	if not g.press_menu_button("Start Game") or not is_instance_valid(t.pass_field):failed("TLS entry");return
	t.pass_field.text=FileAccess.get_file_as_string("user://test.pass").strip_edges()
	if not g.press_menu_button("Sign in"):failed("Admission");return
	if not await wait_for(func():return not t.running and not t.selected_hero.is_empty()) or t.selected_hero.name!=name_:failed("Select hero");return
	if not g.press_menu_button("Enter Eldryth"):failed("Enter");return
	if not await wait_for(func():return t.joined and t.realm_build==build and t.supplies.size()==3 and hero().has("armor") and hero().has("weapon_choice") and t.player_art.has(t.local_id())):failed("Profile");return
	await create_timer(.8).timeout
	var modern:bool=t.Release.BUILD>=3060
	var supported:bool=modern and build>=3060
	var created:bool=not old and phase in ["prior","upgrade"]
	var chest:Array=[1,1] if created else [3,2]
	var weapon:Array=[0,0] if created else [1,1]
	if hero().armor!=chest or hero().weapon_choice!=weapon or hero().commissions!=2 or hero().aether!=(6 if created else 0):failed("Prior gear and balance "+str(hero()));return
	if t.supplies!=[0,5 if created else int(old and phase=="forward"),0]:failed("Prior stock");return
	if supported:
		if not await wait_for(func():return hero().get("gear_set",-1)==(0 if created else 3)):failed("Accepted set");return
	elif hero().has("gear_set"):failed("Unexpected set on old host/client");return
	if phase=="upgrade":
		if not old:
			if not await walk_to(t.Sim.WORKSHOP,1.7) or not await wait_for(func():return t.can_use_armory() and t.can_swap_relics()):failed("Approach forge");return
			await g.send_key_qa(KEY_I)
			var bag=t.hud.bag
			await click(bag.SET_TAB)
			await click(bag.set_rect(3))
			if bag.category!=4 or bag.set_choice!=3 or bag.set_need(hero(),3)!=[6,5]:failed("Actual catalog selection/cost");return
			await click(bag.PRIMARY)
			if not await wait_for(func():return hero().armor==[3,2] and hero().aether==3 and t.supplies[1]==2):failed("Actual chest forge");return
			await create_timer(.65).timeout
			await click(bag.SECONDARY)
			if not await wait_for(func():return hero().weapon_choice==[1,1] and hero().aether==0 and t.supplies[1]==0 and hero().get("gear_set",0)==3):failed("Actual weapon forge and set acknowledgement");return
			if not await wait_for(func():return bag.model.get_node("Rig/Torso").get_meta("matched_set",0)==3 and t.player_art[t.local_id()].get_node("Rig/Torso").get_meta("matched_set",0)==3):failed("Actual world/model crest");return
			if bag.set_need(hero(),3)!=[0,0] or bag.set_status(hero(),3)!="Active":failed("Actual owned status");return
			await g.send_key_qa(KEY_ESCAPE)
			if not await walk_to(Vector3.ZERO,1.5):failed("Return to plaza");return
		mark(name_+"-ready")
		if not await wait_for(func():return marked("Rook-ready") and marked("Aster-ready") and t.frame.players.size()==2):failed("Mixed roster");return
		if modern:
			for id in t.frame.players:
				if id!=t.local_id() and t.frame.players[id].get("gear_set",-1)!=0:failed("Old peer incorrectly active");return
		if not await walk_to(Vector3(30,0,0),1.8):failed("Walk out of safe center");return
		mark(name_+"-at-dodge")
		if not await wait_for(func():return marked("Rook-at-dodge") and marked("Aster-at-dodge")):failed("Both at open path");return
		await g.send_key_qa(KEY_SHIFT)
		if not await wait_for(func():return hero().action==4 and hero().dodge>0.):failed("Actual Shift");return
		var expected:float=1.8*(.9 if supported else 1.)
		var observed:float=hero().dodge
		if observed>expected+.015 or observed<expected-.16:failed("Actual cooldown "+str(observed)+" expected "+str(expected));return
		print("PASS: ",name_," actual set forge/ack/Shift timer ",observed," expected ",expected," client ",t.Release.BUILD)
		mark(name_+"-done")
		if not await wait_for(func():return marked("Rook-done") and marked("Aster-done")):failed("Both dodged");return
	elif phase=="recovery" and old:
		if not await walk_to(t.Sim.Herbs.point(Vector2i(-1,0)),1.6):failed("Recovery gathering");return
		await g.send_key_qa(KEY_E)
		if not await wait_for(func():return t.supplies==[0,1,0]):failed("Recovery material");return
	elif supported:
		await g.send_key_qa(KEY_I)
		await click(t.hud.bag.SET_TAB)
		if t.hud.bag.category!=4 or t.hud.bag.set_choice!=3 or t.hud.bag.set_status(hero(),3)!="Active":failed("Cold/forward actual set catalog");return
		await g.send_key_qa(KEY_ESCAPE)
	print("PASS: ",phase," realm ",build,", same ",name_," counters and gear")
	await g.send_key_qa(KEY_ESCAPE)
	if not await wait_for(func():return not t.running):failed("Exit");return
	g.queue_free();await process_frame;quit()
