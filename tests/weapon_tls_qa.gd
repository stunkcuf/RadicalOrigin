extends "progression_tls_qa.gd"
func click(box:Rect2):
	var bag=t.hud.bag
	var event:=InputEventMouseButton.new()
	event.button_index=MOUSE_BUTTON_LEFT
	event.position=t.hud.size*.5+(box.get_center()-bag.SIZE*.5)*bag.zoom(t.hud.size)
	event.pressed=true
	t.input_event(event)
	await create_timer(.20).timeout

func select_weapon(item:int)->bool:
	var bag=t.hud.bag
	var catalog:Array=bag.equipment(hero(),t.realm_build)
	var index:=catalog.find_custom(func(entry):return entry.get("choice",-1)==item)
	if index<0: return false
	await click(bag.tile(index,3))
	return bag.selected==("weapon" if item==0 else "weapon"+str(item))

func run():
	var args:=OS.get_cmdline_user_args()
	if args.size()!=4 or args[0]!="--isolated-local-qa" or not OS.get_environment("XDG_DATA_HOME").contains("weapon-tls-client-"): failed("Isolated TLS QA required");return
	var mode:=args[1]
	var name_:String=args[2]
	var build:=int(args[3])
	var rich:=name_=="Rook"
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
	if not await wait_for(func():return t.joined and t.realm_build==build and t.supplies.size()==3 and t.advancement==([130,1,0,0] if rich else [65,0,0,0]) and hero().has("armor") and (build<3051 or hero().has("weapon_choice"))): failed("Realm capability or prior advancement");return
	await create_timer(.65).timeout
	if hero().armor!=([3,1] if rich else [2,2]) or hero().commissions!=2: failed("Previously owned armor and commission");return
	if build<3051:
		if hero().has("weapon_choice") or t.hud.bag.equipment(hero(),build).any(func(it):return it.has("choice")): failed("Old/recovery host showed locked feature");return
		t.send_action(t.Sim.Choices.FIRST_ACTION+1)
		await create_timer(.4).timeout
		if mode=="recover":
			if hero().aether!=0 or t.supplies[1]!=0: failed("Recovery balance");return
			if not await walk_to(t.Sim.Herbs.point(Vector2i(-1,0) if rich else Vector2i(0,-1)),1.8): failed("Recovery gather");return
			await g.send_key_qa(KEY_E)
			if not await wait_for(func():return t.supplies[1]==1): failed("Recovery gather reward");return
		else:
			if hero().aether!=(6 if rich else 3) or t.supplies[1]!=(4 if rich else 2): failed("Prior balance");return
		print("PASS: native ",build," leaves old/recovery gear intact and variation hidden for ",name_)
	elif mode=="craft":
		if hero().weapon_choice!=[0,0] or hero().aether!=(6 if rich else 3) or t.supplies[1]!=(4 if rich else 2): failed("Migration default and balances");return
		if not await walk_to(t.Sim.WORKSHOP,1.8) or not t.can_use_armory(): failed("Forge approach");return
		await g.send_key_qa(KEY_I)
		await click(t.hud.bag.filter_rect(3))
		if rich:
			if not await select_weapon(1): failed("Select Duelist");return
			await click(t.hud.bag.PRIMARY)
			if not await wait_for(func():return hero().weapon_choice==[1,1] and hero().aether==3 and t.supplies[1]==2): failed("First craft");return
			await create_timer(.60).timeout
		if not await select_weapon(2): failed("Select Channeler");return
		await click(t.hud.bag.PRIMARY)
		if not await wait_for(func():return hero().weapon_choice==([3,2] if rich else [2,2]) and hero().aether==0 and t.supplies[1]==0): failed("Channeler craft");return
		var path:String=t.Sim.Weapon.PATH
		if not await wait_for(func():return t.player_art[t.local_id()].get_node(path).get_meta("weapon_choice")==2 and t.hud.bag.model.get_node(path).get_meta("weapon_choice")==2): failed("Actual avatar / inventory choice");return
		await g.send_key_qa(KEY_ESCAPE)
		if not await walk_to(Vector3.ZERO,1.5) or not await wait_for(func():return t.can_swap_relics() and not t.can_use_armory()): failed("Safe field swap");return
		await g.send_key_qa(KEY_I)
		await click(t.hud.bag.WEAPON_SLOT)
		if not await select_weapon(0): failed("Balanced selection");return
		await click(t.hud.bag.PRIMARY)
		if not await wait_for(func():return hero().weapon_choice==([3,0] if rich else [2,0])): failed("Balanced swap");return
		await create_timer(.6).timeout
		if not await select_weapon(1 if rich else 2): failed("Owned selection");return
		await click(t.hud.bag.PRIMARY)
		if not await wait_for(func():return hero().weapon_choice==([3,1] if rich else [2,2]) and hero().aether==0 and t.supplies[1]==0): failed("Free re-equip");return
		await g.send_key_qa(KEY_ESCAPE)
		print("PASS: real TLS inventory forge, actual weapon visuals, balanced and free field swap — ",name_)
	else:
		if hero().weapon_choice!=([3,1] if rich else [2,2]) or hero().aether!=0 or t.supplies[1]!=(1 if mode=="forward" else 0): failed("Cold/forward restored weapon and rewards");return
		await g.send_key_qa(KEY_I)
		await click(t.hud.bag.WEAPON_SLOT)
		if t.hud.bag.selected!=("weapon1" if rich else "weapon2"): failed("Selected main hand restored");return
		await g.send_key_qa(KEY_ESCAPE)
		print("PASS: same identity, weapon selection, armor and resources restored on ",build," — ",name_)
	await g.send_key_qa(KEY_ESCAPE)
	if not await wait_for(func():return not t.running): failed("Exit");return
	await create_timer(.5).timeout
	g.queue_free()
	await process_frame
	quit()
