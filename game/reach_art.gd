extends RefCounted
## Windreach. The walkable mesh and actor offsets sample the same hills.
## Keep the town, crossings and combat telegraphs on level ground.
const Sim=preload("res://trial_sim.gd")
const Vista=preload("res://realm_vista.gd")
const Coast=preload("res://starfall_coast.gd")
const Waymarks=preload("res://trail_waymarks.gd")
const GroundCover=preload("res://ground_cover.gd")
const CapitalArt=preload("res://capital_beacon_art.gd")
const BRASS=Color("#bb8645")
const STONE=Color("#354758")
const LIGHTS=[Color.WHITE,Color("#ffa265"),Color("#dbafff"),Color("#a7ff88"),Color("#73ecff")]

const Land=Sim.Land
static var cached_ground:ArrayMesh
static var cached_legacy_ground:ArrayMesh
static var cached_scatter:Array[MultiMesh]=[]

static func height_at(p:Vector3,modern:=true)->float:
	p.y=0
	var border:=Land.Wild.edge(p)
	if border>=0: return Land.Wild.surface(p,modern)
	var edge:=Land.apron(p)
	if edge<=0: return interior(p)
	var y:=Land.relief(p,Land.nearest(p))
	# A gently rounded overlook leaves a clear view of Tidewatch and the forest.
	if absf(p.x-Land.START.x)<21 and absf(p.z-Land.START.z)<21:
		y=lerpf(12.,y,smoothstep(9.,20.,p.distance_to(Land.START)))
	if border> -35.: return lerpf(y,3.,smoothstep(-35,0,border))
	return y if edge>=24 else lerpf(interior(p),y,smoothstep(0,24,edge))

static func cover_height(p:Vector3,modern:=true)->float:
	if Land.Wild.edge(p)>=0:return Land.Wild.surface(p,modern)
	var base:=Vector3(floorf(p.x/2.)*2.,0,floorf(p.z/2.)*2.)
	var uv_:=Vector2(p.x-base.x,p.z-base.z)*.5
	var b:=height_at(base+Vector3(2,0,0))
	var c:=height_at(base+Vector3(0,0,2))
	if uv_.x+uv_.y<=1.:return height_at(base)*(1.-uv_.x-uv_.y)+b*uv_.x+c*uv_.y
	return height_at(base+Vector3(2,0,2))*(uv_.x+uv_.y-1.)+b*(1.-uv_.y)+c*(1.-uv_.x)

static func interior(p:Vector3)->float:
	if p.x< -96: return Coast.elevation(p)
	var weight:=smoothstep(27,47,p.length())
	for h in Sim.HUNTS: weight*=smoothstep(16,30,p.distance_to(h))
	for h in Sim.PASSES: weight*=smoothstep(7,20,p.distance_to(h))
	var level:=weight*(2.4+1.6*sin(p.x*.12+p.z*.057)+1.4*cos(p.z*.15))
	if p.x<Sim.COAST_X: level=lerpf(level,Coast.elevation(p),smoothstep(88,96,-p.x))
	return level

static func biome(p:Vector3)->int:
	if p.z>34+sin(p.x*.14)*6: return 2
	if p.x>22 and p.z<5+sin(p.x*.16)*8: return 1
	if p.x< -25: return 0
	return 3

static func generate(modern:=true)->ArrayMesh:
	var plane:=PlaneMesh.new()
	plane.size=Sim.REACH*2
	plane.subdivide_width=int(plane.size.x/2)-1
	plane.subdivide_depth=int(plane.size.y/2)-1
	var arrays:=plane.get_mesh_arrays()
	var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var normals:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
	var colors:=PackedColorArray()
	var noise:=FastNoiseLite.new()
	noise.seed=771
	noise.frequency=.085
	for i in range(vertices.size()):
		var p:=vertices[i]+Sim.CENTER
		vertices[i]=p
		var y:=height_at(p,modern)
		var c:Color=[Color("#ae9f49"),Color("#8ac1ca"),Color("#a96551"),Color("#7fa66a")][biome(p)]
		if p.x<Sim.COAST_X: c=c.lerp(Coast.dye(p,y),smoothstep(88,96,-p.x))
		var edge:=Land.apron(p)
		if edge>0:
			var region:=Land.nearest(p)
			# Settlement wall colors are not an entire biome. Keep the
			# original warm refuge apron, then blend into actual grass/soil.
			var meadow:=Color("#8d9e63").lerp(Color("#a6a477"),.5+.5*sin(p.x*.019+p.z*.027))
			var tint:Color=meadow.lerp(Land.COLORS[region],1.-smoothstep(52.,125.,p.distance_to(Land.SITES[region])))
			var q:Vector3=p-Land.SITES[region]
			if y<.6: tint=tint.lerp(Color("#dabd8b"),.23)
			if absf(q.x)<14 and q.z>24 and q.z<55: tint=tint.lightened(.20)
			c=c.lerp(tint,smoothstep(0,35,edge))
		var fleck:=noise.get_noise_2d(p.x,p.z)
		c=c.lightened(maxf(0,fleck*.46)).darkened(maxf(0,-fleck*.44))
		var path:=minf(absf(p.x-4*sin(p.z*.12)),absf(p.z-4-4*cos(p.x*.11)))
		if p.x<Sim.COAST_X: path=absf(p.z-8-2*sin(p.x*.14))
		c=c.lerp(Color("#d0b68b"),.67*(1-smoothstep(0,18,edge))*(1-smoothstep(.65,2.8,path)))
		# A continuous dirt trail links the central plaza with the
		# authored trade paths outside the basin. Keep water unpainted.
		if y>-.19:
			var road:=Land.Wild.Trails.nearest(p,12.,modern)
			c=c.lerp(Color("#b4a07d"),.94*(1.-smoothstep(3.,8.,road)))
		colors.append(c.darkened(.16))
		vertices[i].y=y-.045
	# Reuse the sampled mesh for normals instead of evaluating every hill
	# two more times per vertex during initial load.
	var stride:=plane.subdivide_width+2
	for i in range(vertices.size()):
		var left:=i-1 if i%stride>0 else i
		var right:=i+1 if i%stride<stride-1 else i
		var back:=i-stride if i>=stride else i
		var front:=i+stride if i+stride<vertices.size() else i
		normals[i]=Vector3(vertices[left].y-vertices[right].y,4,vertices[back].y-vertices[front].y).normalized()
	arrays[Mesh.ARRAY_VERTEX]=vertices
	arrays[Mesh.ARRAY_COLOR]=colors
	arrays[Mesh.ARRAY_NORMAL]=normals
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh

static func ground_mesh(modern:bool)->ArrayMesh:
	if modern:
		if not cached_ground: cached_ground=generate()
		return cached_ground
	if not cached_legacy_ground: cached_legacy_ground=generate(false)
	return cached_legacy_ground

static func ground(g:Node,modern:=true):
	var land:=MeshInstance3D.new()
	land.name="BasinGround"
	land.mesh=ground_mesh(modern)
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://uplands.gdshader")
	land.material_override=mat
	g.world.add_child(land)

static func vegetation():
	var rng:=RandomNumberGenerator.new()
	rng.seed=3187
	var batch:=[[],[],[],[]]
	for i in range(6100):
		var p:=Vector3(rng.randf_range(-95,95),0,rng.randf_range(-87,87))
		if i>=4100:
			p.x=rng.randf_range(-191,-93)
			if absf(p.x-Sim.VERGE.x)<22 and p.z<11 and p.z> -41: continue
		if p.length()<27 or absf(p.x)<6 or absf(p.z-4)<6: continue
		var kind:=biome(p)
		var c:Color=[Color("#f4aa32"),Color("#87dfed"),Color("#ed6047"),Color("#5d975a")][kind]
		var size:=rng.randf_range(.65,1.36)
		p.y=height_at(p)
		if p.x<Sim.COAST_X:
			if p.y<.25 or absf(p.z-8)<5: continue
			c=Color("#529c8c") if i%3 else Color("#ef8883")
		if (i<240 or (i>=4100 and i<4220)) and Sim.HUNTS.all(func(h):return p.distance_to(h)>15):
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
	# Broken tree lines, crystal ridges and flower banks outside the central basin.
	for i in range(13900):
		var p:=Vector3(rng.randf_range(-407,311),0,rng.randf_range(-319,319))
		if Land.apron(p)<2: continue
		var region:=Land.nearest(p)
		var q:Vector3=p-Land.SITES[region]
		if absf(q.x)<50 and absf(q.z)<57: continue
		p.y=height_at(p)
		if p.y<.1: continue
		var c:Color=Land.LEAVES[region]
		var size:=rng.randf_range(.68,1.64)
		var grove:=sin(p.x*.12)+cos(p.z*.117)
		if i<3200 and p.distance_to(Land.START)>15 and grove>(-.9 if region==1 else .55):
			if region in [2,3,6]:
				batch[2].append([p+Vector3.UP*2.8*size,Vector3(1.4,6.4,1.4)*size,c])
			else:
				batch[0].append([p+Vector3.UP*2.6*size,Vector3(.43,5.8,.43)*size,Color("#684542")])
				for j in range(3):
					var off:=Vector3(cos(j*2.),4.4+j*1.22,sin(j*2.))*size
					batch[1].append([p+off,Vector3(3.-j*.54,2.,3.-j*.54)*size,c.darkened(.34-j*.16)])
		else:
			batch[3].append([p,Vector3(.21,.85,.21)*size,c.lightened(.33)])
	for k in range(4):
		# Clear only the immediate caravan stops; preserve the rest of the forest.
		batch[k]=batch[k].filter(func(entry):return Sim.Camps.nearby(entry[0],22.)<0 and not Sim.FieldJobs.clear(entry[0],6.) and Land.Wild.Trails.nearest(entry[0],10.)>Land.Wild.Trails.WIDTH+1.5 and not Waymarks.clear(entry[0]))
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
		cached_scatter.append(mm)

static func scatter(g:Node):
	if cached_scatter.is_empty(): vegetation()
	for k in range(cached_scatter.size()):
		var mm:=cached_scatter[k]
		var n:=MultiMeshInstance3D.new()
		n.multimesh=mm
		var mat:=ShaderMaterial.new()
		mat.shader=preload("res://leaves.gdshader")
		n.material_override=mat
		if k==3: n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.world.add_child(n)

static func create(g:Node,modern:=true):
	ground(g,modern)
	var wild:=Land.Wild.new()
	wild.name="Continent"
	wild.modern_crossings=modern
	g.world.add_child(wild)
	CapitalArt.mount(g.world)
	Land.Wild.Bridge.art(g,Land.Wild.raw_surface)
	Waymarks.art(g,height_at)
	scatter(g)
	var cover:=GroundCover.new()
	cover.modern_crossings=modern
	cover.sampler=func(p:Vector3): return cover_height(p,modern)
	cover.name="NaturalGroundCover"
	g.world.add_child(cover)
	Vista.water(g,Vector3(-48,-.53,0),Vector3(720,.5,640),false,true)
	Coast.create(g)
	horizons(g)
	for z in range(1,5):
		var n:Node3D=g.node(g.world,Sim.PASSES[z])
		n.rotation.y=0. if z==1 else atan2(-n.position.x,-n.position.z)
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

# All seven skylines stay anchored in the terrain. Both clients use the
# same kits, including the settlement foundations and signature monuments.
static func towns(g:Node)->Array[Node3D]:
	var posts:Array[Node3D]=[]
	var lamps:Array[Node3D]=[]
	var parent:Node3D=g.world
	var saved:Array[Vector3]=g.obstacles
	for i in range(Land.SITES.size()):
		var town:Node3D=g.node(parent,Land.SITES[i])
		town.name="Town"+str(i)
		g.world=town
		g.obstacles=[] as Array[Vector3]
		g.RegionArt.settlement(g,i)
		lamps.append_array(g.RegionArt.fortification(g,i))
		# Paired lanterns flank the shared rest point without blocking the road.
		for side in [-1,1]:
			var post:Node3D=g.node(town,Land.Sites.REST+Vector3(3*side,0,0))
			posts.append(post)
			g.cylinder(post,Vector3.UP*1.1,.18,.39,2.2,STONE)
			for y in [.28,2.2]:
				g.cylinder(post,Vector3.UP*y,.44,.51,.22,BRASS)
			g.RegionArt.gem(g,post,Vector3.UP*2.96,.41,1.35,Color("#ffd893"))
			var hoop:Node3D=g.ring(post,Vector3.UP*3,.85,BRASS)
			hoop.rotation.x=PI*.5
		g.ring(town,Land.Sites.REST+Vector3.UP*.09,2.8,Color("#ffcb74"))
		town.set_meta("colliders",g.obstacles)
		for child in town.find_children("*","GeometryInstance3D",true,false):
			if child.visibility_range_end==0: child.visibility_range_end=242.
	g.obstacles=saved
	g.world=parent
	return posts+lamps

# Ancient observatories leave distinct silhouettes above the watersheds.
# They form sight lines across open country, away from the old north road.
static func horizons(g:Node):
	for i in range(7):
		var p:Vector3=Land.SITES[i]+[Vector3(49,0,2),Vector3(-40,0,-16),Vector3(33,0,41),Vector3(45,0,-34),Vector3(-37,0,7),Vector3(-45,0,36),Vector3(38,0,-31)][i]
		var pivot:Node3D=g.node(g.world,p)
		var tint:Color=Land.LEAVES[i]
		var h:=24.+i*2.
		# Floating fragments leave the trail below unobstructed.
		var body:Node3D=g.node(pivot,Vector3.UP*h)
		body.rotation=Vector3(.15,1.+i*.63,i*.32)
		match i:
			0,4,6:
				for j in range(2+i%3):
					var halo:Node3D=g.ring(body,Vector3.ZERO,8.-j*1.6,BRASS if j==0 else tint)
					halo.rotation=Vector3(PI*.5,j*.77,.1)
				g.RegionArt.gem(g,body,Vector3.ZERO,2.4,11.,tint)
			1,5:
				for j in range(6):
					var arm:Node3D=g.node(body,Vector3.ZERO)
					arm.rotation.z=TAU*j/6.
					g.RegionArt.gem(g,arm,Vector3.UP*7,2.3,11,tint)
				g.RegionArt.gem(g,body,Vector3.ZERO,3.,6.,Color("#fff3b9"))
			2,3:
				for j in range(4):
					var arm:Node3D=g.node(body,Vector3.ZERO)
					arm.rotation.z=TAU*j/4.
					g.box(arm,Vector3.UP*9,Vector3(15,1.8,2.5),STONE)
					g.box(arm,Vector3.UP*8,Vector3(14,.43,2.6),tint,true)
				g.RegionArt.gem(g,body,Vector3.ZERO,3.,13.,tint)
