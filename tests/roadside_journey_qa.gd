extends "open_reach_qa.gd"
## Real unstaged local journey to the new Bellroad patrol, loot and cold resume.
func active_foe()->Dictionary:
	for e in t.frame.foes.values():
		if t.Sim.WildEncounters.foe_name(e)=="Bellroad Forager": return e
	return {}

func run():
	var args:=OS.get_cmdline_user_args()
	if not "--isolated-local-qa" in args or FileAccess.file_exists("user://radical_origin_realm_keys.json"):
		failed("Fresh isolated QA required");return
	if args.size()==2: shots=args[1]
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.legacy_saves=true
	g.main_menu()
	t=g.trial
	if not g.press_menu_button("Play local realm"): failed("Title");return
	t.name_entry.text="Kestrel"
	t.race_entry.select(3)
	t.style_entry.select(1)
	if not g.press_menu_button("Enter Waystation"): failed("Creation");return
	if not await wait_for(func():return t.joined and t.frame.has("chart") and t.player_art.has(t.local_id())): failed("Join");return
	var home:Vector3=t.Sim.WildEncounters.PATROL_HOMES[6]
	var approach:=Vector3(-13,0,-289)
	var balance:int=hero().aether
	for n in [6,7]:
		var shelter:Node=g.world.find_child("RoadsideShelter"+str(n),true,false)
		if not is_instance_valid(shelter) or shelter.find_children("*","MeshInstance3D",true,false).size()<8: failed("Missing original shelter art");return
	for at in [Vector3(26,0,24),Vector3(31,0,-31),Vector3(55,0,-92),Vector3(65,0,-160),Vector3(55,0,-212),approach]:
		if not await walk_to(at,3.): failed("Actual road walk");return
	if hero().p.distance_to(home)<=t.Sim.WildEncounters.PATROL_LEASH: failed("Road approach entered combat territory");return
	if not await wait_for(func():return not active_foe().is_empty()): failed("Patrol spawn");return
	var initial:Vector3=active_foe().p
	if not await wait_for(func():return not active_foe().is_empty() and active_foe().p.distance_to(initial)>2.0): failed("Patrol moving");return
	var seen:Dictionary=active_foe()
	await look_at_site(seen.p,"Roaming")
	# An idle patrol may leave the position we first saw during the walk.
	# Pursue the live position instead of waiting at a stale waypoint.
	for attempt in range(8):
		var moving:=active_foe()
		if moving.is_empty(): failed("Patrol vanished");return
		if not moving.cast.is_empty(): break
		if not await walk_to(moving.p,3.5): failed("Walk into territory");return
		if not active_foe().is_empty() and not active_foe().cast.is_empty(): break
	if not await wait_for(func():return not active_foe().is_empty() and not active_foe().cast.is_empty()): failed("Patrol tell");return
	var foe:=active_foe()
	for i in range(8):
		await g.send_key_qa(KEY_TAB)
		if t.target_id==foe.id:break
	if t.target_id!=foe.id:failed("Actual Tab selection");return
	if not t.foe_art.has(foe.id) or not t.warnings.has(foe.id):
		await create_timer(.08).timeout
	if not t.foe_art.has(foe.id) or not t.warnings.has(foe.id): failed("Missing visual warning");return
	await look_at_site(foe.p,"Ambush")
	# The ranged class can strike from several metres. Follow if the
	# sentinel moves beyond reach; never edit HP, currency or cooldowns.
	for j in range(112):
		if hero().aether==balance+1: break
		if hero().hp<=0: failed("Downed");return
		foe=active_foe()
		if not foe.is_empty() and hero().p.distance_to(foe.p)>5.5:
			if not await walk_to(foe.p,4.5): failed("Follow sentry");return
		if hero().hp<65: t.input_event(g.qa_key(KEY_3))
		t.input_event(g.qa_key(KEY_2))
		t.input_event(g.qa_key(KEY_1))
		await create_timer(.22).timeout
	if hero().aether!=balance+1 or not active_foe().is_empty(): failed("Patrol reward");return
	if not await wait_for(func():return t.near_loot.has(foe.id)):failed("Private cache");return
	if not await walk_to(t.near_loot[foe.id].p,1.8):failed("Loot approach");return
	await g.send_key_qa(KEY_E)
	if not await wait_for(func():return t.supplies[1]==1 and not t.near_loot.has(foe.id)):failed("Real loot pickup");return
	await g.send_key_qa(KEY_I)
	if not t.inventory_open or not t.hud.bag.stacks(hero(),t.frame.story).any(func(item):return item.id=="aether" and item.n==balance+1): failed("Bag reward");return
	await photo("Reward")
	# Fog reveals the cells actually traversed, not the home of a moving foe.
	# Save a visited point; a patrol can cross into an adjacent fog cell.
	var visited:Vector3=hero().p
	if not await wait_for(func():return t.Regional.known(t.frame,visited)): failed("Visited cell not surveyed");return
	await g.send_key_qa(KEY_ESCAPE)
	var name_:String=hero().name
	await g.send_key_qa(KEY_ESCAPE)
	if not await wait_for(func():return not t.running and not is_instance_valid(t.local_root)): failed("Exit");return
	if not g.press_menu_button("Play local realm") or not g.press_menu_button("Continue local hero"): failed("Resume");return
	if not await wait_for(func():return t.joined and t.player_art.has(t.local_id()) and t.frame.has("chart")): failed("Rejoin");return
	# Snapshot arrival can precede the reliable private-map packet. A blank
	# placeholder chart is not evidence that the persisted survey was lost.
	if not await wait_for(func():return hero().name==name_ and hero().aether==balance+1 and t.supplies.size()==3 and t.supplies[1]==1 and t.Regional.known(t.frame,visited)):
		failed("Progress not retained after private map arrival");return
	await g.send_key_qa(KEY_ESCAPE)
	if not await wait_for(func():return not t.running): failed("Leave");return
	print("PASS: original shelter nodes, complete unstaged road walk, Bellroad patrol target/telegraph, combat, actual personal salvage and inventory, durable Aether/supply/hero/fog after resume")
	g.queue_free()
	await create_timer(.35).timeout
	quit()
