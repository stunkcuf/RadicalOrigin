extends "open_reach_qa.gd"
## Actual campaign renderer. Use explicit QA placements to inspect distant
## landscapes, no gameplay teleport command. Traverse the starter edge on foot.
func run():
	var args:=OS.get_cmdline_user_args()
	if args.size()<1 or args[0]!="--isolated-local-qa" or FileAccess.file_exists("user://terrain_qa.json"):
		failed("Fresh isolated directory required");return
	if args.size()==2: shots=args[1]
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.legacy_saves=true
	g.main_menu()
	g.save_path="user://terrain_qa.json"
	if not g.press_menu_button("New reincarnation"): failed("Title");return
	g.build="Mage"
	g.stats=g.L.PRESETS.Mage.duplicate()
	g.create_name.text="Aelia"
	g.start_new()
	var wild=g.Land.Wild
	var stream=g.continent.get_node("Continent")
	g.camera_dist=12.6
	g.camera_pitch=4.7
	g.place_outdoors(Vector3(309,0,24),-PI*.5)
	var hero_id:int=g.hero.get_instance_id()
	key(KEY_W,true)
	var start:=Time.get_ticks_msec()
	while g.outdoor_point().x<325 and Time.get_ticks_msec()-start<40000: await process_frame
	key(KEY_W,false)
	if g.outdoor_point().x<325 or g.hero.get_instance_id()!=hero_id: failed("Starter seam");return
	var resume:Vector3=g.outdoor_point()
	g.pause_menu()
	if not g.press_menu_button("Save and return to title") or not g.press_menu_button("Continue campaign") or g.outdoor_point().distance_to(resume)>.05:
		failed("Outside resume");return
	g.message_time=0
	await photo("east")
	for i in range(wild.NAMES.size()):
		var focus:Vector3=wild.point(wild.LOCATIONS[i])
		if i==0: focus.x+=1100.
		if wild.province(focus)!=i: failed("Reference point "+str(i));return
		var eyes:=focus
		var best:=-INF
		var view:=0.
		# Look downhill into a valley, keeping the same player camera.
		for dx in range(-5,6):
			for dz in range(-5,6):
				var p:=focus+Vector3(dx*36,0,dz*36)
				for turn in range(8):
					var angle:=turn*PI*.25
					var f:=Vector3.FORWARD.rotated(Vector3.UP,angle)
					var grade:float=wild.height(p)-wild.height(p+f*55)
					var score:float=minf(grade,30)-absf(wild.height(p-f*9)-wild.height(p))*2.+wild.height(p+f*136)*.09
					if i in [2,5] and wild.height(p+f*24)>wild.height(p): score-=50.
					if score>best:
						best=score
						eyes=p
						view=angle
		g.place_outdoors(eyes,view)
		g.hero.rotation.y=view
		stream.follow(eyes,true)
		await process_frame
		if stream.patches.size()>25 or stream.patches.is_empty(): failed("Tile budget");return
		print("Sampled ",i," at ",eyes," altitude ",g.hero.position.y," tiles ",stream.patches.size())
		if i in [0,2,3,4,5,7,9,10]: await photo("province-"+str(i))
	print("PASS: walked across old eastern boundary, same hero, outdoor save and resume, eleven terrain samples with bounded streaming")
	g.queue_free()
	await process_frame
	await process_frame
	quit()
