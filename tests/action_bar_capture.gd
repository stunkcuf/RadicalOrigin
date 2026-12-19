extends "open_reach_qa.gd"
## Actual local authority, normal player controls; no progression fixtures.
func click(point:Vector2):
	var event:=InputEventMouseButton.new()
	event.button_index=MOUSE_BUTTON_LEFT
	event.position=point
	event.pressed=true
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await process_frame
	event.pressed=false
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await process_frame

func interact(at:Vector3,check:Callable)->bool:
	if not await walk_to(at,1.7): return false
	await g.send_key_qa(KEY_E)
	return await wait_for(check)

func run():
	var args:=OS.get_cmdline_user_args()
	if not "--isolated-local-qa" in args or not OS.get_environment("XDG_DATA_HOME").contains("route-test-") or FileAccess.file_exists("user://radical_origin_realm_keys.json"):failed("Fresh isolated QA required");return
	if args.size()==2: shots=args[1]
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.legacy_saves=true
	g.main_menu()
	t=g.trial
	if not g.press_menu_button("Play local realm"):failed("Start");return
	t.name_entry.text="Kaela"
	t.race_entry.select(2)
	t.style_entry.select(1)
	if not g.press_menu_button("Enter Waystation"):failed("Create");return
	if not await wait_for(func():return t.joined and t.realm_build==3026 and t.supplies==[0,0,0] and is_instance_valid(t.hud)):failed("Join");return
	await create_timer(.65).timeout
	var hud=t.hud
	var first:Rect2=hud.slot_rect(0)
	var second:Rect2=hud.slot_rect(1)
	if hud.hot_slot(first.get_center())!=1 or hud.hot_slot(second.get_center())!=2 or hud.hot_slot(hud.slot_rect(4).get_center())!=t.Sim.Supplies.DRINK:failed("Town slot hit");return
	await photo("Arrival")
	await g.send_key_qa(KEY_I)
	if hud.hot_slot(first.get_center())!=0:failed("Modal click guard");return
	await g.send_key_qa(KEY_ESCAPE)
	if not await interact(t.Sim.STEWARD,func():return hero().commission_active):failed("Accept commission");return
	for j in range(3):
		if not await interact(t.Sim.LUMEN_NODES[j],func():return hero().ore==j+1):failed("Gather commission");return
	if not await interact(t.Sim.WORKSHOP,func():return hero().seal==1):failed("Craft seal");return
	if not await interact(t.Sim.STEWARD,func():return not hero().commission_active and hero().aether==1):failed("Claim reward");return
	print("PASS: commission accepted, three resources, forged and claimed")
	if not await walk_to(Vector3(-26,0,25),1.7):failed("Travel to resin");return
	await g.send_key_qa(KEY_E)
	if not await wait_for(func():return t.supplies==[0,1,0]):failed("Resin");return
	if not await walk_to(Vector3(27,0,28),1.7):failed("Travel to leaf");return
	await g.send_key_qa(KEY_E)
	if not await wait_for(func():return t.supplies==[1,1,0]):failed("Leaf");return
	# Walk away from interactive sites. Quiet wilderness still has the same
	# clickable slots, and the actual character identity and HP card.
	if not await walk_to(Vector3(33,0,40),1.8):failed("Quiet travel");return
	await create_timer(.5).timeout
	if not hud.exploring() or hud.slot_rect(0)!=first or hud.hot_slot(first.get_center())!=1:failed("Stable quiet action bar");return
	await photo("FieldSkills")
	await click(hud.slot_rect(3).get_center())
	if not await wait_for(func():return hero().dodge>.2):failed("Clickable quiet dodge");return
	print("PASS: visible stable quiet bar and real mouse dodge")
	if not await walk_to(Vector3(27,0,25),2.0):failed("Return via path");return
	if not await walk_to(Vector3(8,0,22),2.0):failed("Path to west");return
	if not await walk_to(Vector3(-26,0,25),2.0):failed("West path");return
	if not await interact(t.Sim.Herbs.point(Vector2i(-1,-1)),func():return t.supplies==[2,1,0]):failed("Second leaf");return
	var site:Vector3=t.Sim.HUNTS[0]
	if not await walk_to(site,6.):failed("Wild hunt");return
	if not await wait_for(func():return t.frame.foes.values().any(func(e):return e.p.distance_to(hero().p)<=10.2)):failed("Nearby foe");return
	await g.send_key_qa(KEY_TAB)
	var target:Dictionary=t.selected_target()
	if target.is_empty():failed("Select");return
	var before:float=target.hp
	await click(first.get_center())
	if not await wait_for(func():return t.selected_target().get("hp",0.)<before):failed("Clicked attack");return
	await look_at_site(target.p,"CombatSkills")
	var balance:int=hero().aether
	for j in range(110):
		if hero().aether>balance:break
		if hero().hp<=0:failed("Defeated");return
		if hero().hp<70: t.input_event(g.qa_key(KEY_3))
		if t.selected_target().is_empty(): await g.send_key_qa(KEY_TAB)
		t.input_event(g.qa_key(KEY_1))
		t.input_event(g.qa_key(KEY_2))
		await create_timer(.24).timeout
	if hero().aether<=balance:failed("Combat reward");return
	var earned:int=hero().aether
	await create_timer(9.).timeout
	await g.send_key_qa(KEY_U)
	await g.send_key_qa(KEY_U)
	if not await wait_for(func():return hero().p.length()<30.):failed("Safe return");return
	if not await walk_to(t.Sim.WORKSHOP,1.7):failed("Forge");return
	await g.send_key_qa(KEY_I)
	await create_timer(.35).timeout
	var bag=t.hud.bag
	await click(t.hud.size*.5+(bag.BREW.get_center()-bag.SIZE*.5)*bag.zoom(t.hud.size))
	if not await wait_for(func():return t.supplies==[0,0,1]):failed("Brew tonic");return
	await photo("Brewed")
	await g.send_key_qa(KEY_ESCAPE);await g.send_key_qa(KEY_ESCAPE)
	if not await wait_for(func():return not t.running and not is_instance_valid(t.local_root)):failed("Leave");return
	await process_frame
	if not g.press_menu_button("Play local realm") or not g.press_menu_button("Continue local hero"):failed("Resume");return
	if not await wait_for(func():return t.joined and hero().name=="Kaela" and hero().commissions==1 and hero().aether==earned and t.supplies==[0,0,1]):failed("Persistent rewards");return
	await g.send_key_qa(KEY_I)
	await create_timer(.35).timeout
	await photo("Resumed")
	await g.send_key_qa(KEY_ESCAPE);await g.send_key_qa(KEY_ESCAPE)
	if not await wait_for(func():return not t.running):failed("Exit");return
	print("PASS: actual full journey, UI click combat/dodge, quest, gathering, tonic craft, exit/rejoin same hero and rewards")
	g.queue_free()
	await create_timer(.5).timeout
	quit()
