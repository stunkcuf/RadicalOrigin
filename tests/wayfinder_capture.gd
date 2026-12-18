extends SceneTree
## Developer-only visual QA: actual game scene + loopback dedicated server.
## Run with --path game --script /path/tests/wayfinder_capture.gd -- <port> <output>
## For idle supporting peers use -- <port> idle <name> <people> <style>.
var game:Node3D
var trial:Node
var output:=""
var port:=25009

func _initialize():
	call_deferred("run")

func until(check:Callable,seconds:float)->bool:
	var deadline:=Time.get_ticks_msec()+int(seconds*1000)
	while Time.get_ticks_msec()<deadline:
		if check.call(): return true
		await process_frame
	return false

func key(code:Key,down:bool):
	var e:=InputEventKey.new()
	e.keycode=code
	e.physical_keycode=code
	e.pressed=down
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func tap(code:Key):
	key(code,true)
	key(code,false)

func capture(name_:String):
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img:=root.get_texture().get_image()
	if img==null or img.is_empty() or img.save_png(output.path_join(name_))!=OK:
		push_error("Capture failed: "+name_)
		quit(2)
		return
	print("CAPTURE: "+name_+" "+str(img.get_size()))

func run():
	var args:=OS.get_cmdline_user_args()
	port=int(args[0])
	output=args[1]
	var idle:=output=="idle"
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	trial=game.trial
	var chosen:Dictionary={"name":args[2] if idle else "Reincarnate","people":int(args[3]) if idle else 0,"style":int(args[4]) if idle else 1}
	if not trial.begin(false,"127.0.0.1",port,chosen,true,true):
		push_error("Could not join screenshot realm")
		quit(2);return
	if not await until(func():return trial.joined and trial.player_art.has(trial.local_id()),30):
		push_error("Screenshot client did not join")
		quit(2);return
	print("JOINED: "+chosen.name)
	if idle:
		await create_timer(1.4).timeout
		key(KEY_W,true)
		await create_timer(1.35).timeout
		key(KEY_W,false)
		await create_timer(120).timeout
		quit();return
	if not await until(func():return trial.player_art.size()>=4,30):
		push_error("Four-hero capture roster missing")
		quit(2);return
	key(KEY_W,true)
	await create_timer(.86).timeout
	key(KEY_W,false)
	await create_timer(1.2).timeout
	await capture("01-waystation.png")
	tap(KEY_M)
	if not trial.map_open:
		push_error("Wayfinder map did not open")
		quit(2);return
	await capture("02-wayfinder-atlas.png")
	var click:=InputEventMouseButton.new()
	click.button_index=MOUSE_BUTTON_LEFT
	click.position=trial.HUD.wayfinder_layout(trial.hud.size).rows[6].get_center()
	click.pressed=true
	Input.parse_input_event(click)
	Input.flush_buffered_events()
	click=click.duplicate()
	click.pressed=false
	Input.parse_input_event(click)
	Input.flush_buffered_events()
	if trial.route_mode!="tideglass" or trial.map_open:
		push_error("Route card did not track Tideglass")
		quit(2);return
	# Walk by actual movement intents, reusing the normal client input path.
	var target:Vector3=trial.Reservoir.GATE
	var limit:=Time.get_ticks_msec()+25000
	while Time.get_ticks_msec()<limit:
		var me:Dictionary=trial.frame.players[trial.local_id()]
		var diff:Vector3=target-me.p
		if diff.length()<2.0: break
		key(KEY_A,diff.x<-.8)
		key(KEY_D,diff.x>.8)
		key(KEY_W,diff.z<-.8)
		key(KEY_S,diff.z>.8)
		await create_timer(.15).timeout
	for code in [KEY_A,KEY_D,KEY_W,KEY_S]: key(code,false)
	await create_timer(.4).timeout
	if trial.frame.players[trial.local_id()].p.distance_to(target)>trial.Reservoir.GATE_REACH:
		push_error("Could not reach reservoir gate")
		quit(2);return
	await capture("03-tideglass-gate.png")
	tap(KEY_E)
	if not await until(func():return trial.frame.get("phase","")=="reservoir" and trial.zone_reservoir,15):
		push_error("Travel through Tideglass gate failed")
		quit(2);return
	await create_timer(1.5).timeout
	var engineer:Vector3=trial.Reservoir.ENGINEER+Vector3(1.95,0,.4)
	var until_sola:=Time.get_ticks_msec()+12000
	while Time.get_ticks_msec()<until_sola:
		var me:Dictionary=trial.frame.players[trial.local_id()]
		var diff:Vector3=engineer-me.p
		if diff.length()<.72: break
		key(KEY_D,diff.x>.46)
		key(KEY_A,diff.x<-.46)
		key(KEY_W,diff.z<-.46)
		key(KEY_S,diff.z>.46)
		await create_timer(.09).timeout
	for code in [KEY_A,KEY_D,KEY_W,KEY_S]: key(code,false)
	await create_timer(.6).timeout
	if trial.frame.players[trial.local_id()].p.distance_to(trial.Reservoir.ENGINEER)>trial.Reservoir.USE_REACH:
		push_error("Could not reach Sola")
		quit(2);return
	await capture("04-tideglass-reservoir.png")
	tap(KEY_E)
	if not await until(func():return trial.frame.get("reservoir_state",0)==trial.Reservoir.PUMPS and trial.foe_art.size()==2,10):
		push_error("Reservoir encounter did not start")
		quit(2);return
	key(KEY_W,true)
	await create_timer(1.4).timeout
	key(KEY_W,false)
	await create_timer(.8).timeout
	await capture("05-tideglass-guardians.png")
	tap(KEY_2)
	if not await until(func():return trial.frame.foes.values().any(func(foe):return foe.hp<foe.max_hp),4):
		push_error("Expected real spell damage")
		quit(2);return
	await capture("06-astral-surge.png")
	trial.request_exit()
	await until(func():return not trial.running,6)
	game.queue_free()
	for i in range(6): await RenderingServer.frame_post_draw
	quit()
