extends "open_reach_qa.gd"
const Journey=preload("res://realm_journey.gd")
const Sim=preload("res://trial_sim.gd")

func board()->bool:
	await g.send_key_qa(KEY_J)
	return t.journal_open and t.journey_page and t.journey_cards().size()==4 and t.physical_move()==Vector2.ZERO

func click_goal(index:int):
	var e:=InputEventMouseButton.new()
	e.button_index=MOUSE_BUTTON_LEFT
	e.pressed=true
	e.position=Journey.layout(t.hud.size).buttons[index].get_center()
	t.input_event(e)
	await process_frame

func run():
	if not "--isolated-local-qa" in OS.get_cmdline_user_args() or not OS.get_environment("XDG_DATA_HOME").contains("journey-"):failed("Isolated QA required");return
	for view in [Vector2(640,360),Vector2(800,450),Vector2(1280,720),Vector2(1920,1080)]:
		var layout:=Journey.layout(view)
		var screen:=Rect2(Vector2.ZERO,view)
		if not screen.encloses(layout.panel):failed("Panel bounds");return
		for i in range(4):
			if not layout.panel.encloses(layout.rows[i]) or not layout.rows[i].encloses(layout.buttons[i]) or (i>0 and layout.rows[i-1].intersects(layout.rows[i])):failed("Row bounds");return
	var f:Dictionary={"realm":true,"phase":"outpost","story":Sim.Story.EMPTY.duplicate()}
	var sample:Dictionary={"hp":100.,"commissions":2,"armor":[0,0],"weapon_choice":[0,0],"aether":2,"expeditions":1,"heartwood":0,"tidal":0}
	if Journey.cards(f,sample,[2,2,0],[130,1,0,0],3064)[1].action!="armor_recipe" or Journey.cards(f,sample,[2,1,0],[130,1,0,0],3064)[1].action!="armor_recipe" or Journey.cards(f,sample,[2,2,0],[130,1,0,0],3047)[1].action!="bag":failed("Armor affordability / old authority");return
	sample.armor=[1,1];sample.aether=3
	if Journey.cards(f,sample,[2,2,0],[130,1,0,0],3064)[1].action!="weapon_recipe" or Journey.cards(f,sample,[0,0,1],[130,1,0,0],3064)[1].action!="weapon_recipe":failed("Weapon plan");return
	f.hub_fault=true
	if not Journey.cards(f,sample,[2,2,0],[130,1,0,0],3064).is_empty():failed("Storage fault");return
	f.hub_fault=false;f.phase="frontier"
	if Journey.cards(f,sample,[2,2,0],[130,1,0,0],3064)[3].action!="return":failed("Return in expedition");return
	g=load("res://main.tscn").instantiate();root.add_child(g);g.legacy_saves=true;g.main_menu();t=g.trial
	if not g.press_menu_button("Play local realm"):failed("Local entry");return
	t.name_entry.text="JourneyTest";t.race_entry.select(4);t.style_entry.select(1)
	if not g.press_menu_button("Enter Waystation"):failed("Create");return
	if not await wait_for(func():return t.joined and t.advancement.size()==4 and t.frame.has("story") and t.player_art.has(t.local_id())):failed("Join");return
	await create_timer(.65).timeout
	var start_route:String=t.current_route()
	var seq:int=t.action_seq
	if not await board() or t.current_route()!=start_route or t.journey_cards()[1].action!="commission":failed("Fresh hero advice, no auto switch");return
	await g.send_key_qa(KEY_TAB)
	if t.journey_page or t.memory_page:failed("Existing journal reachable");return
	await g.send_key_qa(KEY_TAB)
	if not t.memory_page:failed("River notes reachable");return
	await g.send_key_qa(KEY_TAB)
	if not t.journey_page:failed("Journey tab cycle");return
	await click_goal(1)
	if t.journal_open or t.route_mode!="commission" or t.action_seq!=seq or hero().commission_active:failed("Click tracks without accepting");return
	for i in range(2):
		if i>0:
			if not await board():failed("Second commission board");return
			await g.send_key_qa(KEY_2)
		if not await walk_to(Sim.STEWARD):failed("Steward");return
		await g.send_key_qa(KEY_E)
		if not await wait_for(func():return hero().commission_active):failed("Accept");return
		if not await board() or not t.journey_cards()[1].detail.contains("Gather Lumenstone"):failed("Gather advice");return
		await g.send_key_qa(KEY_ESCAPE)
		for j in range(3):
			if not await walk_to(Sim.LUMEN_NODES[j]):failed("Gather walk");return
			await g.send_key_qa(KEY_E)
			if not await wait_for(func():return hero().ore==j+1):failed("Gather");return
		if not await board() or not t.journey_cards()[1].detail.contains("Forge the seal"):failed("Forge advice");return
		await g.send_key_qa(KEY_ESCAPE)
		if not await walk_to(Sim.WORKSHOP):failed("Forge walk");return
		await g.send_key_qa(KEY_E)
		if not await wait_for(func():return hero().seal==1):failed("Forge");return
		if t.armory_open:await g.send_key_qa(KEY_ESCAPE)
		if not await board() or not t.journey_cards()[1].detail.contains("Deliver the seal"):failed("Delivery advice");return
		await g.send_key_qa(KEY_ESCAPE)
		if not await walk_to(Sim.STEWARD):failed("Return");return
		await g.send_key_qa(KEY_E)
		if not await wait_for(func():return hero().commissions==i+1 and int(t.advancement[0])==(i+1)*65):failed("Reward");return
		await create_timer(.65).timeout
	if not await board() or t.journey_cards()[1].action!="skills":failed("Level up advice");return
	seq=t.action_seq
	await g.send_key_qa(KEY_2)
	if not t.armory_open or not t.skill_view or t.action_seq!=seq:failed("Open mastery without spending");return
	await g.send_key_qa(KEY_1)
	if not await wait_for(func():return t.advancement==[130,1,0,0]):failed("Training");return
	if not await board() or t.journey_cards()[1].action!="armor_recipe" or not t.journey_cards()[1].title.contains("chest"):failed("Gear after training");return
	seq=t.action_seq
	await g.send_key_qa(KEY_2)
	if t.journal_open or t.current_route()!="armor_recipe" or t.action_seq!=seq:failed("Track gear without action");return
	await g.send_key_qa(KEY_I)
	if not t.armory_open or not t.inventory_open or t.skill_view:failed("Open bag");return
	await g.send_key_qa(KEY_ESCAPE)
	if not await board():failed("Open board");return
	await g.send_key_qa(KEY_4)
	if t.journal_open or t.current_route()!="ashglass":failed("Expedition tracking");return
	await g.send_key_qa(KEY_ESCAPE)
	if not await wait_for(func():return not t.running and not is_instance_valid(t.local_root)):failed("Exit");return
	await create_timer(.4).timeout
	if not g.press_menu_button("Play local realm") or not g.press_menu_button("Continue local hero"):failed("Resume");return
	if not await wait_for(func():return t.joined and t.advancement==[130,1,0,0] and hero().commissions==2):failed("Resume progression");return
	if not await board() or not t.journey_cards()[1].title.contains("chest") or hero().name!="JourneyTest":failed("Recomputed advice");return
	await g.send_key_qa(KEY_ESCAPE);await g.send_key_qa(KEY_ESCAPE)
	if not await wait_for(func():return not t.running):failed("Final exit");return
	print("PASS: new hero, explicit mouse/keyboard tracking without action, old pages intact, two commission loops, actual gather/forge/delivery guidance, level-up/train, bag and expedition, same hero resume, four layouts and fallback guards")
	g.queue_free();await process_frame;quit()
