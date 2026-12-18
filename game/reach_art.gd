extends RefCounted
## Windreach. The walkable mesh and actor offsets sample the same hills.
## Keep the town, crossings and combat telegraphs on level ground.
const Sim=preload("res://trial_sim.gd")
const Vista=preload("res://realm_vista.gd")
const BRASS=Color("#bb8645")
const STONE=Color("#354758")
const LIGHTS=[Color.WHITE,Color("#ffa265"),Color("#dbafff"),Color("#a7ff88"),Color("#73ecff")]

static func height_at(p:Vector3)->float:
	var weight:=smoothstep(27,47,p.length())
	for h in Sim.HUNTS: weight*=smoothstep(16,30,p.distance_to(h))
	for h in Sim.PASSES: weight*=smoothstep(7,20,p.distance_to(h))
	return weight*(2.4+1.6*sin(p.x*.12+p.z*.057)+1.4*cos(p.z*.15))

static func biome(p:Vector3)->int:
	if p.z>34+sin(p.x*.14)*6: return 2
	if p.x>22 and p.z<5+sin(p.x*.16)*8: return 1
	if p.x< -25: return 0
	return 3

static func ground(g:Node):
	var plane:=PlaneMesh.new()
	plane.size=Sim.REACH*2
	plane.subdivide_width=191
	plane.subdivide_depth=175
	var arrays:=plane.get_mesh_arrays()
	var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var normals:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
	var colors:=PackedColorArray()
	var noise:=FastNoiseLite.new()
	noise.seed=771
	noise.frequency=.085
	for i in range(vertices.size()):
		var p:=vertices[i]
		var y:=height_at(p)
		var c:Color=[Color("#ae9f49"),Color("#8ac1ca"),Color("#a96551"),Color("#7fa66a")][biome(p)]
		var fleck:=noise.get_noise_2d(p.x,p.z)
		c=c.lightened(maxf(0,fleck*.46)).darkened(maxf(0,-fleck*.44))
		var path:=minf(absf(p.x-4*sin(p.z*.12)),absf(p.z-4-4*cos(p.x*.11)))
		c=c.lerp(Color("#d0b68b"),.67*(1-smoothstep(.65,2.8,path)))
		colors.append(c)
		vertices[i].y=y-.045
		normals[i]=Vector3(y-height_at(p+Vector3.RIGHT),1,y-height_at(p+Vector3.BACK)).normalized()
	arrays[Mesh.ARRAY_VERTEX]=vertices
	arrays[Mesh.ARRAY_COLOR]=colors
	arrays[Mesh.ARRAY_NORMAL]=normals
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var land:=MeshInstance3D.new()
	land.mesh=mesh
	var mat:=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	land.material_override=mat
	g.world.add_child(land)

static func scatter(g:Node):
	var rng:=RandomNumberGenerator.new()
	rng.seed=3187
	var batch:=[[],[],[],[]]
	for i in range(4100):
		var p:=Vector3(rng.randf_range(-95,95),0,rng.randf_range(-87,87))
		if p.length()<27 or absf(p.x)<6 or absf(p.z-4)<6: continue
		var kind:=biome(p)
		var c:Color=[Color("#f4aa32"),Color("#87dfed"),Color("#ed6047"),Color("#5d975a")][kind]
		var size:=rng.randf_range(.65,1.36)
		p.y=height_at(p)
		if i<240 and Sim.HUNTS.all(func(h):return p.distance_to(h)>15):
			if kind==1:
				batch[2].append([p+Vector3.UP*2*size,Vector3(1,5,1)*size,c])
			else:
				batch[0].append([p+Vector3.UP*2*size,Vector3(.28,4.6,.28)*size,Color("#6c5045")])
				for j in range(3):
					var off:=Vector3(cos(j*2.),4.4+j*.72,sin(j*2.))*size
					batch[1].append([p+off,Vector3(2.52-j*.36,1.7,2.52-j*.36)*size,c.darkened(.30-j*.14)])
		else:
			var tint:=c.lightened(.37) if i%5==0 else c.darkened(.27)
			batch[3].append([p,Vector3(.13,.53,.14)*size,tint])
	for k in range(4):
		var shape:=CylinderMesh.new()
		shape.height=1
		shape.top_radius=[.68,.66,.025,.02][k]
		shape.bottom_radius=1
		shape.radial_segments=6
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.use_colors=true
		mm.mesh=shape
		mm.instance_count=batch[k].size()
		for j in range(mm.instance_count):
			var entry:Array=batch[k][j]
			var b:=Basis(Vector3.FORWARD,rng.randf_range(-.23,.23) if k!=0 else 0).scaled_local(entry[1])
			mm.set_instance_transform(j,Transform3D(b,entry[0]))
			mm.set_instance_color(j,entry[2])
		var n:=MultiMeshInstance3D.new()
		n.multimesh=mm
		var mat:=StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo=true
		n.material_override=mat
		if k==3: n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.world.add_child(n)

static func create(g:Node):
	ground(g)
	scatter(g)
	Vista.water(g,Vector3(0,-1.3,0),Vector3(400,.5,400))
	for z in range(1,5):
		var n:Node3D=g.node(g.world,Sim.PASSES[z])
		n.rotation.y=atan2(-n.position.x,-n.position.z)
		for side in [-1,1]:
			var tower:Node3D=g.node(n,Vector3(side*4,0,0))
			g.cylinder(tower,Vector3.UP*5,1,1.75,10,STONE)
			for y in [1,8,10]: g.cylinder(tower,Vector3.UP*y,1.65,1.8,.55,BRASS)
			g.RegionArt.gem(g,tower,Vector3.UP*12,.94,3.6,LIGHTS[z])
			Vista.pennant(g,tower,Vector3(0,7,1.5),LIGHTS[z])
		g.box(n,Vector3.UP*9,Vector3(8,1,1.5),STONE)
		g.ring(n,Vector3.UP*.1,4.5,LIGHTS[z])
		var label:Label3D=g.floating(n,Vector3.UP*7.8,Sim.PASS_NAMES[z],LIGHTS[z])
		Vista.readable_label(label)
		label.visibility_range_end=38
	for i in range(3):
		var site:Vector3=Sim.HUNTS[i]
		var n:Node3D=g.node(g.world,site)
		n.rotation.y=atan2(-site.x,-site.z)
		var tint:Color=Sim.HUNT_COLORS[i]
		g.ring(n,Vector3.UP*.04,11.9,tint)
		for j in range(7):
			var base:=Vector3(sin((j-3)*.39),0,-cos((j-3)*.39))*14
			var h:=8.+(3-absf(j-3))*3
			if i==1:
				g.RegionArt.gem(g,n,base+Vector3.UP*(h*.36),2.3,h*1.5,tint).rotation.z=(3-j)*.16
			else:
				g.cylinder(n,base+Vector3.UP*h*.5,1.0,1.6,h,STONE if i==2 else Color("#996447"))
				g.cylinder(n,base+Vector3.UP*h,1.7,1.3,1.,BRASS)
				if i==0:
					g.cylinder(n,base+Vector3.UP*(h+1),2.4,4.7,3.2,tint)
					g.cylinder(n,base+Vector3.UP*(h+3),.8,3.5,2.4,Color("#ffda64"))
				else: g.RegionArt.gem(g,n,base+Vector3.UP*(h+1.8),.95,3.8,tint)
		var halo:Node3D=g.ring(n,Vector3(0,10,-9),3.5,tint)
		halo.rotation.x=PI/2
		g.RegionArt.gem(g,n,Vector3(0,10,-9),1.1,4.4,tint)
