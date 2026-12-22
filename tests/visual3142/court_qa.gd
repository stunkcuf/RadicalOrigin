extends SceneTree
const ASHEN=[
	["ashen_residence_a_compact","ashen_residence_a_compact-far",Vector3(-17,0,27),Basis(Vector3(0,0,-1.14),Vector3(0,1.14,0),Vector3(1.14,0,0)),32502,18806],
	["ashen_hearth_house","ashen_hearth_house-far",Vector3(-19,0,39),Basis(Vector3(0,0,-1),Vector3(0,1,0),Vector3(1,0,0)),34210,19668],
	["ashen_residence_b","ashen_residence_b-far",Vector3(-17,0,51),Basis(Vector3(0,0,-1),Vector3(0,1,0),Vector3(1,0,0)),33756,19336],
	["ashen_hearth_house","ashen_hearth_house-far",Vector3(-30,0,33),Basis(Vector3(0,0,-1.18),Vector3(0,1.18,0),Vector3(1.18,0,0)),34210,19668],
	["ashen_residence_b","ashen_residence_b-far",Vector3(-30,0,47),Basis(Vector3(0,0,-1.18),Vector3(0,1.18,0),Vector3(1.18,0,0)),33756,19336],
	["ashen_residence_a","ashen_residence_a-far",Vector3(17,0,27),Basis(Vector3(0,0,1.14),Vector3(0,1.14,0),Vector3(-1.14,0,0)),32502,18806],
	["ashen_hearth_house","ashen_hearth_house-far",Vector3(19,0,39),Basis(Vector3(0,0,1),Vector3(0,1,0),Vector3(-1,0,0)),34210,19668],
	["ashen_residence_b","ashen_residence_b-far",Vector3(17,0,51),Basis(Vector3(0,0,1),Vector3(0,1,0),Vector3(-1,0,0)),33756,19336],
	["ashen_hearth_house","ashen_hearth_house-far",Vector3(30,0,33),Basis(Vector3(0,0,1.18),Vector3(0,1.18,0),Vector3(-1.18,0,0)),34210,19668],
	["ashen_residence_b","ashen_residence_b-far",Vector3(30,0,47),Basis(Vector3(0,0,1.18),Vector3(0,1.18,0),Vector3(-1.18,0,0)),33756,19336],
	["ashen_remembrance_monument","ashen_remembrance_monument-far",Vector3(-11.5,0,31),Basis(Vector3(1,0,0),Vector3(0,1,0),Vector3(0,0,1)),3600,2130]
]
const THRESHOLD=[
	["threshold_guardhouse_a","threshold_guardhouse_a-far",Vector3(-17,0,27),Basis(Vector3(0,0,-1.14),Vector3(0,1.14,0),Vector3(1.14,0,0)),14610,9223],
	["threshold_settlement_house","threshold_settlement_house-far",Vector3(-19,0,39),Basis(Vector3(0,0,-1),Vector3(0,1,0),Vector3(1,0,0)),11946,7897],
	["threshold_guardhouse_b","threshold_guardhouse_b-far",Vector3(-17,0,51),Basis(Vector3(0,0,-1),Vector3(0,1,0),Vector3(1,0,0)),14550,9198],
	["threshold_settlement_house","threshold_settlement_house-far",Vector3(-30,0,33),Basis(Vector3(0,0,-1.18),Vector3(0,1.18,0),Vector3(1.18,0,0)),11946,7897],
	["threshold_guardhouse_b","threshold_guardhouse_b-far",Vector3(-30,0,47),Basis(Vector3(0,0,-1.18),Vector3(0,1.18,0),Vector3(1.18,0,0)),14550,9198],
	["threshold_guardhouse_a","threshold_guardhouse_a-far",Vector3(17,0,27),Basis(Vector3(0,0,1.14),Vector3(0,1.14,0),Vector3(-1.14,0,0)),14610,9223],
	["threshold_settlement_house","threshold_settlement_house-far",Vector3(19,0,39),Basis(Vector3(0,0,1),Vector3(0,1,0),Vector3(-1,0,0)),11946,7897],
	["threshold_guardhouse_b","threshold_guardhouse_b-far",Vector3(17,0,51),Basis(Vector3(0,0,1),Vector3(0,1,0),Vector3(-1,0,0)),14550,9198],
	["threshold_settlement_house","threshold_settlement_house-far",Vector3(30,0,33),Basis(Vector3(0,0,1.18),Vector3(0,1.18,0),Vector3(-1.18,0,0)),11946,7897],
	["threshold_guardhouse_b","threshold_guardhouse_b-far",Vector3(30,0,47),Basis(Vector3(0,0,1.18),Vector3(0,1.18,0),Vector3(-1.18,0,0)),14550,9198],
	["threshold_ring_spire","threshold_ring_spire-far",Vector3(-11.5,0,31),Basis(Vector3(1,0,0),Vector3(0,1,0),Vector3(0,0,1)),9288,4962],
	["threshold_wall_panel","threshold_wall_panel",Vector3(-4.9,0,22),Basis(Vector3(1,0,0),Vector3(0,1,0),Vector3(0,0,1)),700,700],
	["threshold_wall_panel","threshold_wall_panel",Vector3(-7.3,0,22),Basis(Vector3(1,0,0),Vector3(0,1,0),Vector3(0,0,1)),700,700],
	["threshold_gate_pier","threshold_gate_pier",Vector3(-3.65,0,22),Basis(Vector3(-1,0,0),Vector3(0,1,0),Vector3(0,0,-1)),1808,1808],
	["threshold_wall_panel","threshold_wall_panel",Vector3(4.9,0,22),Basis(Vector3(1,0,0),Vector3(0,1,0),Vector3(0,0,1)),700,700],
	["threshold_wall_panel","threshold_wall_panel",Vector3(7.3,0,22),Basis(Vector3(1,0,0),Vector3(0,1,0),Vector3(0,0,1)),700,700],
	["threshold_gate_pier","threshold_gate_pier",Vector3(3.65,0,22),Basis(Vector3(-1,0,0),Vector3(0,1,0),Vector3(0,0,-1)),1808,1808]
]
const Avatar=preload("res://realm_avatar.gd")
const Sites=preload("res://settlement_sites.gd")
const Ground=preload("res://reach_art.gd")
const Sim=preload("res://trial_sim.gd")
const Continent=preload("res://continent.gd")
var sim:=Sim.new()
var correct:=0
var failures:=0
const TOUR=[Vector3(0,0,13),Vector3(0,0,26),Vector3(-5,0,26),Vector3(0,0,26),Vector3(0,0,30),Vector3(8,0,30),Vector3(0,0,30),Vector3(0,0,33.8),Vector3(-8,0,33.8),Vector3(0,0,33.8),Vector3(0,0,43),Vector3(-8,0,39),Vector3(0,0,43),Vector3(8,0,40),Vector3(0,0,43),Vector3(0,0,42.5),Vector3(8,0,42.5),Vector3(8,0,44),Vector3(8,0,42.5),Vector3(0,0,42.5),Vector3(0,0,57)]
func _initialize():run.call_deferred()

func check(ok:bool,label:String):
	if ok:correct+=1
	else:
		failures+=1
		if failures<16:push_error(label)

func step(g,site:Vector3,a:Vector3,b:Vector3):
	var n:=ceili(a.distance_to(b)/.125)
	for i in n:
		var p:=a.lerp(b,float(i)/n)
		var q:=a.lerp(b,float(i+1)/n)
		check(g.safe_position(q,p).distance_to(q)<.002,"Campaign street "+str(q))
		check(sim.walk(site+p,q-p,.28).distance_to(site+q)<.003,"Authority street "+str(q))

func test_geometry(slot:Node3D,record:Array,far:bool,site:Vector3):
	var model:Node3D=slot.model
	check(model!=null,"Loaded")
	if model==null:return
	var key:String=record[1 if far else 0]
	check(model.get_meta("review_asset")==key,"Asset "+key)
	var triangle_count:=0
	var foot:=INF
	for m:MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		var xf:=m.global_transform
		xf.origin-=site
		var mesh:=m.mesh
		for k in mesh.get_surface_count():
			var ar:=mesh.surface_get_arrays(k)
			var verts:PackedVector3Array=ar[Mesh.ARRAY_VERTEX]
			triangle_count+=int((verts.size() if ar[Mesh.ARRAY_INDEX]==null else ar[Mesh.ARRAY_INDEX].size())/3)
			check(mesh.surface_get_material(k)!=null and ar[Mesh.ARRAY_NORMAL]!=null,"Surface "+key)
			for pt in verts:foot=minf(foot,(xf*pt).y)
	check(triangle_count==int(record[5 if far else 4]),"Triangle count "+key+" "+str(triangle_count))
	check(absf(foot-Ground.height_at(site+record[2]))<.02,"Base "+key+" "+str(foot))

func can_exit(start:Vector3)->bool:
	var p:=start
	for i in 110:
		if Sites.courts_clear(p,p,.28,false):return true
		var next:=p
		for j in 16:
			var off:=Vector3(cos(j*PI/8.),0,sin(j*PI/8.))*.16
			var q:=sim.walk(p,off,.28)
			if q!=p:
				next=q
				break
		if next==p:return false
		p=next
	return false

func run():
	var dest:=OS.get_environment("XDG_DATA_HOME")
	if not dest.contains("roster-play-") or not "--isolated-local-qa" in OS.get_cmdline_user_args():quit(3);return
	var render:=DisplayServer.get_name()!="headless"
	sim.phase="outpost"
	var g:Node=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.clear_world()
	g.overlay.hide()
	g.cam.current=true
	var terrain=Continent.new() if render else null
	if render:g.world.add_child(terrain)
	Ground.towns(g)
	check(g.world.find_children("CourtStream","Node3D",true,false).size()==28,"No stray replacements")
	check(g.world.get_node("Town5").find_children("StonewakeStream","Node3D",true,false).size()==11,"Stonewake preserved")
	for index in [3,6]:
		var site:Vector3=Sites.POINTS[index]
		var tag:="ashen" if index==3 else "threshold"
		var records:Array=ASHEN if index==3 else THRESHOLD
		var town:Node3D=g.world.get_node("Town"+str(index))
		var slots:=town.find_children("CourtStream","Node3D",true,false)
		g.state.region=index
		g.obstacles=town.get_meta("colliders")
		check(g.obstacles.size()==29,"Town obstacles "+tag)
		check(site==town.global_position,"Location "+tag)
		check(slots.size()==records.size(),"Placement count "+tag)
		if slots.size()!=records.size():quit(2);return
		for j in records.size():
			var slot:Node3D=slots[j]
			var rec:Array=records[j]
			var anchor:=slot.get_parent()
			check(anchor.position.distance_to(rec[2])<.0001 and anchor.basis.is_equal_approx(rec[3]),"Reviewed transform "+str(j))
			check(slot.get_meta("review_key")=="architecture-"+tag+":in-game:1","Review")
			var offset:=slot.global_position
			slot.stream_at(Vector3.ZERO)
			check(slot.model==null,"Stream out")
			slot.stream_at(offset+Vector3(67,0,0))
			test_geometry(slot,rec,false,site)
			slot.stream_at(offset+Vector3(72,0,0))
			test_geometry(slot,rec,true,site)
			slot.stream_at(offset+Vector3(67,0,0))
			check(slot.model.get_meta("review_asset")==rec[1],"No LOD oscillation")
			slot.stream_at(offset+Vector3(62,0,0))
			check(slot.model.get_meta("review_asset")==rec[0],"Near model restored")
			slot.stream_at(Vector3.ZERO)
			check(slot.model==null,"Leave settlement")
		var boxes:Array=Sites.ASHEN_BOXES if index==3 else Sites.THRESHOLD_BOXES
		for box:Rect2 in boxes:
			var c:=box.get_center()
			var u:=Vector3(c.x,0,c.y)
			for delta in [Vector3.RIGHT*(box.size.x*.5+1.25),Vector3.BACK*(box.size.y*.5+1.25)]:
				var a:Vector3=u-delta
				var b:Vector3=u+delta
				check(not sim.combat_line_clear(site+a,site+b),"Sight through wall "+str(c))
				if Sites.courts_clear(site+a,site+a,.28,false):
					check(sim.walk(site+a,b-a,.28)==site+a,"Swept crossing "+str(c))
					check(g.safe_position(b,a)==a,"Local crossing "+str(c))
		for j in 10:check(can_exit(site+records[j][2]),"Legacy exit "+str(records[j][2]))
		check(sim.combat_line_clear(site+TOUR[0],site+TOUR[-1]),"Open center")
		check(Sites.hearth(site+Sites.REST),"Rest")
		for i in range(1,TOUR.size()):
			step(g,site,TOUR[i-1],TOUR[i])
			step(g,site,TOUR[i],TOUR[i-1])
		print(tag," placements ",slots.size()," cumulative checks ",correct," errors ",failures)
		if render:
			g.atmosphere(index)
			terrain.follow(site,true)
			var views:=[["gate",Vector3(1,3.6,12),Vector3(-2,2.42,30)],["street",Vector3(-2.2,2.95,24.3),Vector3(-13.6,3.1,34.2)],["square",Vector3(3.4,3.7,35),Vector3(19,3.2,40)],["overlook",Vector3(-19,24,5.2),Vector3(0,1.9,39)],["return",Vector3(-2.2,2.95,24.3),Vector3(-13.6,3.1,34.2)]]
			for view in views:
				if view[0]=="return":
					g.cam.position=site+Vector3(0,30,-375)
					for tick in 3:await RenderingServer.frame_post_draw
					for slot in slots:check(slot.model==null,"Visual unload")
				g.cam.position=site+view[1]
				g.cam.look_at(site+view[2])
				for tick in 6:await RenderingServer.frame_post_draw
				for slot in slots:check(slot.model!=null,"Visible town")
				check(root.get_texture().get_image().save_png(dest+"/"+tag+"-"+view[0]+".png")==OK,"Capture")
			var race:=4 if index==3 else 1
			var hero=Avatar.create(g,site+Vector3(-2,0,19),race,2 if race==4 else 1,true)
			check(hero.has_meta("review_key") and hero.get_meta("review_key")==Avatar.REVISION[race],"Bound approved rig")
			hero.rotation.y=PI
			for tick in 36:
				var p:Vector3=hero.position
				var q:=sim.walk(p,Vector3(0,0,.14),.28)
				check(q.z>p.z,"Walk through settlement gate")
				hero.position=q
				g.cam.position=q+Vector3(.58,1.99,-3.26)
				g.cam.look_at(q+Vector3(-.66,1.36,2.6))
				await RenderingServer.frame_post_draw
			check(root.get_texture().get_image().save_png(dest+"/"+tag+"-arrival.png")==OK,"Entry")
			hero.position=site+Vector3(-2.95,0,32.5)
			hero.rotation.y=1.76
			g.cam.position=hero.position+Vector3(3.58,1.92,-1.4)
			g.cam.look_at(hero.position+Vector3(-3.3,1.75,-.4))
			for tick in 10:await RenderingServer.frame_post_draw
			check(root.get_texture().get_image().save_png(dest+"/"+tag+"-player.png")==OK,"Player view")
			hero.free()
	g.queue_free()
	await process_frame
	await process_frame
	print("COURTS ",correct,"/",correct+failures)
	quit(0 if failures==0 else 2)

