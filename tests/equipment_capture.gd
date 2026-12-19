extends "open_reach_qa.gd"
## Full actual local session, all movement, combat, interactions and
## progression via client controls and a separate local authority.
func click(box:Rect2):
	var bag=t.hud.bag
	var point:Vector2=t.hud.size*.5+(box.get_center()-bag.SIZE*.5)*bag.zoom(t.hud.size)
	var event:=InputEventMouseButton.new()
	event.button_index=MOUSE_BUTTON_LEFT
	event.position=point
	event.pressed=true
	if DisplayServer.get_name()=="headless":
		# No native mouse target in headless mode; invoke the same input
		# handler with the same scaled pointer. Graphical QA clicks normally.
		t.input_event(event)
		await create_timer(.18).timeout
		return
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await process_frame
	event.pressed=false
	Input.parse_input_event(event)
	await process_frame
	await create_timer(.18).timeout

func run():
	var args:=OS.get_cmdline_user_args()
	if not "--isolated-local-qa" in args or not OS.get_environment("XDG_DATA_HOME").contains("route-test-") or FileAccess.file_exists("user://radical_origin_realm_keys.json"): failed("Fresh isolated QA required");return
	if args.size()==2: shots=args[1]
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.legacy_saves=true
	g.main_menu()
	t=g.trial
	if not g.press_menu_button("Play local realm"): failed("Start");return
	t.name_entry.text="Aster"
	t.race_entry.select(4)
	t.style_entry.select(1)
	if not g.press_menu_button("Enter Waystation"): failed("Create");return
	if not await wait_for(func():return t.joined and t.realm_build==preload("res://release_info.gd").BUILD and t.supplies==[0,0,0]): failed("Join");return
	for c in [Vector2i(0,0),Vector2i(-1,-1)]:
		var p:Vector3=t.Sim.Herbs.point(c)
		if c==Vector2i(-1,-1) and not await walk_to(Vector3(-26,0,25),2.): failed("West-side path");return
		if not await walk_to(p,1.7): failed("Herb walk");return
		var old:int=t.supplies[0]
		await g.send_key_qa(KEY_E)
		if not await wait_for(func():return t.supplies[0]==old+1): failed("Herb harvest");return
	var home:Vector3=t.Sim.HUNTS[0]
	if not await walk_to(home,5.5): failed("Walk to grove");return
	if not await wait_for(func():return t.frame.foes.values().any(func(e):return e.profile.id=="forest" and e.p.distance_to(home)<12.)): failed("Rootguard spawn");return
	await g.send_key_qa(KEY_TAB)
	t.pitch=3.7
	t.distance=8.
	for j in range(120):
		if hero().aether>=1 and not t.near_loot.is_empty(): break
		if hero().hp<=0: failed("Hero defeated");return
		var target:Dictionary=t.selected_target()
		if not target.is_empty() and j==4:
			var delta:Vector3=target.p-hero().p
			t.yaw=atan2(-delta.x,-delta.z)-.28
			await photo("Fight")
		if hero().hp<65: t.input_event(g.qa_key(KEY_3))
		t.input_event(g.qa_key(KEY_2))
		t.input_event(g.qa_key(KEY_1))
		await create_timer(.24).timeout
	if hero().aether!=1 or t.near_loot.size()!=1 or t.supplies!=[2,0,0]: failed("Kill awards cache but no automatic resin");return
	var drop:int=t.near_loot.keys()[0]
	var at:Vector3=t.near_loot[drop].p
	if not await walk_to(at,1.65): failed("Salvage approach");return
	if not await wait_for(func():return t.outpost_art.loot.has(drop) and t.prompt().contains("Recover Sunresin")): failed("Loot art and hint");return
	var diff:Vector3=at-hero().p
	t.yaw=atan2(-diff.x,-diff.z)+.85
	t.pitch=4.
	t.distance=5.8
	await create_timer(.5).timeout
	await photo("Salvage")
	await g.send_key_qa(KEY_E)
	if not await wait_for(func():return t.supplies==[2,1,0] and t.near_loot.is_empty() and not t.outpost_art.loot.has(drop)): failed("Pickup and remove");return
	await g.send_key_qa(KEY_I)
	await create_timer(.45).timeout
	var bag=t.hud.bag
	await click(bag.filter_rect(1))
	if bag.category!=1 or bag.listed(hero(),t.frame.story,true,t.supplies,1).size()!=2: failed("Materials filter");return
	await click(bag.tile(1))
	if bag.selected!="sunresin": failed("Select resin");return
	await photo("Materials")
	await click(bag.filter_rect(3))
	await click(bag.tile(1))
	if bag.selected!="relic2" or bag.relic_offer(hero(),t.frame.story,2,false).enabled: failed("Locked Prism");return
	await photo("LockedPrism")
	await click(bag.PRIMARY)
	if hero().aether!=1 or hero().relic!=0: failed("Disabled remote action");return
	await click(bag.TRACK)
	if t.armory_open or t.route_mode!="forge" or not t.route().p is Vector3: failed("Track forge");return
	await photo("ForgeTrail")
	if not await walk_to(t.Sim.STEWARD,1.8): failed("Steward approach");return
	await g.send_key_qa(KEY_E)
	if not await wait_for(func():return hero().commission_active): failed("Commission");return
	for i in range(3):
		if not await walk_to(t.Sim.LUMEN_NODES[i],1.65): failed("Ore approach");return
		await g.send_key_qa(KEY_E)
		if not await wait_for(func():return hero().ore==i+1): failed("Ore harvest");return
	if not await walk_to(t.Sim.WORKSHOP,1.8): failed("Forge approach");return
	await g.send_key_qa(KEY_E)
	if not await wait_for(func():return hero().seal==1 and hero().ore==0): failed("Seal craft");return
	# Wait for the shared forge interaction cooldown, particularly when
	# the headless simulation runs much faster than graphical input.
	if not await wait_for(func():return t.local_server.sim.players[t.local_id()].hub_cd<=0): failed("Forge cooldown");return
	await g.send_key_qa(KEY_I)
	await click(bag.filter_rect(1))
	await click(bag.BREW)
	if not await wait_for(func():return t.supplies==[0,0,1]): failed("Brew using salvaged resin");return
	await g.send_key_qa(KEY_ESCAPE)
	if not await walk_to(t.Sim.STEWARD,1.8): failed("Deliver approach");return
	await g.send_key_qa(KEY_E)
	if not await wait_for(func():return hero().commissions==1 and hero().aether==2): failed("Deliver");return
	if not await walk_to(t.Sim.WORKSHOP,1.8): failed("Return forge");return
	await g.send_key_qa(KEY_I)
	await click(bag.filter_rect(3))
	await click(bag.tile(0))
	var before:float=hero().max_hp
	if not bag.relic_offer(hero(),t.frame.story,1,true).enabled or bag.stats(hero(),1)[0]!=int(before)+24: failed("Compare health");return
	await photo("Compare")
	await click(bag.PRIMARY)
	if not await wait_for(func():return hero().relic==t.Gear.BULWARK and hero().aether==0 and hero().max_hp==before+24): failed("Craft relic");return
	await photo("Equipped")
	if not t.player_art[t.local_id()].has_node("Rig/ArmL/EquippedShield"): failed("Worn shield missing");return
	await g.send_key_qa(KEY_ESCAPE)
	t.yaw=hero().yaw+PI+.25
	t.pitch=3.0
	t.distance=4.7
	await create_timer(.6).timeout
	await photo("WornShield")
	await g.send_key_qa(KEY_I)
	await create_timer(.3).timeout
	await click(bag.RELIC_SLOT)
	await click(bag.SECONDARY)
	if not await wait_for(func():return hero().relic==0 and hero().max_hp==before): failed("Stow");return
	if not await wait_for(func():return t.local_server.sim.players[t.local_id()].hub_cd<=0): failed("Stow cooldown");return
	await click(bag.PRIMARY)
	if not await wait_for(func():return hero().relic==t.Gear.BULWARK and hero().aether==0): failed("Free reequip");return
	await click(bag.filter_rect(1))
	if bag.listed(hero(),t.frame.story,true,t.supplies,1)[0].id!="tonic": failed("Crafted tonic");return
	await photo("CraftedLoadout")
	var maximum:float=hero().max_hp
	await g.send_key_qa(KEY_ESCAPE)
	await g.send_key_qa(KEY_ESCAPE)
	if not await wait_for(func():return not t.running and not is_instance_valid(t.local_root)): failed("Exit");return
	if not g.press_menu_button("Play local realm") or not g.press_menu_button("Continue local hero"): failed("Resume");return
	if not await wait_for(func():return t.joined and t.supplies==[0,0,1] and hero().max_hp==maximum and hero().relic==t.Gear.BULWARK): failed("Resume progress");return
	if hero().name!="Aster" or hero().commissions!=1 or hero().aether!=0 or hero().commission_active or not t.near_loot.is_empty(): failed("Resume identity and reward");return
	await g.send_key_qa(KEY_I)
	await create_timer(.45).timeout
	bag=t.hud.bag
	await click(bag.RELIC_SLOT)
	if bag.selected!="relic1" or bag.category!=3: failed("Equipped slot click");return
	await photo("Resume")
	await g.send_key_qa(KEY_ESCAPE)
	await g.send_key_qa(KEY_ESCAPE)
	if not await wait_for(func():return not t.running): failed("Leave");return
	print("PASS: fresh hero harvested, fought, looted, filtered materials, inspected locked relic, tracked forge, brewed via button, earned commission, compared stats, forged Bulwark, stowed and re-equipped free, resumed same gear and stock")
	g.queue_free()
	await create_timer(.5).timeout
	quit()
