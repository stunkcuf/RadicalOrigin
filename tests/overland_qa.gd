extends "open_reach_qa.gd"

func run():
	var args:=OS.get_cmdline_user_args()
	if args.size()<1 or args[0]!="--isolated-local-qa" or FileAccess.file_exists("user://walk_qa.json"):
		failed("Fresh isolated data required");return
	if args.size()==2: shots=args[1]
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.legacy_saves=true
	g.main_menu()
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
	# Visit the old forest and the far bank first. Neither location discovers
	# the moved town. Walk the final approach without a travel action.
	for point in [g.Land.Sites.OLD[1],Vector3(-96,0,-880),g.Land.SITES[1]+Vector3(0,0,123)]:
		g.place_outdoors(point,0.)
		g.overland_step()
		if g.state.region!=0 or g.state.visited.size()!=1: failed("Early reveal");return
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
	g.place_outdoors(g.Land.SITES[1]+Vector3(0,0,78),0)
	await photo("forest-vista")
	g.place_outdoors(pos,0)
	g.pause_menu()
	if not g.press_menu_button("Save and return to title") or not g.press_menu_button("Continue campaign"): failed("Save menu");return
	if g.outdoor_point().distance_to(pos)>.02 or g.state.region!=1: failed("Lost trail");return
	# Share the Glassrun flow with the realm. Resting at the ford is safe.
	var river=g.Land.Wild.River
	g.place_outdoors(Vector3(0,0,river.bed(0)),0)
	await create_timer(1.).timeout
	if g.outdoor_point().x> -2.: failed("No Glassrun drift");return
	g.place_outdoors(Vector3(-96,0,river.bed(-96)),0)
	var ford:Vector3=g.outdoor_point()
	await create_timer(.65).timeout
	if g.outdoor_point().distance_to(ford)>.02: failed("Ford drift");return
	g.pause_menu()
	if not g.press_menu_button("Save and return to title") or not g.press_menu_button("Continue campaign") or g.outdoor_point().distance_to(ford)>.02:
		failed("Ford resume");return
	print("PASS: Glassrun current, safe ford and campaign resume in the wilderness")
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
	print("PASS: created mage, walked the last stretch into forest with zero tasks, retained HP, hero, camera and landscape, saved and resumed trail, discovered all seven out of order without story rewards")
	g.queue_free()
	await process_frame
	await process_frame
	quit()
