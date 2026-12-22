extends SceneTree
const Sites=preload("res://settlement_sites.gd")
const Ground=preload("res://reach_art.gd")
const SITE=Sites.POINTS[5]
func _initialize():run.call_deferred()
func run():
	var dest:=OS.get_environment("XDG_DATA_HOME")
	if not dest.contains("stonewake-fit-") or not "--isolated-local-qa" in OS.get_cmdline_user_args() or DisplayServer.get_name()=="headless":quit(3);return
	var g:Node=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.clear_world()
	g.overlay.hide()
	g.state.region=5
	g.atmosphere(5)
	var terrain:=preload("res://continent.gd").new()
	g.world.add_child(terrain)
	terrain.follow(SITE,true)
	Ground.towns(g)
	var town:Node3D=g.world.get_node("Town5")
	var streams:=town.find_children("StonewakeStream","Node3D",true,false)
	if streams.size()!=11:quit(2);return
	var heroes:=[]
	for i in 8:
		var p:=SITE+Vector3(-3.1+1.95*(i%4),0,35+4*int(i/4))
		heroes.append(g.FactionArt.create(g,p,i%5,["Warrior","Mage","Rogue","Cleric"][i%4],i%2))
	g.cam.current=true
	for view in [["approach",Vector3(-2,2.6,25),Vector3(-12,2.65,35)],["square",Vector3(5.4,3.2,28),Vector3(-1.8,1.95,37)],["above",Vector3(-24,18,9),Vector3(0,1,38)],["far",Vector3(-26,35,-71),Vector3(0,2,36)],["unload",Vector3(0,30,-365),Vector3(0,2,36)],["return",Vector3(-2,2.6,25),Vector3(-12,2.65,35)]]:
		g.cam.position=SITE+view[1]
		g.cam.look_at(SITE+view[2])
		var samples:=[]
		for tick in 12:
			var begin:=Time.get_ticks_usec()
			for hero in heroes:g.animate_actor(hero,true,false)
			await RenderingServer.frame_post_draw
			if tick>=4:samples.append((Time.get_ticks_usec()-begin)/1000.)
		for s in streams:
			if (s.model==null)!=(view[0]=="unload"):
				push_error("stream transition "+view[0]);quit(2);return
		samples.sort()
		print(view[0]," median ms ",samples[4]," worst ",samples[-1]," draws ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," primitives ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
		if root.get_texture().get_image().save_png(dest+"/"+view[0]+".png")!=OK:quit(2);return
	g.queue_free()
	await process_frame
	await process_frame
	quit(0)
