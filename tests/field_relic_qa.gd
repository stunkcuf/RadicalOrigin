extends "progression_tls_qa.gd"
## Actual local realm with normal movement, commission, forge, UI clicks and
## resume. A synthetic preview copy checks cosmetics without awarding anything.
func click(box:Rect2):
	var bag=t.hud.bag
	var event:=InputEventMouseButton.new()
	event.button_index=MOUSE_BUTTON_LEFT
	event.position=t.hud.size*.5+(box.get_center()-bag.SIZE*.5)*bag.zoom(t.hud.size)
	event.pressed=true
	t.input_event(event)
	await create_timer(.18).timeout

func run():
	var args:=OS.get_cmdline_user_args()
	if args.size() not in [1,2] or args[0]!="--isolated-local-qa" or not OS.get_environment("XDG_DATA_HOME").contains("field-relic-qa-") or FileAccess.file_exists("user://radical_origin_realm_keys.json"): failed("Disposable data required");return
	if args.size()==2: shots=args[1]
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.legacy_saves=true
	g.main_menu()
	t=g.trial
	if not g.press_menu_button("Play local realm"): failed("Start");return
	t.name_entry.text="Rook"
	t.race_entry.select(2)
	t.style_entry.select(0)
	if not g.press_menu_button("Enter Waystation"): failed("Create");return
	if not await wait_for(func():return t.joined and t.realm_build==t.Release.BUILD and t.can_swap_relics()): failed("Safety capability");return
	for i in range(2):
		if not await commission(i+1,(i+1)*65): return
	if t.Sim.Weapon.tier(hero())!=1 or t.Sim.Weapon.factor(hero())!=1.06: failed("Wayfarer commission tier");return
	await g.send_key_qa(KEY_I)
	await click(t.hud.bag.WEAPON_SLOT)
	if t.hud.bag.selected!="weapon" or t.hud.bag.category!=3 or t.hud.bag.weapon_item(hero()).title!="Wayfarer Vanguard" or hero().relic!=0: failed("Independent main-hand slot");return
	if t.hud.bag.model.get_node(t.Sim.Weapon.PATH).get_meta("weapon_tier")!=1 or t.player_art[t.local_id()].get_node(t.Sim.Weapon.PATH).get_meta("weapon_tier")!=1: failed("World / preview weapon tier");return
	await photo("WayfarerWeapon")
	await g.send_key_qa(KEY_ESCAPE)
	if not await walk_to(t.Sim.WORKSHOP,1.8) or not t.can_use_armory(): failed("Forge approach");return
	await g.send_key_qa(KEY_I)
	await click(t.hud.bag.filter_rect(3))
	await click(t.hud.bag.tile(0,3))
	await click(t.hud.bag.PRIMARY)
	if not await wait_for(func():return hero().relic==t.Gear.BULWARK and hero().aether==0 and t.player_art[t.local_id()].has_node("Rig/ArmL/EquippedShield")): failed("Forge purchase");return
	var maximum:float=hero().max_hp
	await photo("ForgedShield")
	await g.send_key_qa(KEY_ESCAPE)
	if not await walk_to(Vector3.ZERO,1.5) or t.can_use_armory(): failed("Leave forge");return
	if not await wait_for(func():return t.can_swap_relics()): failed("Safe field");return
	await g.send_key_qa(KEY_I)
	await click(t.hud.bag.RELIC_SLOT)
	await click(t.hud.bag.SECONDARY)
	if not await wait_for(func():return hero().relic==0 and hero().relics==1 and hero().max_hp==maximum-24 and not t.player_art[t.local_id()].has_node("Rig/ArmL/EquippedShield")): failed("Remote stow");return
	await photo("SafeStow")
	await create_timer(.5).timeout
	await click(t.hud.bag.PRIMARY)
	if not await wait_for(func():return hero().relic==1 and hero().aether==0 and hero().max_hp==maximum and t.player_art[t.local_id()].has_node("Rig/ArmL/EquippedShield")): failed("Remote equip");return
	await photo("SafeEquip")
	var bag=t.hud.bag
	var preview:Dictionary=hero().duplicate(true)
	preview.heartwood=1
	bag.prepare(t.hud,preview)
	if not bag.model.has_node("HeartwoodInsignia"): failed("Earned badge preview");return
	await click(bag.DECORATIONS)
	g.load_badge_settings()
	if g.show_earned_badges: failed("Preference persistence");return
	bag.prepare(t.hud,preview)
	if bag.model.has_node("HeartwoodInsignia") or not bag.model.has_node("Rig/ArmL/EquippedShield") or hero().heartwood!=0 or hero().relic!=1: failed("Cosmetic preference affected gear or progress");return
	await g.send_key_qa(KEY_ESCAPE)
	# Actual presence near a living hostile: authority must report unsafe.
	if not await walk_to(t.Sim.HUNTS[0],12.0): failed("Danger approach");return
	if not await wait_for(func():return not t.can_swap_relics()): failed("Danger status");return
	t.send_action(t.Gear.action_code(0))
	await create_timer(.65).timeout
	if hero().relic!=1: failed("Unsafe forged request changed loadout");return
	await g.send_key_qa(KEY_ESCAPE)
	if not await wait_for(func():return not t.running): failed("Exit");return
	await create_timer(.65).timeout # Allow the old local authority to finish queue_free before reconnecting.
	if not g.press_menu_button("Play local realm") or not g.press_menu_button("Continue local hero"): failed("Resume");return
	if not await wait_for(func():return t.joined and hero().name=="Rook" and hero().relic==1 and hero().relics==1 and hero().commissions==2): failed("Resume gear");return
	if t.Sim.Weapon.tier(hero())!=1 or g.show_earned_badges or hero().aether!=0: failed("Resume settings or currency");return
	await g.send_key_qa(KEY_ESCAPE)
	if not await wait_for(func():return not t.running): failed("Leave");return
	print("PASS: real remote stow and free equip, shield/stat replication, hostile-area action rejection, cosmetic preference persisted, two commission rewards, independent Wayfarer slot and rendered tier restored on same hero")
	g.queue_free()
	await process_frame
	quit()
