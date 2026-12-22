extends SceneTree
const Site=preload("res://capital_beacon_site.gd")
const Land=preload("res://reach_art.gd")
const Sim=preload("res://trial_sim.gd")
func _initialize():run.call_deferred()
func run():
	var dest:=OS.get_environment("XDG_DATA_HOME")
	if not dest.contains("roster-play-") or not "--isolated-local-qa" in OS.get_cmdline_user_args():quit(3);return
	var g:Node=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.clear_world()
	g.overlay.hide()
	g.atmosphere(5)
	Land.create(g)
	var c:=Site.CENTER
	g.world.get_node("Continent").follow(c,true)
	var mark:Node3D=g.world.get_node("CapitalBeaconApprovedV1")
	if mark.get_node("ApprovedBeaconV1").scene_file_path!="res://assets/world/capital-beacon-v1.glb" or mark.get_node("ApprovedPreviewBeam").mesh.height!=30.:quit(2);return
	var sim:=Sim.new()
	sim.phase="outpost"
	sim.realm=true
	var checks:=0
	for direction:Vector3 in [Vector3.RIGHT,Vector3.LEFT,Vector3.BACK,Vector3.FORWARD]:
		for radius in [.28,.55]:
			var at:=c+direction*24.
			var high:=0.
			for n in 60:
				var want:=at-direction*.25
				at=sim.walk(at,-direction*.25,radius)
				high=maxf(high,Site.floor_offset(at))
				if not at.is_equal_approx(want):push_error("Blocked stair "+str(want));quit(2);return
				checks+=1
			if high<3.:quit(2);return
			for n in 14:at=sim.walk(at,-direction*.25,radius)
			if at.distance_to(c)<Site.CORE_RADIUS+radius-.005:push_error("Core");quit(2);return
			for n in 72:at=sim.walk(at,direction*.25,radius)
			if at.distance_to(c)<24.:quit(2);return
			checks+=2
	print("PASS capital ",checks," including all four stairs, core and return")
	if DisplayServer.get_name()!="headless":
		g.cam.current=true
		g.cam.fov=86.
		g.cam.position=mark.global_position+Vector3(0,2.6,23)
		g.cam.look_at(mark.global_position+Vector3.UP*15.)
		for k in 9:await RenderingServer.frame_post_draw
		if root.get_texture().get_image().save_png(dest+"/beacon.png")!=OK:quit(2);return
	g.queue_free()
	await process_frame
	await process_frame
	quit(0)
