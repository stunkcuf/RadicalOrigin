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
	var limit:=Time.get_ticks_msec()+125000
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
	var limit:=Time.get_ticks_msec()+78000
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

func run():
	if not "--isolated-local-qa" in OS.get_cmdline_user_args() or not OS.get_environment("XDG_DATA_HOME").contains("roster-play-field_entry") or FileAccess.file_exists("user://radical_origin_realm_keys.json"):failed("Fresh profile required");return
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.legacy_saves=true
	g.main_menu()
	t=g.trial
	if not g.press_menu_button("Play local realm"):failed("Entry");return
	t.name_entry.text="Orinfriend"
	t.race_entry.select(0)
	t.style_entry.select(1)
	if not g.press_menu_button("Enter Waystation"):failed("Enter");return
	if not await wait_for(func():return t.joined and t.realm_build==3140 and t.frame.get("regional_quests",false) and t.frame.has("story") and t.contract_view.has("route")):failed("Join");return
	await create_timer(.7).timeout
	print("PASS full first login to Waystation ",Time.get_ticks_msec())
	await g.send_key_qa(KEY_J)
	if not t.journal_open or not t.adventure_log_page or not str(t.adventure_log_rows()).contains("Road Watch"):failed("Road Watch in current Adventure Log");return
	print("PASS Road Watch in Adventure Log")
	await g.send_key_qa(KEY_ESCAPE)
	var guide:Vector3=t.Sim.Land.SITES[0]+t.Sim.Story.GUIDE
	for pt:Vector3 in [Vector3(22,0,11),Vector3(65,0,20),Vector3(130,0,44),Vector3(188,0,44),Vector3(188,0,58),guide]:
		if not await walk_to(pt,1.35):failed("Road "+str(pt));return
	print("Arrived at guide ",t.prompt())
	await g.send_key_qa(KEY_E)
	if not await wait_for(func():return t.frame.story[0]&t.Sim.Story.TALK and t.journal_open):failed("Journal");return
	print("PASS physical walk, E and quest journal")
	t.leave("QA complete")
	g.queue_free()
	for i in 4:await process_frame
	quit(0)
