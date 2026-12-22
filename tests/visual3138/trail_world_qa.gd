extends SceneTree
const L=preload("res://wilderness_landmarks.gd")
const W=preload("res://trail_waymarks.gd")
const Ground=preload("res://reach_art.gd")
const Sim=preload("res://trial_sim.gd")
const Enemy=preload("res://enemy_art.gd")
const Combat=preload("res://enemy_combat.gd")
const Release=preload("res://release_info.gd")
var passed:=0
var failed:=0
var g:Node
func _initialize():run.call_deferred()
func verify(ok:bool,label:String):
	if ok:passed+=1
	else:
		failed+=1
		push_error(label)
func run():
	var dest:=OS.get_environment("XDG_DATA_HOME")
	if not "--isolated-local-qa" in OS.get_cmdline_user_args() or not dest.contains("roster-play-"):quit(3);return
	verify(Release.BUILD==3138,"Stale client")
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.clear_world()
	g.overlay.hide()
	g.state.region=5
	g.atmosphere(5)
	var sim:=Sim.new()
	sim.realm=true
	sim.phase="outpost"
	var sites:=L.art(g,Ground.height_at)
	var signs:Array[Node3D]=[]
	if DisplayServer.get_name()=="headless":signs=W.art(g,Ground.height_at)
	else:
		Ground.create(g)
		for child in g.world.get_children():
			if child.has_meta("waymark"):signs.append(child)
	verify(sites.size()==3 and signs.size()==15,"All junctions have signs")
	var approaches:=[[Vector3(-15,0,14),Vector3(106,0,-112)],[Vector3(64,0,9)],[Vector3(-21,0,33),Vector3(168,0,72)]]
	var arrows:=0
	for i in sites.size():
		var stream:Node3D=sites[i].get_node("TrailStream")
		var c:Vector3=L.POINTS[i]
		stream.stream_at(c)
		verify(is_instance_valid(stream.model),"R2 landmark "+str(i))
		for j in 6:
			var post:Node3D=stream.model.find_child("Post"+str(j),true,false)
			var pos:Vector3=post.global_position
			var v:Vector2=L.posts(i)[j]
			var u:=Vector3(v.x,0,v.y)
			var p:=c+u
			verify(Vector2(p.x-pos.x,p.z-pos.z).length()<.012,"Post alignment "+str([i,j]))
			verify(pos.y<=Ground.height_at(p)+.005 and pos.y>Ground.height_at(p)-1.7,"Post height "+str([i,j,pos.y,Ground.height_at(p)]))
			var d:=u.normalized()
			verify(not sim.combat_line_clear(p-d*3.,p+d*3.),"Solid sight "+str([i,j]))
			for radius in [.28,.55,.85]:
				verify(sim.walk(p-d*3.,d*6.,radius).is_equal_approx(p-d*3.),"Sweep "+str([i,j,radius]))
				verify(sim.walk(p,d*2.3,radius).is_equal_approx(p+d*2.3),"Escape "+str([i,j,radius]))
				verify(not L.clear_segment(p+d*.4,p+d*.1,radius),"Deeper into pier")
		for axis:Vector3 in approaches[i]:
			var start:=c+axis.normalized()*14.
			for radius in [.28,.55,.85]:
				verify(L.clear_segment(start,c,radius) and sim.walk(start,c-start,radius).is_equal_approx(c),"Trail to supply "+str([i,start,radius]))
			verify(sim.combat_line_clear(start,c),"Sight along trail")
		for k in 48:
			var at:=c+Vector3.RIGHT.rotated(Vector3.UP,k*TAU/48.)*2.96
			verify(L.nearby(at,L.REACH)==i and L.clear_segment(at,c,.85),"Reachable supply")
		stream.stream_at(c+Vector3.RIGHT*600.)
		verify(not is_instance_valid(stream.model),"Landmark release")
	for sign:Node3D in signs:
		var i:int=sign.get_meta("waymark")
		var data:Array=W.SIGNS[i]
		var stream:Node3D=sign.get_node("TrailStream")
		stream.stream_at(sign.position)
		verify(is_instance_valid(stream.model) and stream.blades.size() in [2,3],"Waymark "+str(i))
		verify(sign.get_node("Directions").text==W.lines(data),"Displayed routes")
		for k in data[1].size():
			var blade:Node3D=stream.model.find_child("Blade"+str(k),true,false)
			var dir:=W.to_world(W.direction(data[0],data[1][k][0]))
			verify(blade.global_basis.x.normalized().dot(dir)>.9999,"Wrong heading "+str([i,k]))
			arrows+=1
		stream.stream_at(sign.position+Vector3(230,0,0))
		verify(not is_instance_valid(stream.model),"Sign release")
		stream.stream_at(sign.position)
		verify(is_instance_valid(stream.model),"Sign return")
	print("Build ",Release.BUILD," 18 piers, ",signs.size()," forks, ",arrows," arrows. RESULT ",passed,"/",passed+failed)
	if DisplayServer.get_name()!="headless":
		g.cam.current=true
		var terrain:Node=g.world.get_node("Continent")
		var junc:=0
		for sign in signs:
			if W.SIGNS[sign.get_meta("waymark")][1].size()==3:junc=sign.get_meta("waymark");break
		var places:=[sites[0],sites[1],sites[2],signs[junc],sites[2]]
		for i in places.size():
			var at:Vector3=places[i].global_position
			terrain.follow(at,true)
			var eye:Vector3=[Vector3(-12,7,17),Vector3(11,6,17),Vector3(-7,6,20),Vector3(1,2.4,6),Vector3(-1.7,2.0,-4.1)][i]
			var target:Vector3=[Vector3.UP*4.2,Vector3.UP*3.,Vector3.UP*3.7,Vector3.UP*2.1,Vector3.UP*1.55][i]
			if i==4:
				var npc:=Enemy.create(g,at,Combat.profile(4,1))
				Enemy.animate(npc,1.,"wind",.82,false,"lance")
			g.cam.position=at+eye
			g.cam.position.y=maxf(g.cam.position.y,Ground.height_at(g.cam.position)+2.2)
			g.cam.look_at(at+target)
			for k in 8:await RenderingServer.frame_post_draw
			verify(root.get_texture().get_image().save_png(dest+"/"+["skybreak","windharp","pilgrims","waymark","astral"][i]+".png")==OK,"Capture")
	g.queue_free()
	await process_frame
	await process_frame
	quit(0 if failed==0 else 2)
