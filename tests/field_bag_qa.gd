extends "open_reach_qa.gd"

func interact(pos:Vector3,check:Callable)->bool:
	if not await walk_to(pos,2.0) or hero().p.distance_to(pos)>t.Sim.USE_REACH: return false
	await g.send_key_qa(KEY_E)
	return await wait_for(check)

func inspect_bag(tag:String,id:String,amount:int)->bool:
	await g.send_key_qa(KEY_I)
	await create_timer(.45).timeout
	if not t.armory_open or not t.inventory_open: return false
	var items:Array=t.hud.bag.stacks(hero(),t.frame.story)
	if items.is_empty() or items[0].id!=id or items[0].n!=amount: return false
	await photo(tag)
	await g.send_key_qa(KEY_ESCAPE)
	return not t.armory_open

func run():
	var args:=OS.get_cmdline_user_args()
	if not "--isolated-local-qa" in args or not OS.get_environment("XDG_DATA_HOME").contains("route-test-"):
		failed("Isolated home required");return
	if args.size()>1: shots=args[1]
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	t=g.trial
	g.legacy_saves=true
	g.main_menu()
	if not g.press_menu_button("Play local realm"): failed("Local realm");return
	t.name_entry.text="Oryn"
	t.race_entry.select(4)
	t.style_entry.select(1)
	if not g.press_menu_button("Enter Waystation"): failed("Enter");return
	if not await wait_for(func():return t.joined and t.frame.has("story") and t.player_art.has(t.local_id())): failed("Spawn");return
	t.pitch=3.8
	t.distance=7.
	t.route_mode="commission"
	for round_ in range(2):
		# Allow the previous delivery cooldown to end before accepting another.
		await create_timer(.55).timeout
		if not await interact(t.Sim.STEWARD,func():return hero().commission_active): failed("Commission");return
		for j in [0,2,1]:
			var n:int=hero().ore
			if j==0 and round_==0: await look_at_site(t.Sim.LUMEN_NODES[j],"Crystals")
			if not await interact(t.Sim.LUMEN_NODES[j],func():return hero().ore==n+1): failed("Harvest");return
			if j==0 and round_==0:
				await create_timer(.3).timeout
				await photo("Gathered")
		if not await inspect_bag("Ore"+str(round_),"ore",3): failed("Bag ore");return
		if not await interact(t.Sim.WORKSHOP,func():return hero().seal==1): failed("Craft");return
		if not await inspect_bag("Seal"+str(round_),"seal",1): failed("Bag seal");return
		if not await interact(t.Sim.STEWARD,func():return not hero().commission_active): failed("Delivery");return
		if hero().aether!=round_+1: failed("Aether");return
	print("PASS: harvested six crystals, inspected two stacks, forged and delivered both seals through E")
	if not await walk_to(t.Sim.WORKSHOP,2.): failed("Renn");return
	await g.send_key_qa(KEY_E)
	if not t.armory_open or t.inventory_open: failed("Forge");return
	await g.send_key_qa(KEY_1)
	if not await wait_for(func():return hero().relic==1): failed("Equip");return
	await g.send_key_qa(KEY_ESCAPE)
	if not await interact(t.Sim.STEWARD,func():return hero().commission_active): failed("Next commission");return
	if not await interact(t.Sim.LUMEN_NODES[0],func():return hero().ore==1): failed("One ore");return
	await g.send_key_qa(KEY_ESCAPE)
	if not await wait_for(func():return not t.running): failed("Exit");return
	await create_timer(.65).timeout
	g.main_menu()
	if not g.press_menu_button("Play local realm") or not g.press_menu_button("Continue local hero"): failed("Resume");return
	if not await wait_for(func():return t.joined and t.frame.has("story") and t.player_art.has(t.local_id())): failed("Rejoin");return
	if hero().name!="Oryn" or hero().aether!=0 or hero().commissions!=2 or hero().relic!=1: failed("Reloaded profile");return
	if not await inspect_bag("Loadout","ore",1): failed("Resumed ore");return
	print("PASS: bought Bulwark, quit and resumed with same hero, active relic, balance, ore and commissions")
	await g.send_key_qa(KEY_ESCAPE)
	if not await wait_for(func():return not t.running): failed("Final exit");return
	await create_timer(.45).timeout
	g.queue_free()
	await create_timer(.55).timeout
	quit()
