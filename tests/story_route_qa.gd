extends "open_reach_qa.gd"

func choose(index:int):
	await g.send_key_qa(KEY_M)
	var click:InputEventMouseButton=g.qa_mouse(MOUSE_BUTTON_LEFT,true)
	click.position=t.HUD.wayfinder_layout(t.hud.size).rows[index].get_center()
	t.input_event(click)
	t.input_event(g.qa_mouse(MOUSE_BUTTON_LEFT,false))

func final_destination(route:Dictionary)->Variant:
	return route.get("destination",route.get("p"))

func run():
	var args:=OS.get_cmdline_user_args()
	if not "--isolated-local-qa" in args or not OS.get_environment("XDG_DATA_HOME").contains("route-test-"):
		failed("Fresh route test home required");return
	if args.size()>1: shots=args[1]
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	t=g.trial
	g.legacy_saves=true
	g.main_menu()
	if not g.press_menu_button("Play local realm"): failed("Local realm");return
	t.name_entry.text="Aelia"
	t.race_entry.select(4)
	t.style_entry.select(2)
	if not g.press_menu_button("Enter Waystation"): failed("Enter");return
	if not await wait_for(func():return t.joined and t.frame.has("story") and t.player_art.has(t.local_id())): failed("Spawn");return
	t.pitch=3.8
	t.distance=8.
	var site:Vector3=t.Sim.Land.SITES[0]
	var guide:Vector3=site+t.Sim.Story.GUIDE
	var arrival_route:Dictionary=t.route()
	if final_destination(arrival_route)!=guide or not arrival_route.get("trail",false) or t.journal_open or t.map_open: failed("Default trail goal");return
	if t.story_chapter!=0 or t.Wayfinder.precision(arrival_route,t.frame.players[t.local_id()].p): failed("Road clue is not a broad stable chapter");return
	await create_timer(.6).timeout
	await photo("FirstSteps")
	await g.send_key_qa(KEY_M)
	await photo("Journeys")
	await g.send_key_qa(KEY_ESCAPE)
	await choose(1)
	if t.route().get("p")!=t.Sim.STEWARD: failed("Commission");return
	await choose(t.Wayfinder.KEYS.find("free"))
	if not t.route().is_empty(): failed("Free roam");return
	var actions_before_track:int=t.action_seq
	await g.send_key_qa(KEY_T)
	if final_destination(t.route())!=guide or t.action_seq!=actions_before_track: failed("Track");return
	await choose(0)
	if t.map_open or t.route_mode!="story": failed("Pin");return
	print("PASS: fresh arrival shows main story, commission, free roam and story tracking")
	if not await walk_to(Vector3(38,0,20),3.): failed("Walk out");return
	if final_destination(t.route())!=guide: failed("Lost route");return
	await look_at_site(guide,"Outward")
	if not await walk_to(guide+Vector3(0,0,6),3.): failed("Tidewatch");return
	await look_at_site(guide,"Wayfarer")
	if not await walk_to(guide,2.6) or not t.route().line.begins_with("E "): failed("Reach");return
	await g.send_key_qa(KEY_E)
	if not await wait_for(func():return t.journal_open and t.story_page): failed("Talk");return
	await g.send_key_qa(KEY_ESCAPE)
	var shard:Vector3=t.route().p
	if shard!=site+t.Sim.Story.SHARDS[0]: failed("First shard");return
	if t.Wayfinder.precision(t.route(),t.frame.players[t.local_id()].p): failed("Distant fragment pin");return
	await look_at_site(shard,"NextMemory")
	if not await walk_to(shard,2.5): failed("Walk to shard");return
	if not t.Wayfinder.precision(t.route(),t.frame.players[t.local_id()].p): failed("Close fragment clue");return
	await g.send_key_qa(KEY_E)
	if not await wait_for(func():return t.frame.story[0]==1025): failed("Credit");return
	if t.route().p==shard: failed("Old destination");return
	await g.send_key_qa(KEY_I)
	await create_timer(.4).timeout
	if not t.inventory_open or not t.armory_open or t.hud.bag.stacks(t.frame.players[t.local_id()],t.frame.story)[0].id!="memory": failed("Bag");return
	await photo("Inventory")
	var seq:int=t.action_seq
	await g.send_key_qa(KEY_2)
	if t.action_seq!=seq: failed("Bag sent attack");return
	await g.send_key_qa(KEY_TAB)
	if t.inventory_open or not t.armory_open: failed("Forge tab");return
	await photo("Forge")
	await g.send_key_qa(KEY_TAB)
	var click:InputEventMouseButton=g.qa_mouse(MOUSE_BUTTON_LEFT,true)
	click.position=t.hud.size*.5+(t.hud.bag.TRACK.get_center()-t.hud.bag.SIZE*.5)*t.hud.bag.zoom(t.hud.size)
	t.input_event(click)
	t.input_event(g.qa_mouse(MOUSE_BUTTON_LEFT,false))
	if t.armory_open or t.route_mode!="story": failed("Track from bag");return
	print("PASS: bag tracks fragment and blocks hotbar, forge tab")
	print("PASS: retained beyond hub, spoke to guide, collected first fragment and advanced")
	await g.send_key_qa(KEY_ESCAPE)
	if not await wait_for(func():return not t.running and not is_instance_valid(t.local_root)): failed("Exit");return
	await create_timer(.5).timeout
	if not g.press_menu_button("Play local realm") or not g.press_menu_button("Continue local hero"): failed("Resume");return
	if not await wait_for(func():return t.joined and t.frame.has("story") and hero().name=="Aelia"): failed("Resume identity");return
	if t.frame.story[0]!=1025 or final_destination(t.route())==shard: failed("Resume clue or durable credit");return
	print("PASS: Aelia resumed with the same collected memory and a remaining clue")
	await g.send_key_qa(KEY_ESCAPE)
	if not await wait_for(func():return not t.running): failed("Final exit");return
	g.queue_free()
	await create_timer(.5).timeout
	quit()
