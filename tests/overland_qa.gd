extends "open_reach_qa.gd"

func run():
	var args:=OS.get_cmdline_user_args()
	if args.size()<1 or args[0]!="--isolated-local-qa" or FileAccess.file_exists("user://walk_qa.json"):
		failed("Fresh isolated data required");return
	if args.size()==2: shots=args[1]
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.save_path="user://walk_qa.json"
	if not g.press_menu_button("New reincarnation"): failed("Title");return
	g.build="Mage"
	g.stats=g.L.PRESETS.Mage.duplicate()
	g.create_name.text="Aelia"
	g.start_new()
	if not g.active or not g.in_wilderness(): failed("Ridge spawn");return
	var player:Node3D=g.hero
	var camera:Camera3D=g.cam
	var terrain:Node3D=g.continent
	await photo("first-light")
	g.hp-=17
	var original:int=g.hp
	g.camera_yaw=0.
	key(KEY_W,true)
	var started:=Time.get_ticks_msec()
	while g.state.region==0 and Time.get_ticks_msec()-started<45000:
		await process_frame
	key(KEY_W,false)
	await process_frame
	if g.state.region!=1 or g.hp!=original or g.cam!=camera or g.hero!=player or g.continent!=terrain or not g.state.cleared_regions.is_empty():
		failed("On foot crossing failed "+str(g.outdoor_point()));return
	await photo("forest")
	var pos:Vector3=g.outdoor_point()
	g.place_outdoors(Vector3(147,0,-93),0)
	await photo("forest-vista")
	g.place_outdoors(pos,0)
	g.pause_menu()
	if not g.press_menu_button("Save and return to title") or not g.press_menu_button("Continue campaign"): failed("Save menu");return
	if g.outdoor_point().distance_to(pos)>.02 or g.state.region!=1: failed("Lost trail");return
	# Jump to test coordinates, then use normal watershed detection. Late
	# regions must never synthesize rewards or discoveries in skipped ones.
	for i in [6,3,5,4,2,0]:
		g.walk_region_qa(i)
		if g.state.region!=i or not g.state.cleared_regions.is_empty() or g.state.gold!=0 or g.read_save().is_empty():
			failed("Sparse discovery "+str(i));return
		if i==6 and g.RegionProgress.unlocked(g.state,5): failed("Skipped region unlocked");return
	if g.state.visited.size()!=7: failed("Missing visits");return
	g.place_outdoors(Vector3(-123,0,77),.59)
	g.overland_step()
	await photo("solo-falls")
	g.place_outdoors(g.Land.START,-2.37)
	g.overland_step()
	await g.send_key_qa(KEY_M)
	await photo("eldryth")
	await g.send_key_qa(KEY_M)
	print("PASS: created mage, held W into forest with zero tasks, retained HP, hero, camera and landscape, saved and resumed trail, discovered all seven out of order without story rewards")
	g.queue_free()
	await process_frame
	await process_frame
	quit()
