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

func run():
	var args:=OS.get_cmdline_user_args()
	if not "--isolated-local-qa" in args or FileAccess.file_exists("user://radical_origin_realm_keys.json") or FileAccess.file_exists("user://radical_realm_127_0_0_1_24680.json"):
		failed("Use a fresh isolated QA home and --isolated-local-qa");return
	if args.size()==2: shots=args[1]
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.legacy_saves=true
	g.main_menu()
	t=g.trial
	var frame_rate:=Engine.max_fps
	await photo("07-title")
	for i in range(2):
		if not g.press_menu_button("Play local realm"):
			failed("Local entry missing");return
		if i==0:
			t.name_entry.text="Aelia"
			t.style_entry.select(1)
			await photo("08-local-hero")
		if not g.press_menu_button("Enter Waystation" if i==0 else "Continue local hero"):
			failed("Local launch or resume missing");return
		if not await wait_for(func():return t.joined and t.player_art.has(t.local_id())):
			failed("Local authority did not admit hero");return
		if t.local_server.local_owner!=t.local_id() or t.local_server.host_addr!="127.0.0.1" or t.local_server.sim.players.size()!=1 or Engine.max_fps!=frame_rate:
			failed("Local authority isolation failed");return
		var hero:Dictionary=t.frame.players[t.local_id()]
		if hero.name!="Aelia" or hero.style!=1 or hero.commission_active!=(i==1):
			failed("Hero or commission did not persist");return
		if i==0:
			await create_timer(.65).timeout
			var limit:=Time.get_ticks_msec()+10000
			while Time.get_ticks_msec()<limit:
				var d:Vector3=t.Sim.STEWARD-t.frame.players[t.local_id()].p
				if d.length()<1.9: break
				key(KEY_A,d.x<-.7)
				key(KEY_D,d.x>.7)
				key(KEY_W,d.z<-.7)
				key(KEY_S,d.z>.7)
				await create_timer(.12).timeout
			for code in [KEY_A,KEY_D,KEY_W,KEY_S]: key(code,false)
			await create_timer(.3).timeout
			await g.send_key_qa(KEY_E)
			if not await wait_for(func():return t.frame.players[t.local_id()].commission_active):
				failed("Steward did not accept commission");return
		await g.send_key_qa(KEY_J)
		if not t.journal_open: failed("Journal did not open");return
		if i==1: await photo("09-resumed-journal")
		await g.send_key_qa(KEY_ESCAPE)
		await g.send_key_qa(KEY_ESCAPE)
		if not await wait_for(func():return not t.running and not is_instance_valid(t.local_root)):
			failed("Authority did not shut down");return
		await process_frame
	print("PASS: local title launch, private authority, movement, commission, J, Esc, rebind and hero + quest resume")
	if not shots.is_empty():
		g.save_path="user://radical_feedback_test.json"
		g.creation()
		g.build="Mage"
		g.stats=g.L.PRESETS.Mage.duplicate()
		g.start_new()
		await create_timer(.5).timeout
		await photo("10-shattered-shores")
		# Controlled occlusion test. This artificial wall is never shipped.
		var wall:Node3D=g.box(g.world,g.hero.position+Vector3(0,2.0,4.2),Vector3(6,6,.4),Color("#423135"))
		await photo("qa-only-occluded")
		wall.free()
		g.hero.position=g.enemies[0].n.position+Vector3(2,0,5)
		g.cam.position=g.hero.position+Vector3(1.35,g.camera_pitch,g.camera_dist)
		await create_timer(.45).timeout
		g.attack(false)
		await photo("11-shore-combat")
	g.queue_free()
	await process_frame
	quit()
