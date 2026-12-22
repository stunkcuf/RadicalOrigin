extends SceneTree
const Sites=preload("res://settlement_sites.gd")
const Ground=preload("res://reach_art.gd")
const Sim=preload("res://trial_sim.gd")
const Region=preload("res://region_art.gd")
const Release=preload("res://release_info.gd")
const SITE=Sites.POINTS[5]
var errors:=0
var checks:=0
var sim:=Sim.new()
func _initialize():run.call_deferred()
func check(ok:bool,msg:String):
	checks+=1
	if not ok:
		errors+=1
		if errors<=14:push_error(msg)
func v(p:Vector2)->Vector3:return Vector3(p.x,0,p.y)
func route(a:Vector2,b:Vector2,rad:float):
	var n:=ceili(a.distance_to(b)/.12)
	for i in n:
		var start:=SITE+v(a.lerp(b,float(i)/n))
		var end:=SITE+v(a.lerp(b,float(i+1)/n))
		check(sim.walk(start,end-start,rad).distance_to(end)<.001,"route "+str(start))
func escape(start:Vector3,r:float)->bool:
	var p:=start
	for t in 70:
		if Sites.stonewake_clear(p,p,r,false):return true
		var moved:=false
		for j in 16:
			var off:=Vector3(cos(j*PI/8.),0,sin(j*PI/8.))*.16
			var q:=sim.walk(p,off,r)
			if q!=p:
				p=q
				moved=true
				break
		if not moved:return false
	return false
func run():
	var args:=OS.get_cmdline_user_args()
	if not "--isolated-local-qa" in args or not OS.get_environment("XDG_DATA_HOME").contains("stonewake-fit-"):quit(3);return
	sim.phase="outpost"
	var g:Node=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.state.region=5
	g.world=g.node(g,Vector3.ZERO)
	var globe:Node3D=g.world
	Ground.towns(g)
	var town:Node3D=globe.get_node("Town5")
	check(town.global_position==SITE,"Stonewake anchor")
	g.obstacles=town.get_meta("colliders")
	check(g.obstacles.size()==29 and Sites.stonewake_obstacles().size()==29,"ten halls, well and eighteen props")
	var all_streams:=globe.find_children("StonewakeStream","Node3D",true,false)
	var streams:=town.find_children("StonewakeStream","Node3D",true,false)
	check(all_streams.size()==11 and streams.size()==11,"ten halls and a well only at town 5")
	if streams.size()!=11:quit(2);return
	var mesh_tri:=0
	var surfaces:=0
	var materials:=0
	var seen:={}
	var mats:={}
	var lods:=0
	var miss:=0
	for i in 11:
		var stream:Node3D=streams[i]
		var hub:=stream.get_parent()
		var rect:Rect2=Sites.STONEWAKE_BOXES[i]
		var pivot:Vector3=hub.position
		var file:String=["stonewake_craft_hall_a","stonewake_trade_hall","stonewake_craft_hall_b","stonewake_trade_hall","stonewake_craft_hall_b"][i%5] if i<10 else "stonewake_spirit_well"
		var y_angle:float=(PI*.5 if i<5 else -PI*.5) if i<10 else 0.
		var scale_:float=([1.14,1.,1.,1.18,1.18][i%5] if i<10 else 1.)
		check(absf(hub.rotation.y-y_angle)<.001 and absf(hub.scale.x-scale_)<.001,"approved yaw and scale")
		stream.stream_at(Vector3.ZERO)
		check(stream.model==null,"Waystation does not load Stonewake")
		stream.stream_at(SITE+Sites.REST)
		if stream.model==null:quit(2);return
		check(stream.model.get_meta("review_asset")==file and stream.model.get_meta("review_key")=="architecture-stonewake:in-game:2","approved resource")
		seen[file]=true
		var foot:=INF
		var lo:=Vector2.INF
		var hi:=-Vector2.INF
		for m:MeshInstance3D in stream.model.find_children("*","MeshInstance3D",true,false):
			var xf:=m.global_transform
			xf.origin-=SITE
			var mesh:=m.mesh
			var data:Array=mesh.get("_surfaces")
			for side in mesh.get_surface_count():
				surfaces+=1
				var arr:=mesh.surface_get_arrays(side)
				var verts:PackedVector3Array=arr[Mesh.ARRAY_VERTEX]
				mesh_tri+=int((verts.size() if arr[Mesh.ARRAY_INDEX]==null else arr[Mesh.ARRAY_INDEX].size())/3)
				if data[side].get("lods",[]).size()>0:lods+=1
				var mat:=mesh.surface_get_material(side)
				if mat!=null:
					materials+=1
					mats[mat.resource_name]=true
				check(arr[Mesh.ARRAY_NORMAL]!=null and arr[Mesh.ARRAY_TEX_UV]!=null,"normals and UVs")
				for p in verts:
					var pt:Vector3=xf*p
					foot=minf(foot,pt.y)
					if pt.y>=-.25 and pt.y<2.051:
						lo=lo.min(Vector2(pt.x,pt.z))
						hi=hi.max(Vector2(pt.x,pt.z))
		check(absf(foot)<.012,"grounded "+str(i)+" base "+str(foot))
		check(rect.position.distance_to(lo)<.12 and rect.end.distance_to(hi)<.12,"measured footprint "+str(i)+" "+str(lo)+" "+str(hi))
		for corner in [lo,hi,Vector2(lo.x,hi.y),Vector2(hi.x,lo.y),rect.get_center()]:
			check(absf(Ground.height_at(SITE+v(corner))-foot)<.012,"support "+str(i))
		var c:=rect.get_center()
		for offset:Vector2 in [Vector2(rect.size.x*.5+1.8,0.),Vector2(0.,rect.size.y*.5+1.8)]:
			for sign_ in [-1.,1.]:
				var a:=v(c+offset*sign_)
				var b:=v(c-offset*sign_)
				if sim.walk(SITE+a,b-a)==SITE+a:miss+=1
				check(sim.walk(SITE+a,b-a)==SITE+a,"authority crossing")
				check(g.safe_position(b,a)==a,"local crossing")
				check(not sim.combat_line_clear(SITE+a,SITE+b),"line through building")
		for point in [pivot,v(c),v(rect.position+.1*rect.size),v(rect.position+.9*rect.size)]:
			check(escape(SITE+point,.55),"old position escape "+str(point))
	check(seen.size()==4 and mesh_tri==178456 and surfaces==129 and materials==surfaces,"complete models and material coverage")
	for r in [.28,.55,.85]:
		route(Vector2(0,16),Vector2(0,58),r)
		for side in [-1,1]:
			route(Vector2(0,42),Vector2(side*9,42),r)
			route(Vector2(side*9,42),Vector2(side*9,43),r)
			route(Vector2(side*23.5,23),Vector2(side*23.5,56),r)
		route(Vector2(0,31),Vector2(-7,31),r)
		route(Vector2(0,39),Vector2(12,39),r)
	check(sim.combat_line_clear(SITE+Vector3(0,0,16),SITE+Vector3(0,0,57)),"clear central sight")
	check(Sites.hearth(SITE+Sites.REST),"hearth")
	var heroes:=[]
	for i in 8:
		var p:=SITE+Vector3(-2.4+1.6*(i%4),0,36+4*int(i/4))
		heroes.append(g.FactionArt.create(g,p,i%5,["Warrior","Mage","Rogue","Cleric"][i%4],i%2))
	var timing:Array[int]=[]
	for tick in 240:
		var t:=Time.get_ticks_usec()
		for h:Node3D in heroes:
			g.animate_actor(h,true,false)
			h.position=sim.walk(h.position,Vector3(0,0,.028 if tick%120<60 else -.028))
		timing.append(Time.get_ticks_usec()-t)
	timing.sort()
	print("Build ",Release.BUILD," geometry ",mesh_tri," triangles, surfaces ",surfaces," textured materials ",mats.size()," LOD surfaces ",lods," stopped ",miss,"/44")
	print("Eight actors plus town 240 CPU steps p50/p95 us ",timing[120],"/",timing[228])
	if "--snapshot" in args:
		for hero:Node3D in heroes:
			hero.reparent(town,true)
		var out:=args[args.find("--snapshot")+1]
		var doc:=GLTFDocument.new()
		var state:=GLTFState.new()
		check(doc.append_from_scene(town,state)==OK and doc.write_to_filesystem(state,out)==OK,"town readback")
	for stream in streams:
		stream.stream_at(Vector3.ZERO)
		check(stream.model==null,"stream unload")
	g.queue_free()
	await process_frame
	print("Stonewake ",checks-errors,"/",checks," passed")
	quit(0 if errors==0 else 2)
