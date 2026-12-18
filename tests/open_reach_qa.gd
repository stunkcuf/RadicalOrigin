extends SceneTree
## Integration QA in fresh, disposable data directories only. Optional output
## directory for viewport PNGs when running with a graphical renderer.
var g:Node
var t:Node
var shots:=""

func _initialize():
	call_deferred("run")

func failed(reason:String):
	push_error(reason)
	quit(2)

func photo(file:String):
	if shots.is_empty(): return
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	if root.get_texture().get_image().save_png(shots.path_join(file+".png"))!=OK:
		failed("Failed to save "+file)

func wait_for(check:Callable)->bool:
	var limit:=Time.get_ticks_msec()+10000
	while Time.get_ticks_msec()<limit:
		if check.call(): return true
		await process_frame
	return false

func key(code:Key,down:bool):
	var event:=InputEventKey.new()
	event.physical_keycode=code
	event.keycode=code
	event.pressed=down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func hero()->Dictionary:
	return t.frame.players[t.local_id()]

func walk_to(target:Vector3,reach:=1.55)->bool:
	t.yaw=0
	var limit:=Time.get_ticks_msec()+42000
	while Time.get_ticks_msec()<limit:
		var d:Vector3=target-hero().p
		if d.length()<reach: break
		key(KEY_A,d.x<-.86)
		key(KEY_D,d.x>.86)
		key(KEY_W,d.z<-.86)
		key(KEY_S,d.z>.86)
		await create_timer(.08).timeout
	for code in [KEY_A,KEY_D,KEY_W,KEY_S]: key(code,false)
	await create_timer(.26).timeout
	print("Walked to ",hero().p," seeking ",target)
	return hero().p.distance_to(target)<reach+1.6 and t.frame.phase=="outpost"

func look_at_site(site:Vector3,file:String):
	var diff:Vector3=site-hero().p
	t.yaw=atan2(-diff.x,-diff.z)-.08
	t.pitch=3.4
	t.distance=8.5
	await create_timer(.52).timeout
	await photo(file)

func hunt(i:int)->bool:
	var site:Vector3=t.Sim.HUNTS[i]
	var balance:int=hero().aether
	if not await walk_to(site,6.3): return false
	await look_at_site(site,"hunt-"+str(i))
	for j in range(32):
		if hero().aether==balance+1: return true
		if hero().hp<=0: return false
		t.input_event(g.qa_key(KEY_2))
		t.input_event(g.qa_key(KEY_1))
		if hero().hp<75: t.input_event(g.qa_key(KEY_3))
		await create_timer(.25).timeout
	return false

func run():
	var args:=OS.get_cmdline_user_args()
	if not "--isolated-local-qa" in args or FileAccess.file_exists("user://radical_origin_realm_keys.json") or FileAccess.file_exists("user://radical_realm_127_0_0_1_24680.json"):
		failed("Fresh isolated data and --isolated-local-qa required");return
	if args.size()==2: shots=args[1]
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	t=g.trial
	for i in range(2):
		if not g.press_menu_button("Play local realm"): failed("Local entry missing");return
		if i==0:
			t.name_entry.text="Aelia"
			t.style_entry.select(1)
		if not g.press_menu_button("Enter Waystation" if i==0 else "Continue local hero"): failed("Enter failed");return
		if not await wait_for(func():return t.joined and t.player_art.has(t.local_id())): failed("Join failed");return
		await create_timer(.65).timeout
		if i==0:
			if hero().routes!=0 or not await walk_to(t.Sim.STEWARD): failed("Steward");return
			await g.send_key_qa(KEY_E)
			if not await wait_for(func():return hero().commission_active): failed("Commission");return
			if not await walk_to(Vector3(-14,0,12)) or not await walk_to(t.Sim.Reservoir.GATE+Vector3(-2,0,0)): failed("Town gate");return
			await g.send_key_qa(KEY_E)
			await create_timer(.6).timeout
			if t.frame.phase!="outpost" or hero().routes!=0: failed("Uncharted shortcut admitted");return
			if not await walk_to(Vector3(-31,0,-10)): failed("West meadow");return
			await look_at_site(t.Sim.HUNTS[0],"sunfall")
			if not await hunt(0): failed("Grove hunt");return
			if not await walk_to(t.Sim.PASSES[1],16): failed("Pass approach");return
			await look_at_site(t.Sim.PASSES[1],"pass")
			if not await walk_to(t.Sim.PASSES[1]) or hero().routes!=1: failed("West discovery");return
			await g.send_key_qa(KEY_M)
			await photo("atlas")
			await g.send_key_qa(KEY_M)
			if not await walk_to(Vector3(-8,0,-46)) or not await walk_to(Vector3(29,0,-44)): failed("Cross-country");return
			await look_at_site(t.Sim.HUNTS[1],"frost")
			if not await hunt(1): failed("Vale hunt");return
			if not await walk_to(Vector3(22,0,11)) or not await walk_to(t.Sim.WORKSHOP): failed("Return");return
			await g.send_key_qa(KEY_E)
			if not t.armory_open: failed("Forge missing");return
			await g.send_key_qa(KEY_1)
			if not await wait_for(func():return hero().relic==1 and hero().aether==0): failed("Forge purchase");return
			await photo("forge")
			await g.send_key_qa(KEY_ESCAPE)
		else:
			if hero().name!="Aelia" or not hero().commission_active or hero().routes!=1 or hero().relic!=1 or hero().aether!=0: failed("Resume lost progress");return
			if not await walk_to(Vector3(0,0,-14)) or not await walk_to(t.Sim.WILDS_GATE): failed("West shortcut");return
			await g.send_key_qa(KEY_E)
			if not await wait_for(func():return t.frame.phase=="wilds"): failed("Unlocked gate");return
		await g.send_key_qa(KEY_ESCAPE)
		if not await wait_for(func():return not t.running and not is_instance_valid(t.local_root)): failed("Shutdown");return
		await process_frame
	print("PASS: new local mage, commission, locked gate, two hunts on foot, discovery, 2 Aether forge, shutdown, resume, Ashglass shortcut")
	g.queue_free()
	await process_frame
	quit()
