extends Node3D
## Client-only, camera-streamed natural ground cover. No colliders, markers,
## RPCs, resource IDs, saved state or changes to authoritative geography.
const Land=preload("res://eldryth_land.gd")
const Sim=preload("res://trial_sim.gd")
const Waymarks=preload("res://trail_waymarks.gd")
const CELL=24.
const RADIUS=2
const SAMPLES=144
const MAX_PATCHES=25
const GRASS=[Color("#789c48"),Color("#599486"),Color("#417e4e"),Color("#a36d44"),Color("#9ba9aa"),Color("#469044"),Color("#98614b"),Color("#8477a7"),Color("#54a484"),Color("#7dbbd0"),Color("#9d8956")]
const STONE=[Color("#8b8b73"),Color("#b8aa83"),Color("#586c64"),Color("#6d493d"),Color("#8193a1"),Color("#637b69"),Color("#78524c"),Color("#625776"),Color("#577e7c"),Color("#74778e"),Color("#9d7c58")]
const BLOOM=[Color("#c7a2e7"),Color("#e3a9a0"),Color("#c7e7c3"),Color("#c9a069"),Color("#d4e8ed"),Color("#ed9bc3"),Color("#d5a89a"),Color("#cba0ea"),Color("#c7e1cf"),Color("#b4c7ed"),Color("#e3c99a")]
var sampler:Callable
var modern_crossings:=true
var patches:Dictionary={}
var pending:Array[Vector2i]=[]
var last:=Vector2i(999999,999999)
var meshes:Array[Mesh]=[]
var plant_mat:=ShaderMaterial.new()
var stone_mat:=StandardMaterial3D.new()

func _ready():
	name="NaturalGroundCover"
	plant_mat.shader=preload("res://ground_cover.gdshader")
	stone_mat.vertex_color_use_as_albedo=true
	stone_mat.roughness=.98

static func key_at(p:Vector3)->Vector2i:
	return Vector2i(floori(p.x/CELL),floori(p.z/CELL))

static func protected(p:Vector3,modern:=true)->bool:
	if Land.Wild.Capital.clearing(p):return true
	if p.x<Land.Wild.WEST+1. or p.x>Land.Wild.EAST-1. or p.z<Land.Wild.NORTH+1. or p.z>Land.Wild.SOUTH-1.:return true
	if p.length_squared()<31.*31. or Land.Sites.nearby(p,78.)>=0 or Sim.Camps.nearby(p,21.)>=0:return true
	if Land.Wild.Trails.nearest(p,9.,modern)<Land.Wild.Trails.WIDTH+1. or Waymarks.clear(p,16.,modern) or Sim.FieldJobs.clear(p,5.):return true
	if Sim.Landmarks.nearby(p,6.)>=0:return true
	for h in Sim.HUNTS:
		if p.distance_squared_to(h)<12.*12.:return true
	for h in Sim.PASSES:
		if p.distance_squared_to(h)<9.*9.:return true
	# Keep recognizable gatherables visible even when an older authority
	# hasn't enabled them. The small exclusion is art only, not a quest gate.
	if p.distance_squared_to(Sim.Herbs.point(Sim.Herbs.cell(p)))<3.5*3.5:return true
	if p.distance_squared_to(Sim.Veins.point(Sim.Veins.cell(p)))<4.*4.:return true
	var bridge:=Land.Wild.Bridge.crossing(p)
	if bridge>=0 and (modern or bridge==0):return true
	return false

static func zone(p:Vector3)->int:
	return Land.Wild.province(p) if Land.Wild.edge(p)>=0 else (1 if p.x< -165 and p.z>= -48 and p.z<70 else 0)

# Stable compact placement independent of frame timing, observer, save and
# terrain tile creation order. Every root samples the actual surface.
static func sites(k:Vector2i,height:Callable,modern:=true)->Array:
	var rng:=RandomNumberGenerator.new()
	rng.seed=posmod(k.x*73856093 ^ k.y*19349663 ^ 105373,2147483647)
	var origin:=Vector3(k.x*CELL,0,k.y*CELL)
	var result:Array=[]
	for i in range(SAMPLES):
		var p:=origin+Vector3(rng.randf_range(.35,CELL-.35),0,rng.randf_range(.35,CELL-.35))
		var chance:=rng.randf()
		var size:=rng.randf_range(.65,1.45)
		var rot:=rng.randf()*TAU
		var shade:=rng.randf_range(-.17,.16)
		if protected(p,modern):continue
		var y:float=height.call(p)
		if y<.4:continue
		var slope:=maxf(absf(float(height.call(p+Vector3(.6,0,0)))-y),absf(float(height.call(p+Vector3(0,0,.6)))-y))
		if slope>.71:continue
		var biome:=zone(p)
		var lush:=sin(p.x*.19+cos(p.z*.09))+cos(p.z*.17-p.x*.045)
		var barren:=biome in [3,4,6,7,9,10]
		if chance>(.46 if barren else .83)+lush*.09:continue
		var kind:=2 if chance<(.25 if barren else .12) else (1 if not barren and chance<.22 else 0)
		# Flowers are tiny mauve/cream decorative sprays, never resource-sized.
		var tint:Color=([GRASS,BLOOM,STONE][kind])[biome]
		if shade<0:tint=tint.darkened(-shade)
		else:tint=tint.lightened(shade)
		p.y=y-.065
		result.append([p,kind,size,rot,tint])
	return result

static func tri(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,ca:Color,cb:Color,cc:Color):
	for pair in [[a,ca],[b,cb],[c,cc]]:
		st.set_color(pair[1])
		st.add_vertex(pair[0])

static func plants(flower:bool)->ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Tapering bent ribbons, not tall cones. Soft color gradient from base to tip.
	for j in range(7):
		var a:=j*2.39996
		var dir:=Vector3(cos(a),0,sin(a))
		var cross:=Vector3(-dir.z,0,dir.x)
		var base:=dir*(.025+j*.018)
		var h:float=(.14+float(j%4)*.035) if flower else (.24+float(j%4)*.115)
		var w:=.017 if flower else .035
		var mid:=base+dir*.045+Vector3.UP*h*.56
		var tip:=base+dir*(.08 if flower else .18)+Vector3.UP*h
		var lo:=Color(.46,.56,.43)
		var hi:=Color(.95,1.,.84)
		tri(st,base-cross*w,base+cross*w,mid+cross*w*.72,lo,lo,hi)
		tri(st,base-cross*w,mid+cross*w*.72,mid-cross*w*.72,lo,hi,hi)
		tri(st,mid-cross*w*.72,mid+cross*w*.72,tip,hi,hi,Color.WHITE)
		if flower and j%2==0:
			for petal in range(5):
				var angle:=petal*TAU/5.
				var axis:=Vector3(cos(angle),0,sin(angle))
				var wing:=Vector3(-axis.z,0,axis.x)*.036
				tri(st,tip,tip+axis*.075+wing+Vector3.UP*.015,tip+axis*.075-wing+Vector3.UP*.015,Color.WHITE,Color.WHITE,Color.WHITE)
	st.generate_normals()
	return st.commit()

func ensure_meshes():
	if not meshes.is_empty():return
	meshes=[plants(false),plants(true)]
	var rock:=SphereMesh.new()
	rock.radius=.24
	rock.height=.33
	rock.radial_segments=7
	rock.rings=2
	meshes.append(rock)

func make_patch(k:Vector2i)->Node3D:
	ensure_meshes()
	var root:=Node3D.new()
	root.name="Cover_%d_%d"%[k.x,k.y]
	add_child(root)
	root.position=Vector3(k.x*CELL,0,k.y*CELL)
	var groups:=[[],[],[]]
	for placement in sites(k,sampler,modern_crossings):
		groups[placement[1]].append(placement)
	for kind in range(groups.size()):
		if groups[kind].is_empty():continue
		var mult:=MultiMesh.new()
		mult.transform_format=MultiMesh.TRANSFORM_3D
		mult.use_colors=true
		mult.mesh=meshes[kind]
		mult.instance_count=groups[kind].size()
		for i in range(mult.instance_count):
			var site:Array=groups[kind][i]
			var basis:=Basis(Vector3.UP,float(site[3])).scaled_local(Vector3.ONE*float(site[2]))
			mult.set_instance_transform(i,Transform3D(basis,site[0]-root.position))
			mult.set_instance_color(i,site[4])
		var node:=MultiMeshInstance3D.new()
		node.multimesh=mult
		node.material_override=stone_mat if kind==2 else plant_mat
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.visibility_range_end=56.
		node.visibility_range_end_margin=12.
		root.add_child(node)
	return root

func set_crossings(modern:bool,height:Callable):
	sampler=height
	if modern==modern_crossings:return
	modern_crossings=modern
	for patch in patches.values():
		patch.hide()
		patch.queue_free()
	patches.clear()
	pending.clear()
	last=Vector2i(999999,999999)

func follow(p:Vector3,immediate:=false):
	if not sampler.is_valid():return
	var k:=key_at(p)
	if k!=last:
		last=k
		pending.clear()
		for cell in patches.keys():
			if absi(k.x-cell.x)>RADIUS or absi(k.y-cell.y)>RADIUS:
				patches[cell].queue_free()
				patches.erase(cell)
		for x in range(k.x-RADIUS,k.x+RADIUS+1):
			for z in range(k.y-RADIUS,k.y+RADIUS+1):
				var cell:=Vector2i(x,z)
				if not patches.has(cell):pending.append(cell)
		pending.sort_custom(func(a,b):return a.distance_squared_to(k)>b.distance_squared_to(k))
	# Generation is spread across frames even after a long return/teleport.
	var budget:=MAX_PATCHES if immediate else 2
	while budget>0 and not pending.is_empty():
		var cell:Vector2i=pending.pop_back()
		patches[cell]=make_patch(cell)
		budget-=1

func _process(_dt:float):
	if DisplayServer.get_name()=="headless" or not is_visible_in_tree():return
	var cam:=get_viewport().get_camera_3d()
	if cam:follow(to_local(cam.global_position))
