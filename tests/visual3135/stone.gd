extends SceneTree
## Run after stonewake_handoff.mjs. QA-only, never load review assets on the realm.
const Sites=preload("res://settlement_sites.gd")
const Sweep=preload("res://tidewatch_sites.gd")
const Ground=preload("res://reach_art.gd")
const Sim=preload("res://trial_sim.gd")
const SITE=Sites.POINTS[5]
var boxes:Array=[]
var circles:=Sites.original_town_obstacles()
var tri:=0
var surfaces:=0
var errors:=0
var models:Dictionary={}
func _initialize():run.call_deferred()
func check(ok:bool,what:String):
	if not ok:
		errors+=1
		push_error(what)
func v(p:Vector2)->Vector3:return Vector3(p.x,0,p.y)
func segment(a:Vector2,b:Vector2,r:float)->bool:
	return Sweep.local_segment(a,b,r,circles,true,boxes)
func bounds(n:Node3D)->Rect2:
	var low:=Vector2.INF
	var high:=-Vector2.INF
	var bottom:=INF
	for mesh:MeshInstance3D in n.find_children("*","MeshInstance3D",true,false):
		var tr:=mesh.global_transform
		tr.origin-=SITE
		for s in mesh.mesh.get_surface_count():
			var arrays:=mesh.mesh.surface_get_arrays(s)
			var verts:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
			tri+=int((verts.size() if arrays[Mesh.ARRAY_INDEX]==null else arrays[Mesh.ARRAY_INDEX].size())/3)
			surfaces+=1
			for vert in verts:
				var p:Vector3=tr*vert
				bottom=minf(bottom,p.y)
				if p.y<-.25 or p.y>2.1:continue
				low=low.min(Vector2(p.x,p.z))
				high=high.max(Vector2(p.x,p.z))
	check(low.is_finite() and high.is_finite(),"no walk-height samples")
	var rect:=Rect2(low,high-low)
	for corner:Vector2 in [low,high,Vector2(low.x,high.y),Vector2(high.x,low.y),rect.get_center()]:
		check(absf(Ground.height_at(SITE+v(corner)))<.01,"terrain "+str(corner))
	print("FOOTPRINT ",rect," floor ",bottom)
	return rect
func route(sim:RefCounted,a:Vector2,b:Vector2,r:float):
	var steps:=ceili(a.distance_to(b)/.15)
	for i in steps:
		var from:=a.lerp(b,float(i)/steps)
		var to:=a.lerp(b,float(i+1)/steps)
		if not segment(from,to,r) or sim.walk(SITE+v(from),v(to-from),r).distance_to(SITE+v(to))>.003:
			check(false,"failed route "+str(from)+" to "+str(b));return
func run():
	var args:=OS.get_cmdline_user_args()
	if args.size()!=2 or args[0]!="--isolated-local-qa" or not OS.get_environment("XDG_DATA_HOME").contains("stonewake-fit-"):quit(3);return
	var home:String=args[1]
	var manifest:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(home+"/public/previews/stonewake-r2/verification-manifest.json"))
	if manifest.review_key!="architecture-stonewake:in-game:2":quit(3);return
	var g:Node=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.clear_world()
	g.overlay.hide()
	g.atmosphere(5)
	var base:Node3D=g.world
	var terrain:=preload("res://continent.gd").new()
	base.add_child(terrain)
	terrain.follow(SITE,true)
	Ground.towns(g)
	g.world=base.get_node("Town5")
	var removed:=0
	for child in g.world.get_children():
		if child.has_meta("art_kit") or child.has_meta("community_landmark"):
			child.free()
			removed+=1
	check(removed==11,"legacy town replacement")
	for side in [-1,1]:circles.append(Vector3(3.*side,.44,43.))
	var hubs:=[]
	for item in manifest.placements:
		var path:String=home+"/model-sources/stonewake-r2/project/assets/"+item.asset
		if FileAccess.get_sha256(path)!=manifest.approved_models_unchanged[item.asset].sha256:quit(3);return
		if not models.has(path):
			var doc:=GLTFDocument.new()
			var state:=GLTFState.new()
			if doc.append_from_file(path,state)!=OK:quit(3);return
			models[path]=doc.generate_scene(state)
		var n:Node3D=models[path].duplicate()
		g.world.add_child(n)
		# RegionArt's town uses positive local Z for review depth.
		n.position=Vector3(item.x,.05,item.depth)
		n.rotation.y=item.yaw_radians
		n.scale=Vector3.ONE*item.scale
		hubs.append(n)
		var rect:=bounds(n)
		for prev in boxes:check(not rect.intersects(prev),"overlapping walk envelopes")
		boxes.append(rect)
	check(hubs.size()==11 and models.size()==4,"incomplete R2 placements")
	var sim:=Sim.new();sim.phase="outpost"
	var missed:=0
	for rect:Rect2 in boxes:
		var c:=rect.get_center()
		var a:=Vector2(rect.position.x-1,c.y)
		var b:=Vector2(rect.end.x+1,c.y)
		check(not segment(a,b,.55) and not segment(b,a,.55),"through-building sweep")
		if sim.walk(SITE+v(a),v(b-a)).distance_to(SITE+v(b))<.01:missed+=1
	for r in [.55,.85]:
		route(sim,Vector2(0,16),Vector2(0,58),r)
		# Avoid the two lanterns and the outer posts on the hearth approach.
		for side in [-1,1]:
			var end:=Vector2(9*side,43)
			check(not segment(Vector2(0,43),end,r),"hearth lantern clearance")
			route(sim,Vector2(0,43),Vector2(0,41),r)
			route(sim,Vector2(0,41),Vector2(end.x,41),r)
			route(sim,Vector2(end.x,41),end,r)
		route(sim,Vector2(0,31),Vector2(-7,31),r)
		route(sim,Vector2(0,39),Vector2(12,39),r)
	check(Sites.hearth(SITE+Sites.REST),"wrong hearth")
	print("Near ",tri," triangles ",surfaces," surfaces. Current realm through-sweeps ",missed,"/11. Candidate blocks 22 directions, errors ",errors)
	var heroes:=[]
	for i in 8:
		var p:=Vector3(-2.4+1.6*(i%4),0,36+4*int(i/4))
		heroes.append(g.FactionArt.create(g,p,i%5,["Warrior","Mage","Rogue","Cleric"][i%4],i%2))
	var timings:Array[int]=[]
	for tick in 240:
		var begin:=Time.get_ticks_usec()
		for hero:Node3D in heroes:
			g.animate_actor(hero,true,false)
			var a:=Vector2(hero.position.x,hero.position.z)
			var b:=a+Vector2(0,.035 if tick%120<60 else -.035)
			if segment(a,b,.55):hero.position=sim.walk(SITE+v(a),v(b-a))-SITE
		timings.append(Time.get_ticks_usec()-begin)
	timings.sort()
	print("Eight live-style avatars 240 CPU steps p50/p95 us ",timings[120],"/",timings[228])
	# Measure index reduction only. Inspect materials and silhouettes before release.
	var with_lod:=0
	var far:=0
	var cache:={}
	var pairs:=[]
	var reduced:={}
	for n:Node3D in hubs:
		for m:MeshInstance3D in n.find_children("*","MeshInstance3D",true,false):
			if not cache.has(m.mesh):
				var probe:=ImporterMesh.new()
				for s in m.mesh.get_surface_count():
					probe.add_surface(Mesh.PRIMITIVE_TRIANGLES,m.mesh.surface_get_arrays(s))
				probe.generate_lods(60,25,[])
				cache[m.mesh]=probe
			var probe:ImporterMesh=cache[m.mesh]
			var near_mesh:Mesh=m.mesh
			if not reduced.has(near_mesh):
				var lod:=ArrayMesh.new()
				for s in probe.get_surface_count():
					var data:=probe.get_surface_arrays(s)
					for k in probe.get_surface_lod_count(s):
						var candidate:=probe.get_surface_lod_indices(s,k)
						if candidate.size()>0 and candidate.size()<data[Mesh.ARRAY_INDEX].size():
							data[Mesh.ARRAY_INDEX]=candidate
					lod.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
					lod.surface_set_material(s,near_mesh.surface_get_material(s))
				reduced[near_mesh]=lod
			pairs.append([m,near_mesh,reduced[near_mesh]])
			for s in probe.get_surface_count():
				var count:int=probe.get_surface_lod_count(s)
				var indices:int=probe.get_surface_arrays(s)[Mesh.ARRAY_INDEX].size()
				if count>0:with_lod+=1
				for i in count:indices=mini(indices,probe.get_surface_lod_indices(s,i).size())
				far+=int(indices/3)
	check(far>0 and far<tri,"no LOD reduction")
	print("Generated LOD surfaces ",with_lod,"/",surfaces," coarsest triangles ",far," errors ",errors)
	g.world=base
	g.cam.current=true
	if DisplayServer.get_name()!="headless":
		var step:=0
		for vantage in [Vector3(-2,3,24),Vector3(1,5,45),Vector3(-26,35,-48),Vector3(-26,35,-48),Vector3(-2,3,24)]:
			step+=1
			for pair in pairs:
				var m:MeshInstance3D=pair[0]
				var selected:Mesh=pair[2] if step==4 else pair[1]
				m.mesh=selected
				for s in selected.get_surface_count():
					check(m.mesh.surface_get_material(s)==pair[1].surface_get_material(s),"material after LOD swap")
			g.cam.position=SITE+vantage
			g.cam.look_at(SITE+(Vector3(-9,2,34) if vantage.z==24 else Vector3(0,2,36)))
			var samples:=[]
			for tick in 15:
				var begin:=Time.get_ticks_usec()
				for hero in heroes:g.animate_actor(hero,true,false)
				await RenderingServer.frame_post_draw
				if tick>=5:samples.append((Time.get_ticks_usec()-begin)/1000.)
			samples.sort()
			var tag:="Stonewake"+str(int(vantage.z))
			if step==4:tag+="LOD"
			if step==5:tag+="Return"
			print(tag," median ms ",samples[5]," worst ",samples[-1]," draws ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
			check(root.get_texture().get_image().save_png(OS.get_environment("XDG_DATA_HOME")+"/"+tag+".png")==OK,"capture")
	for n in models.values():n.free()
	g.queue_free();await process_frame
	quit(2 if errors else 0)
