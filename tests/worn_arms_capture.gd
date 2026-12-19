extends "equipment_capture.gd"
## Resume the previously completed disposable equipment_capture session
## (never real player data). Capture the new build's physical shield.
func run():
	var args:=OS.get_cmdline_user_args()
	if args.size()!=2 or args[0]!="--isolated-local-qa" or not OS.get_environment("XDG_DATA_HOME").contains("route-test-visual-resume"):
		failed("Disposable earned QA session required");return
	shots=args[1]
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.legacy_saves=true
	g.main_menu()
	t=g.trial
	if not g.press_menu_button("Play local realm") or not g.press_menu_button("Continue local hero"):failed("Resume");return
	if not await wait_for(func():return t.joined and t.player_art.has(t.local_id()) and t.realm_build==preload("res://release_info.gd").BUILD):failed("Join");return
	if hero().name!="Aster" or hero().relic!=t.Gear.BULWARK or hero().commissions!=1 or hero().aether!=0 or t.supplies!=[0,0,1]:
		failed("Expected earned Aster test loadout");return
	if not await wait_for(func():return t.player_art[t.local_id()].has_node("Rig/ArmL/EquippedShield")):failed("Worn shield");return
	await g.send_key_qa(KEY_I)
	await create_timer(.35).timeout
	var bag=t.hud.bag
	await click(bag.RELIC_SLOT)
	await photo("Equipped")
	await g.send_key_qa(KEY_ESCAPE)
	t.yaw=hero().yaw+PI+.35
	t.pitch=3.0
	t.distance=4.1
	await create_timer(.5).timeout
	await photo("WornShield")
	if not await walk_to(t.Sim.WORKSHOP,1.6) or not t.can_use_armory():failed("Reach forge");return
	await g.send_key_qa(KEY_I)
	await create_timer(.25).timeout
	await click(bag.RELIC_SLOT)
	var before:float=hero().max_hp
	await click(bag.SECONDARY)
	if not await wait_for(func():return hero().relic==0 and hero().max_hp==before-24 and not t.player_art[t.local_id()].has_node("Rig/ArmL/EquippedShield")):failed("Stow");return
	await create_timer(.5).timeout
	await click(bag.PRIMARY)
	if not await wait_for(func():return hero().relic==t.Gear.BULWARK and hero().aether==0 and hero().max_hp==before and t.player_art[t.local_id()].has_node("Rig/ArmL/EquippedShield")):failed("Re-equip");return
	await g.send_key_qa(KEY_ESCAPE)
	await g.send_key_qa(KEY_ESCAPE)
	if not await wait_for(func():return not t.running):failed("Leave");return
	print("PASS: resumed earned Aster on final pack, photographed world and wardrobe, real stow and free re-equip with same stats")
	g.queue_free()
	await create_timer(.4).timeout
	quit()
