extends "open_reach_qa.gd"

func drag(delta:Vector2,button:=MOUSE_BUTTON_RIGHT):
	t.input_event(g.qa_mouse(button,true))
	motion(delta)
	t.input_event(g.qa_mouse(button,false))

func motion(delta:Vector2):
	var move:=InputEventMouseMotion.new()
	move.relative=delta
	move.screen_relative=delta
	t.input_event(move)

func run():
	var args:=OS.get_cmdline_user_args()
	if args.is_empty() or args[0]!="--isolated-local-qa" or not OS.get_environment("XDG_DATA_HOME").contains("orbit-test-"):
		failed("Fresh camera test home required");return
	if args.size()>1: shots=args[1]
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	t=g.trial
	if not g.press_menu_button("Settings"): failed("Open settings");return
	await g.restoration_layout_qa("Camera controls")
	await photo("MouseLook")
	if not g.press_menu_button("Vertical   •   Normal"): failed("Vertical setting");return
	g.invert_vertical=false
	g.load_camera_settings()
	if not g.invert_vertical or g.invert_horizontal: failed("Save vertical only");return
	if not g.press_menu_button("Horizontal   •   Normal"): failed("Horizontal setting");return
	if not g.press_menu_button("Vertical   •   Inverted"): failed("Restore vertical");return
	g.load_camera_settings()
	if g.invert_vertical or not g.invert_horizontal: failed("Save horizontal only");return
	if not g.press_menu_button("Horizontal   •   Inverted"): failed("Restore horizontal");return
	g.load_camera_settings()
	if g.invert_vertical or g.invert_horizontal: failed("Defaults");return
	if not g.press_menu_button("Back"): failed("Close settings");return
	g.legacy_saves=true
	g.main_menu()
	if not g.press_menu_button("Play local realm"): failed("Local test");return
	t.name_entry.text="Aelia"
	t.race_entry.select(4)
	t.style_entry.select(2)
	if not g.press_menu_button("Enter Waystation"): failed("World");return
	if not await wait_for(func():return t.joined and t.player_art.has(t.local_id())): failed("Spawn");return
	await create_timer(1.).timeout
	var facing:Vector3=-g.cam.global_basis.z
	var pitch:float=t.pitch
	var yaw:float=t.yaw
	drag(Vector2(0,-85))
	await create_timer(.7).timeout
	if -g.cam.global_basis.z.y<=facing.y+.1 or t.pitch>=pitch or t.yaw!=yaw: failed("Drag up must look up");return
	await photo("LookUp")
	drag(Vector2(0,165))
	await create_timer(.7).timeout
	if -g.cam.global_basis.z.y>=facing.y-.1 or t.pitch<=pitch or t.yaw!=yaw: failed("Drag down must look down");return
	await photo("LookDown")
	var after:float=t.pitch
	motion(Vector2(45,-25))
	if t.drag!=0 or t.pitch!=after or t.yaw!=yaw: failed("Released camera moved");return
	drag(Vector2(70,0))
	await create_timer(.6).timeout
	if -g.cam.global_basis.z.x<=facing.x+.2 or t.pitch!=after: failed("Drag right");return
	drag(Vector2(-140,0),MOUSE_BUTTON_MIDDLE)
	await create_timer(.6).timeout
	if -g.cam.global_basis.z.x>=facing.x-.2 or t.pitch!=after: failed("Drag left");return
	var left:float=t.yaw
	g.invert_vertical=true
	g.invert_horizontal=true
	drag(Vector2(20,30))
	if t.pitch>=after or t.yaw<=left: failed("Optional axis inversion");return
	await g.send_key_qa(KEY_ESCAPE)
	if not await wait_for(func():return not t.running): failed("Exit");return
	print("PASS: camera settings persisted independently, up/down/right/left view direction, release, RMB and middle drag, inversion")
	quit()
