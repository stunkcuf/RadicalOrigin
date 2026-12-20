extends "progression_tls_qa.gd"
func click(box:Rect2):
	var bag=t.hud.bag
	var event:=InputEventMouseButton.new()
	event.button_index=MOUSE_BUTTON_LEFT
	event.position=t.hud.size*.5+(box.get_center()-bag.SIZE*.5)*bag.zoom(t.hud.size)
	event.pressed=true
	t.input_event(event)
	await create_timer(.20).timeout

func select_chest(item:int)->bool:
	var bag=t.hud.bag
	var catalog:Array=bag.equipment(hero(),t.realm_build)
	var index:=catalog.find_custom(func(entry):return entry.get("chest",0)==item)
	if index<0: return false
	await click(bag.tile(index,3))
	return bag.selected=="armor"+str(item)

func run():
	var args:=OS.get_cmdline_user_args()
	if args.size() not in [4,5] or args[0]!="--isolated-local-qa" or not OS.get_environment("XDG_DATA_HOME").contains("armor-client-"): failed("Isolated TLS QA required");return
	var mode:=args[1]
	var name_:String=args[2]
	var build:=int(args[3])
	if args.size()==5: shots=args[4]
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	t=g.trial
	t.entry_path="user://test.server"
	t.hosted_origin="wss://localhost:24781"
	if not g.press_menu_button("Start Game") or not is_instance_valid(t.pass_field): failed("TLS sign in");return
	t.pass_field.text=FileAccess.get_file_as_string("user://test.pass").strip_edges()
	if not g.press_menu_button("Sign in"): failed("Admission");return
	if not await wait_for(func():return not t.running and not t.selected_hero.is_empty()) or t.selected_hero.name!=name_: failed("Select old hero");return
	if not g.press_menu_button("Enter Eldryth"): failed("Enter");return
	if not await wait_for(func():return t.joined and t.realm_build==build and t.supplies.size()==3 and t.advancement==([130,1,0,0] if name_=="Rook" else [65,0,0,0]) and (build<3048 or hero().has("armor"))): failed("Realm capability / existing advancement");return
	await create_timer(.65).timeout
	if build<3048:
		if hero().has("armor") or t.hud.bag.equipment(hero(),build).any(func(it):return it.has("chest")): failed("Legacy/recovery fabricated chest");return
		t.send_action(t.Sim.Armor.FIRST_ACTION+1)
		await create_timer(.3).timeout
		if mode=="recover":
			if not await walk_to(t.Sim.Herbs.point(Vector2i(-1,0) if name_=="Rook" else Vector2i(0,-1)),1.8): failed("Recovery gather approach");return
			var count:int=t.supplies[1]
			await g.send_key_qa(KEY_E)
			if not await wait_for(func():return t.supplies[1]==count+1): failed("Recovery gather reward");return
		print("PASS: real native ",build," TLS reconnect, legacy equipment hidden and normal progression for ",name_)
	elif mode=="craft":
		if hero().armor!=[0,0] or hero().aether!=5 or t.supplies[1]!=5: failed("v12 starting inventory");return
		if not await walk_to(t.Sim.WORKSHOP,1.8) or not t.can_use_armory(): failed("Forge approach");return
		await g.send_key_qa(KEY_I)
		await click(t.hud.bag.filter_rect(3))
		if not await select_chest(1): failed("Select Sunward");return
		await click(t.hud.bag.PRIMARY)
		if not await wait_for(func():return hero().armor==[1,1] and hero().aether==3 and t.supplies[1]==3): failed("Vest craft");return
		await photo("Rook-Sunward-Vest")
		await create_timer(.60).timeout
		if not await select_chest(2): failed("Select Stormthread");return
		await click(t.hud.bag.PRIMARY)
		if not await wait_for(func():return hero().armor==[3,2] and hero().aether==0 and t.supplies[1]==0): failed("Mantle craft");return
		if t.player_art[t.local_id()].get_node("Rig/Torso").get_meta("chest_item")!=2 or t.hud.bag.model.get_node("Rig/Torso").get_meta("chest_item")!=2: failed("World/preview appearance");return
		await photo("Rook-Stormthread-Mantle")
		await g.send_key_qa(KEY_ESCAPE)
		if not await walk_to(Vector3.ZERO,1.5) or not await wait_for(func():return t.can_swap_relics() and not t.can_use_armory()): failed("Leave forge");return
		await g.send_key_qa(KEY_I)
		await click(t.hud.bag.CHEST_SLOT)
		await click(t.hud.bag.SECONDARY)
		if not await wait_for(func():return hero().armor==[3,0] and hero().aether==0): failed("Stow");return
		await create_timer(.55).timeout
		if not await select_chest(1): failed("Owned Sunward");return
		await click(t.hud.bag.PRIMARY)
		if not await wait_for(func():return hero().armor==[3,1] and hero().aether==0 and t.supplies[1]==0): failed("Free equip");return
		await photo("Rook-Field-Swap")
		await g.send_key_qa(KEY_ESCAPE)
		print("PASS: exact native TLS two craft purchases via equipment UI, actual world/preview styles, field stow and free owned swap")
	else:
		var wanted:Array=[3,1] if name_=="Rook" else [0,0]
		if hero().armor!=wanted or hero().aether!=0 or t.supplies[1]!=(1 if mode=="forward" else 0): failed("Private restored loadout or stock");return
		if build>=3049 and mode=="verify":
			var actor:Node3D=t.player_art[t.local_id()]
			if not await wait_for(func():return actor.has_meta("walk_phase")): failed("Rendered walk state");return
			var phase:float=actor.get_meta("walk_phase")
			var pos:Vector3=hero().p
			if not await walk_to(pos+Vector3(0,0,-4),1.0): failed("TLS walk");return
			if pos.distance_to(hero().p)<2.0 or is_equal_approx(phase,float(actor.get_meta("walk_phase"))): failed("TLS input/visible gait phase");return

		await g.send_key_qa(KEY_I)
		await click(t.hud.bag.CHEST_SLOT)
		var catalog:Array=t.hud.bag.equipment(hero(),build)
		if catalog[-2].status!=("Equipped" if name_=="Rook" else "Unowned"): failed("Restored catalog");return
		await photo("Restored-"+name_)
		await g.send_key_qa(KEY_ESCAPE)
		print("PASS: cold reconnect ",name_," retains individual armor and materials on ",build)
	await g.send_key_qa(KEY_ESCAPE)
	if not await wait_for(func():return not t.running): failed("Exit");return
	await create_timer(.5).timeout
	g.queue_free()
	await process_frame
	quit()
