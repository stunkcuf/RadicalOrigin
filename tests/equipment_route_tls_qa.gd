extends "open_reach_qa.gd"
## Mixed prior/candidate real clients: a warrior and a pure-support cleric
## each earn the final ingredients, then forge their own first missing gear.
func modern()->bool:return preload("res://release_info.gd").BUILD>=3084
func track_recipe(tank:bool)->bool:
	if not modern():return true
	var seq:int=t.action_seq
	await g.send_key_qa(KEY_J)
	if not t.journey_page or t.journey_cards().size()!=4 or t.journey_cards()[1].action!=("weapon_recipe" if tank else "armor_recipe"):return false
	var e:=InputEventMouseButton.new()
	e.button_index=MOUSE_BUTTON_LEFT;e.pressed=true
	e.position=preload("res://realm_journey.gd").layout(t.hud.size).buttons[1].get_center()
	t.input_event(e)
	await process_frame
	return t.current_route()==("weapon_recipe" if tank else "armor_recipe") and not t.journal_open and t.action_seq==seq
func click(box:Rect2):
	var bag=t.hud.bag
	var event:=InputEventMouseButton.new()
	event.button_index=MOUSE_BUTTON_LEFT
	event.position=t.hud.size*.5+(box.get_center()-bag.SIZE*.5)*bag.zoom(t.hud.size)
	event.pressed=true
	t.input_event(event)
	await create_timer(.2).timeout
func craft(tank:bool)->bool:
	if not await walk_to(Vector3(-26,0,25),1.6) or not await walk_to(t.Sim.WORKSHOP,1.6):return false
	if not await wait_for(func():return t.can_use_armory() and t.can_swap_relics()):return false
	if modern() and (t.route().get("p")!=t.Sim.WORKSHOP or not t.route().line.contains("Forge Sunward Vest")):return false
	await g.send_key_qa(KEY_I)
	var bag=t.hud.bag
	# Use the real inventory item selection and primary action.
	await click(bag.WEAPON_SLOT if tank else bag.CHEST_SLOT)
	var catalog:Array=bag.equipment(hero(),t.realm_build)
	var index:=catalog.find_custom(func(entry):return entry.get("choice",0)==1 if tank else entry.get("chest",0)==1)
	if index<0:return false
	# Inventory slot selection does not filter the catalog; switch to Equipment.
	await click(bag.filter_rect(3))
	catalog=bag.equipment(hero(),t.realm_build)
	index=catalog.find_custom(func(entry):return entry.get("choice",0)==1 if tank else entry.get("chest",0)==1)
	if index<0:return false
	await click(bag.tile(index,3))
	await click(bag.PRIMARY)
	if not await wait_for(func():return (hero().weapon_choice==[1,1] if tank else hero().armor==[1,1]) and hero().aether==0 and t.supplies==[0,0,0]):return false
	if modern() and (t.route().get("p")!=null or not t.route().line.contains("earned")):return false
	await g.send_key_qa(KEY_ESCAPE)
	return true

func run():
	var args:=OS.get_cmdline_user_args()
	if args.size()!=4 or args[0]!="--isolated-local-qa" or not OS.get_environment("XDG_DATA_HOME").contains("equipment-route-tls-client-"): failed("Isolated TLS QA required");return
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
	if hero().commissions!=2 or (tank and hero().armor!=[1,1]) or (not tank and hero().weapon_choice!=[2,2]):failed("Identity gear");return
	var home:Vector3=t.Sim.HUNTS[0]
	if mode=="hunt":
		if hero().aether!=(2 if tank else 1) or t.supplies!=[0,1,0] or not await track_recipe(tank):failed("Initial rewards or Track");return
		if modern() and t.route().get("p")!=home:failed("Starter hunt guidance");return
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
			if not await wait_for(func():return t.frame.players.values().any(func(p):return p.name=="Aster" and p.action==6 and p.action_id>0)): failed("Friend's acknowledged pulse not observed");return
			print("PASS: warrior observed remote pure heal, health ",hero().hp)
			for i in range(100):
				if hero().aether==(3 if tank else 2): break
				if hero().hp<=0: failed("Tank downed");return
				t.input_event(g.qa_key(KEY_1))
				t.input_event(g.qa_key(KEY_2))
				await create_timer(.21).timeout
		else:
			# The only combat action this healer ever sends is key 6.
			if not await wait_for(func():return t.frame.players.values().any(func(p):return p.name=="Rook" and p.hp>0 and p.hp<p.max_hp-5.) and t.frame.foes.values().any(func(e):return e.profile.id=="forest" and e.hp<e.max_hp)): failed("No wounded active attacker");return
			print("PASS: healer sees ally wounded and guardian damaged")
			await g.send_key_qa(KEY_6)
			if not await wait_for(func():return t.last_combat_report.get("skill",0)==t.Sim.Kit.ALTERNATE and t.last_combat_report.get("result",-1)==t.Sim.Report.CAST): failed("Acknowledged pure healing");return
			for i in range(75):
				if hero().aether==(3 if tank else 2): break
				if hero().power<=0: t.input_event(g.qa_key(KEY_6))
				await create_timer(.28).timeout
		if not await wait_for(func():return hero().aether==(3 if tank else 2) and t.near_loot.size()==1): failed("Personal hunt reward "+name_+" "+str(hero().aether));return
		var at:Vector3=t.near_loot.values()[0].p
		if modern() and t.route().get("p")!=at:failed("Aether earned; guide to own salvage");return
		if not await walk_to(at,1.8): failed("Personal salvage approach");return
		await g.send_key_qa(KEY_E)
		if not await wait_for(func():return t.supplies==[0,2,0] and t.near_loot.is_empty()): failed("Personal salvage");return
		if modern() and t.route().get("p")!=t.Sim.WORKSHOP:failed("Both materials earned; guide to forge");return
		if not await craft(tank):failed("Manual equipment purchase and clear guidance");return
		print("PASS: ",name_," earned Aether and resin from real co-op hunt, forged separate gear, client ",preload("res://release_info.gd").BUILD)
	elif mode=="prior":
		if hero().aether!=(2 if tank else 1) or t.supplies!=[0,1,0] or (hero().weapon_choice!=[0,0] if tank else hero().armor!=[0,0]):failed("Prior exact state");return
	else:
		if hero().aether!=0 or (hero().weapon_choice!=[1,1] if tank else hero().armor!=[1,1]) or t.supplies!=([0,1,0] if mode=="forward" else [0,0,0]):failed("Recovered gear and stock");return
		if mode=="recover":
			if not await walk_to(Vector3(hero().p.x,0,23),1.6) or not await walk_to(t.Sim.Herbs.point(Vector2i(-1,0)),1.6):failed("Recovery gather");return
			await g.send_key_qa(KEY_E)
			if not await wait_for(func():return t.supplies==[0,1,0]):failed("Recovery reward");return

	print("PASS: ",mode," realm ",build,", same ",name_," and progression")
	await g.send_key_qa(KEY_ESCAPE)
	if not await wait_for(func():return not t.running): failed("Exit");return
	await create_timer(.5).timeout
	g.queue_free();await process_frame;quit()
