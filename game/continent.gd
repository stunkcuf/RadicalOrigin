extends Node3D
## A 1:50 traversal prototype of the supplied 2400 by 1800 km envelope.
## World coordinates stay in metres. The existing starter basin is in Sunvale.
## Only surface geometry is generated here. No additional town or quest copies.
const Art=preload("res://river_art.gd")
const River=preload("res://glassrun.gd")
const Camps=preload("res://frontier_camps.gd")
const FieldJobs=preload("res://trail_commissions.gd")
const Trails=preload("res://wilderness_paths.gd")
const Waymarks=preload("res://trail_waymarks.gd")
const Bridge=preload("res://bellstone_bridge.gd")
const Sites=preload("res://settlement_sites.gd")
const Capital=preload("res://capital_beacon_site.gd")
const CENTER=Vector3(9600,0,-5400)
const EXTENT=Vector2(24000,18000)
const WEST= -14400.
const EAST=33600.
const NORTH= -23400.
const SOUTH=12600.
const BASIN=Vector3(-408,0,-320)
const TILE=Vector2(120,128)
const NAMES=["Sunvale Plains","Cindercoast Isles","Valenwood Expanse","Emberfall Highlands","Frostspire Reaches","Mythrid Jungle","Karthan Badlands","The Voidward Scar","Eldryth Core","Astral Rift Isles","Ironroot Wastes"]
# Ironroot is shown on the reference but is not assigned a numbered zone.
const LOCATIONS=[Vector2(.30,.65),Vector2(.14,.76),Vector2(.56,.32),Vector2(.27,.36),Vector2(.52,.12),Vector2(.51,.81),Vector2(.89,.64),Vector2(.84,.16),Vector2(.56,.56),Vector2(.78,.88),Vector2(.81,.41)]
const GROUND=[Color("#8ea952"),Color("#d9b271"),Color("#447d46"),Color("#853c2b"),Color("#d3e8fa"),Color("#558844"),Color("#78393a"),Color("#524377"),Color("#52a598"),Color("#765d96"),Color("#b47536")]
const CROWN=[Color("#d4b846"),Color("#24a48e"),Color("#39825f"),Color("#ff823e"),Color("#b4efff"),Color("#34924b"),Color("#ed583e"),Color("#c686fe"),Color("#8fe1f2"),Color("#91e3f9"),Color("#efb761")]
static var relief:FastNoiseLite
static var atlas:Texture2D
static var legacy_atlas:Texture2D
var modern_crossings:=true
var patches:Dictionary={}
var ground_mat:=ShaderMaterial.new()
var horizon:MeshInstance3D
var flora_mat:=ShaderMaterial.new()
var crystal_mat:=ShaderMaterial.new()
var stream_mat:=ShaderMaterial.new()
var last:=Vector2i(9999,9999)
var pending:Array[Vector2i]=[]

static func uv(p:Vector3)->Vector2:
	return Vector2((p.x-WEST)/48000.,(p.z-NORTH)/36000.)

static func point(v:Vector2)->Vector3:
	return Vector3(WEST+v.x*48000.,0,NORTH+v.y*36000.)

static func edge(p:Vector3)->float:
	return maxf(absf(p.x+48.)-360.,absf(p.z)-320.)

static func province(p:Vector3)->int:
	var v:=uv(p)+Vector2(sin(p.z*.00121)+.4*cos(p.x*.0031),sin(p.x*.00148)+.4*cos(p.z*.0033))*.016
	var best:=0
	var distance:=INF
	for i in range(LOCATIONS.size()):
		var d:=v.distance_squared_to(LOCATIONS[i])
		if d<distance:
			best=i
			distance=d
	return best

static func height(p:Vector3)->float:
	if relief==null:
		relief=FastNoiseLite.new()
		relief.seed=41729
		relief.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		relief.frequency=.001
		relief.fractal_octaves=3
	var v:=uv(p)
	var x:=p.x
	var z:=p.z
	var shelf:=relief.get_noise_2d(x,z)
	var rolls:=relief.get_noise_2d(x*5.,z*5.)
	var detail:=relief.get_noise_2d(x*21.,z*21.)
	var alpine:=1.-smoothstep(.13,.36,v.y+.038*shelf)
	var volcanic:=1.-smoothstep(.045,.196,v.distance_to(LOCATIONS[3]))
	var karst:=1.-smoothstep(.03,.185,v.distance_to(LOCATIONS[6]))
	var arc:=smoothstep(.38,.53,v.distance_to(Vector2(.52,.51))+.033*shelf)
	var ribs:=maxf(0.,1.-absf(shelf*1.42))
	var height_:=14.+shelf*23.+rolls*6.+detail*1.2
	height_+=(alpine*152.+volcanic*105.+karst*74.)*ribs*ribs
	# Braided shallows and coastal bars are fordable at this stage.
	var channel:=absf(shelf+.095*rolls)
	var ford:=smoothstep(.011,.088,channel)
	var shore:=smoothstep(.24,.68,arc-shelf*.45)
	var water:=maxf(shore,(1.-ford)*(1.-alpine))
	var h:=lerpf(maxf(.12,height_),-.64,water)
	# Feather into the existing two-metre mesh at the edge of the basin.
	h=River.carve(p,h,rolls,detail)
	return Capital.terrain_height(p,lerpf(3.,h,smoothstep(0,74,edge(p)))*(1.-Sites.clearing(p)))

static func paint(p:Vector3,h:float,i:int,modern:=true)->Color:
	if h<-.24: return Color("#32789b")
	var tint:Color=GROUND[i]
	var valley:=River.reach(p)
	if valley>0:
		var distance:=absf(p.z-River.bed(p.x))
		var green:=Color("#78b35d").lerp(Color("#317e64"),smoothstep(0.,7600.,p.x))
		var cliff:=smoothstep(18.,48.,h)
		tint=tint.lerp(green.lerp(Color("#63737b"),cliff),valley)
		if distance<River.width(p.x)+2 and River.ford(p.x)>.7: return Color("#d7c695")
	var grain:=sin(p.x*.106+p.z*.093)*cos(p.z*.181)*.08
	tint=tint.lightened(maxf(0.,grain)).darkened(maxf(0.,-grain))
	if i==4: tint=tint.lerp(Color("#e2f7ff"),smoothstep(60,125,h))
	elif i==3: tint=tint.lerp(Color("#da4b1e"),smoothstep(60,130,h))
	var base:=Color("#dbbd84").lerp(tint,smoothstep(0.,3.2,h))
	var town:=Sites.nearby(p,165.)
	if town>0:
		var q:Vector3=p-Sites.POINTS[town]
		var dirt:Color=Sites.TINT[town].lerp(Color("#d7b881"),1.-smoothstep(2.,6.,absf(q.x)))
		base=base.lerp(dirt,Sites.clearing(p))
	var trail:=Trails.nearest(p,10.,modern)
	if trail<Trails.WIDTH+3.:
		var worn:=Color("#b4a07d").lerp(Color("#88765e"),smoothstep(25.,100.,h))
		base=base.lerp(worn,1.-smoothstep(Trails.WIDTH-2.,Trails.WIDTH+3.,trail))
	return base.lerp(Color("#8d9184"),Capital.weight(p)*.84)

static func overview(modern:=true)->Texture2D:
	if modern and atlas: return atlas
	if not modern and legacy_atlas: return legacy_atlas
	var img:=Image.create_empty(320,240,false,Image.FORMAT_RGB8)
	for y in range(240):
		for x in range(320):
			var p:=point(Vector2((x+.5)/320.,(y+.5)/240.))
			var h:=height(p)
			var c:=paint(p,h,province(p),modern)
			var intensity:=clampf(.76+.012*(h-height(p+Vector3(-90,0,-90))),.49,1.)
			img.set_pixel(x,y,c*intensity)
	var result:=ImageTexture.create_from_image(img)
	if modern: atlas=result
	else: legacy_atlas=result
	return result

func _init():
	ground_mat.shader=preload("res://uplands.gdshader")
	flora_mat.shader=preload("res://leaves.gdshader")
	crystal_mat.shader=preload("res://glass_glow.gdshader")
	stream_mat.shader=preload("res://coast_water.gdshader")

func _process(_dt):
	if not is_visible_in_tree() or DisplayServer.get_name()=="headless": return
	var camera:=get_viewport().get_camera_3d()
	if camera:
		camera.far=810.
		follow(to_local(camera.global_position))

func set_crossings(modern:bool):
	if modern_crossings==modern: return
	modern_crossings=modern
	for root in patches.values():
		root.hide()
		root.queue_free()
	patches.clear()
	pending.clear()
	if horizon: horizon.hide()
	last=Vector2i(9999,9999)

func follow(p:Vector3,immediate:=false):
	var grid:=Vector2i((Vector2(p.x-BASIN.x,p.z-BASIN.z)/TILE).floor())
	if grid!=last:
		var first:=last.x==9999 or absi(grid.x-last.x)>1 or absi(grid.y-last.y)>1
		last=grid
		skyline(grid)
		pending.clear()
		for key in patches.keys():
			if absi(key.x-grid.x)>2 or absi(key.y-grid.y)>2:
				patches[key].queue_free()
				patches.erase(key)
		for x in range(grid.x-2,grid.x+3):
			for y in range(grid.y-2,grid.y+3):
				if x>=0 and x<6 and y>=0 and y<5: continue
				var id:=Vector2i(x,y)
				if not patches.has(id): pending.append(id)
		pending.sort_custom(func(a,b):return a.distance_squared_to(grid)>b.distance_squared_to(grid))
		immediate=immediate or first
	while not pending.is_empty():
		var id:Vector2i=pending.pop_back()
		patches[id]=patch(id)
		if not immediate: break

func patch(id:Vector2i)->Node3D:
	var root:=Node3D.new()
	add_child(root)
	root.position=BASIN+Vector3((id.x+.5)*TILE.x,0,(id.y+.5)*TILE.y)
	var plane:=PlaneMesh.new()
	plane.size=TILE
	plane.subdivide_width=29
	plane.subdivide_depth=31
	var data:=plane.get_mesh_arrays()
	var verts:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
	var normals:PackedVector3Array=data[Mesh.ARRAY_NORMAL]
	var colors:=PackedColorArray()
	var wet:=false
	for i in range(verts.size()):
		var p:=root.position+verts[i]
		var h:=height(p)
		verts[i].y=h-.055
		colors.append(paint(p,h,province(p),modern_crossings))
		if h<-.18: wet=true
	for i in range(verts.size()):
		var left:=i-1 if i%31>0 else i
		var right:=i+1 if i%31<30 else i
		var back:=i-31 if i>=31 else i
		var front:=i+31 if i+31<verts.size() else i
		normals[i]=Vector3(verts[left].y-verts[right].y,8,verts[back].y-verts[front].y).normalized()
	data[Mesh.ARRAY_VERTEX]=verts
	data[Mesh.ARRAY_NORMAL]=normals
	data[Mesh.ARRAY_COLOR]=colors
	var land:=MeshInstance3D.new()
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	land.mesh=mesh
	land.material_override=ground_mat
	root.add_child(land)
	if wet:
		var water:=MeshInstance3D.new()
		var surface:=PlaneMesh.new()
		surface.size=TILE
		water.mesh=surface
		water.material_override=stream_mat
		water.position.y=-.28
		water.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(water)
	grove(root,id)
	return root

func grove(root:Node3D,id:Vector2i):
	var rng:=RandomNumberGenerator.new()
	rng.seed=14137+id.x*39119+id.y*937147
	var biome:=province(root.position)
	var batch:=[[],[],[],[],[],[]]
	Art.details(batch,root.position,func(p:Vector3): return surface(p,modern_crossings))
	var river:=River.reach(root.position)>0 or River.reach(root.position+Vector3(60,0,64))>0 or River.reach(root.position-Vector3(60,0,64))>0
	var density:int=[36,61,108,26,46,121,35,32,70,27,42][biome]
	if river: density=74
	for i in range(density+(190 if river else 135)):
		var at:=Vector3(rng.randf_range(-59,59),0,rng.randf_range(-63,63))
		var p:=at+root.position
		at.y=height(p)
		if at.y<.5 or Capital.clearing(p) or Sites.clearing(p)>.68 or Camps.nearby(p,24.)>=0 or FieldJobs.clear(p,7.) or Waymarks.clear(p,16.,modern_crossings) or (Bridge.crossing(p,3.)>=0 if modern_crossings else Bridge.crossing(p,3.)==0) or Trails.nearest(p,9.,modern_crossings)<Trails.WIDTH+1.5: continue
		var c:Color=CROWN[biome]
		var scale_:=rng.randf_range(.65,1.52)
		if river and River.reach(p)>.15:
			var dist:=absf(p.z-River.bed(p.x))-River.width(p.x)
			if River.ford(p.x)>.46 and dist<44 or absf(p.x)<22 and absf(p.z+540.)<75: continue
			if i<density:
				if dist<5 or (dist<86 and rng.randf()<.43): continue
				Art.tree(batch,at,rng,smoothstep(1600.,7200.,p.x))
			elif i%7==0:
				var size:=scale_*(1.2 if at.y<15 else 3.6)
				Art.stone(batch,at-Vector3.UP*.19,Vector3(1.,.86,1.43)*size,Color("#66737b"),rng.randf_range(-.6,.6))
			else:
				var tint:=Color("#cbe471") if i%2==0 else Color("#82b552")
				for j in range(4):
					var off:=Vector3(cos(j*1.6),0,sin(j*1.6))*.21
					var tip:=at+off+Vector3.UP*.31*scale_
					batch[2].append([tip,Vector3(.13,1.,.13)*scale_,tint])
					if i%5==0: Art.stone(batch,tip+Vector3.UP*.42*scale_,Vector3(.15,.17,.15),Color("#ffcb47") if i%3 else Color("#dfaaff"))
		elif i>=density:
			if i%6==0:
				var rock:Color=GROUND[biome].darkened(.46)
				batch[3].append([at,Vector3(1.4,1.53,1.05)*scale_,rock])
			else:
				for j in range(3):
					batch[2].append([at+Vector3(.26*j,.19,.13*j),Vector3(.16,.8,.14)*scale_,c.lightened(.09)])
		elif biome in [3,6,7,9,10]:
			var mineral:Color=GROUND[biome].darkened(.45)
			for j in range(4):
				var r:=scale_*(1.-.185*j)
				var off:=Vector3(sin(j*2.)*j*.85,0,cos(j*2.)*j*.85)
				batch[3].append([at+off,Vector3(2.9,5.,2.6)*r,mineral])
				if biome in [7,9]:
					batch[2].append([at+off+Vector3.UP*4.6*r,Vector3(1.45,9.,1.45)*r,c.lightened(.10*j)])
				else:
					var tall:=Vector3(2.2,8.,2.05)*r
					batch[3].append([at+off+Vector3.UP*2.9*r,tall,mineral.lightened(.095*j)])
					batch[3].append([at+off+Vector3.UP*6.6*r,Vector3(1.89,.56,1.8)*r,c])
		else:
			var tall:=1.6 if biome in [2,5] else 1.
			batch[0].append([at+Vector3.UP*2.65*scale_*tall,Vector3(.4,6.6*tall,.4)*scale_,Color("#614436")])
			for j in range(3):
				var size:=Vector3(3.7-.76*j,2.5,3.7-.76*j)
				if biome==4: size=Vector3(2.75-.68*j,4.2,2.75-.68*j)
				if biome in [2,5]: size=Vector3(4.6-.35*j,3.8,4.6-.35*j)
				var top:=at+Vector3(0,4.7*tall+j*1.36,0)*scale_
				batch[1].append([top,size*scale_,c.darkened(.4-.16*j)])
	for k in range(batch.size()):
		if batch[k].is_empty(): continue
		var shape:=CylinderMesh.new()
		shape.height=1.
		shape.bottom_radius=1.
		shape.top_radius=[.72,.04 if biome==4 else .68,.035,.69,1.,.03][k]
		shape.radial_segments=5 if k in [0,2] else 7
		shape.rings=0
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.use_colors=true
		if k==4:
			var crown:=SphereMesh.new()
			crown.radius=1.
			crown.height=2.
			crown.radial_segments=7
			crown.rings=2
			mm.mesh=crown
		else: mm.mesh=shape
		mm.instance_count=batch[k].size()
		for j in range(mm.instance_count):
			var a:Array=batch[k][j]
			var rot:=Basis.IDENTITY
			if a.size()>3:
				rot=a[3] if a[3] is Basis else Basis(Vector3.FORWARD,a[3])
			elif k>=2: rot=Basis(Vector3.FORWARD,rng.randf_range(-.32,.32))
			mm.set_instance_transform(j,Transform3D(rot.scaled_local(a[1]),a[0]))
			mm.set_instance_color(j,a[2])
		var node:=MultiMeshInstance3D.new()
		node.multimesh=mm
		node.material_override=crystal_mat if k==5 else flora_mat
		if k==2:
			node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if river: node.visibility_range_end=180.
		root.add_child(node)

# PlaneMesh splits each four-metre quad along its anti-diagonal. Sample the
# same triangle under the avatar even on steep alpine slopes.
static func surface(p:Vector3,modern:=true)->float:
	var ground:=raw_surface(p)+Capital.floor_offset(p)
	var crossing:=Bridge.crossing(p)
	return maxf(ground,Bridge.deck_at(crossing,p,raw_surface)) if crossing>=0 and (modern or crossing==0) else ground

static func raw_surface(p:Vector3)->float:
	var base:=Vector3(floorf(p.x/4.)*4.,0,floorf(p.z/4.)*4.)
	var uv_:=Vector2(p.x-base.x,p.z-base.z)*.25
	var b:=height(base+Vector3(4,0,0))
	var c:=height(base+Vector3(0,0,4))
	if uv_.x+uv_.y<=1.:
		return height(base)*(1.-uv_.x-uv_.y)+b*uv_.x+c*uv_.y
	return height(base+Vector3(4,0,4))*(uv_.x+uv_.y-1.)+b*(1.-uv_.y)+c*(1.-uv_.x)

# A single low-resolution continuation of the local terrain fills the far
# view. Sink its inner apron beneath the detailed tiles to prevent z fighting.
func skyline(grid:Vector2i):
	if not horizon:
		horizon=MeshInstance3D.new()
		horizon.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		horizon.material_override=ground_mat
		add_child(horizon)
	horizon.position=BASIN+Vector3((grid.x+.5)*TILE.x,0,(grid.y+.5)*TILE.y)
	var plane:=PlaneMesh.new()
	plane.size=Vector2(1920,1920)
	plane.subdivide_width=79
	plane.subdivide_depth=79
	var data:=plane.get_mesh_arrays()
	var verts:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
	var colors:=PackedColorArray()
	for i in range(verts.size()):
		var p:=horizon.position+verts[i]
		var h:=height(p)
		var radius:=maxf(absf(verts[i].x),absf(verts[i].z))
		var inset:=minf(smoothstep(170.,330.,radius),smoothstep(-5.,90.,edge(p)))
		verts[i].y=lerpf(-40.,h-5.,inset)
		colors.append(paint(p,h,province(p),modern_crossings).darkened(.24))
	data[Mesh.ARRAY_VERTEX]=verts
	data[Mesh.ARRAY_COLOR]=colors
	var far_mesh:=ArrayMesh.new()
	far_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	horizon.mesh=far_mesh
	horizon.show()
