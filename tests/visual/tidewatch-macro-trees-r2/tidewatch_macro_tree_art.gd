extends Node3D
## Original Sunvale/Tidewatch macro-tree R2 candidate: bounded, exact retained roots.
## No collision, navigation, quest, world layout, or gameplay modifications.
## All-or-nothing resource guard, followed by whole-tree eligibility.
const SHADER = preload("res://tidewatch_macro_trees_r2/Tidewatch-Macro-Trees-R2.gdshader")
const DIR = "res://tidewatch_macro_trees_r2/"
const POINTS = [Vector2(14,24),Vector2(26,24),Vector2(82,17),Vector2(134,24),Vector2(188,24),Vector2(188,46)]
const MIN_DISTANCE = 6.2
const ROAD_CANOPY_CLEARANCE = 2.6
const MAX_DISTANCE = 48.0
const CELL = 24.0
const NEAR = 20.0
const MID = 43.0
const PAD = 3.0
var cells: Array = []
var elapsed := 0.0

static func route_distance(p:Vector3)->float:
	var point:=Vector2(p.x,p.z)
	var best:=INF
	for i in range(POINTS.size()-1):
		best=minf(best,point.distance_to(Geometry2D.get_closest_point_to_segment(point,POINTS[i],POINTS[i+1])))
	return best

static func mesh_materials(mesh:ArrayMesh)->bool:
	if mesh.get_surface_count()!=2:return false
	for i in range(2):
		var src:=mesh.surface_get_material(i) as StandardMaterial3D
		if src==null or src.albedo_texture==null or src.normal_texture==null or src.roughness_texture==null or src.ao_texture==null:return false
		# Embedded GLB ORM import is R=occlusion/G=roughness. Guard channels.
		if src.roughness_texture_channel!=BaseMaterial3D.TEXTURE_CHANNEL_GREEN or src.ao_texture_channel!=BaseMaterial3D.TEXTURE_CHANNEL_RED:return false
		var mat:=ShaderMaterial.new()
		mat.shader=SHADER
		mat.set_shader_parameter("foliage",i==1)
		mat.set_shader_parameter("surface_albedo",src.albedo_texture)
		mat.set_shader_parameter("surface_normal",src.normal_texture)
		mat.set_shader_parameter("surface_orm",src.roughness_texture)
		mat.set_shader_parameter("surface_ao",src.ao_texture)
		mat.set_shader_parameter("normal_strength",.58 if i==1 else .85)
		mesh.surface_set_material(i,mat)
	return true

static func load_kit()->Dictionary:
	var kit:Dictionary={}
	var path:=DIR+"Tidewatch_Coastal_Trees_R2.glb"
	if not ResourceLoader.exists(path):return {}
	var packed:=load(path) as PackedScene
	if packed==null:return {}
	var node:=packed.instantiate()
	for variant in ["A","B"]:
		var lods:Array=[]
		for lod in ["Near","Mid","Far"]:
			var child:=node.find_child("CoastalTree_"+variant+"_"+lod,true,false) as MeshInstance3D
			if child==null or child.mesh==null or not child.mesh is ArrayMesh:
				node.free()
				return {}
			var mesh:=child.mesh.duplicate() as ArrayMesh
			if not mesh_materials(mesh):
				node.free()
				return {}
			lods.append(mesh)
		kit[variant]=lods
	node.free()
	return kit

static func plan(requests:Array,batch:Array,terrain:Callable)->Dictionary:
	var kit:=load_kit()
	var result:Dictionary={"kit":kit,"roots":[],"skip":[{},{}]}
	if kit.is_empty():return result
	var radii:Dictionary={}
	for variant in kit:
		var radius:=0.
		for m in kit[variant]:
			for surface in range(m.get_surface_count()):
				for v in m.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]:
					radius=maxf(radius,Vector2(v.x,v.z).length())
		radii[variant]=radius
	# Dictionary membership avoids quadratic scans on the 20k retained scatter rows.
	var present0:Dictionary={}
	var present1:Dictionary={}
	for entry in batch[0]:present0[entry[0]]=entry
	for entry in batch[1]:present1[entry[0]]=entry
	for req in requests:
		var p:Vector3=req[0]
		if p.x< -8. or p.x>225.:continue
		var d:=route_distance(p)
		if d<MIN_DISTANCE or d>MAX_DISTANCE:continue
		if absf(terrain.call(p)-p.y)>.32:continue
		if not present0.has(req[4][0]):continue
		if not req[5].all(func(e):return present1.has(e[0])):continue
		# Stable variant and angle use no original RNG calls; source order stays unchanged.
		var code:=absi(roundi(p.x*891.)+roundi(p.z*421.))
		var variant:="A" if code%3!=0 else "B"
		var angle:=(float(code%101)/100.-.5)*1.25
		var scale_:float=req[1]*(1.0 if req[3] else .94)*(1.0 if variant=="A" else .89)
		# Keep a conservative swept horizontal radius off the road itself, including wind.
		# This lets the existing closest trunks be revised, without moving roots or
		# assuming that the old clearance filters imply a clear new silhouette.
		scale_=minf(scale_,(d-ROAD_CANOPY_CLEARANCE)/(float(radii[variant])+.16))
		if scale_<req[1]*.70:continue
		var clearance:float=d-scale_*(float(radii[variant])+.16)
		var c:Color=req[2]
		# Preserve original red/amber/green identity without neon flat coloration.
		var tint:=Color.WHITE.lerp(c,.64)
		var roots:Array=[req[4][0]]
		for entry in req[5]:
			result.skip[1][entry[0]]=true
			roots.append(entry[0])
		result.skip[0][req[4][0]]=true
		result.roots.append({"root":p,"scale":scale_,"source_size":req[1],"source_outer":req[3],"variant":variant,"angle":angle,"source_color":c,"tint":tint,"old":roots,"route_distance":d,"canopy_clearance":clearance,"height_error":terrain.call(p)-p.y})
	return result

func mount(plan_:Dictionary)->void:
	var groups:Dictionary={}
	for item in plan_.roots:
		var p:Vector3=item.root
		var coord:=Vector2i(floori(p.x/CELL),floori(p.z/CELL))
		var key:String=str(coord)+"_"+item.variant
		if not groups.has(key):groups[key]={"coord":coord,"variant":item.variant,"rows":[]}
		groups[key].rows.append(item)
	for group in groups.values():
		var meshes:Array=plan_.kit[group.variant]
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.use_colors=true
		mm.mesh=meshes[2]
		mm.instance_count=group.rows.size()
		var bounds:=AABB()
		var first:=true
		var center:=Vector3.ZERO
		for i in range(group.rows.size()):
			var row:Dictionary=group.rows[i]
			var t:=Transform3D(Basis(Vector3.UP,row.angle).scaled_local(Vector3.ONE*row.scale),row.root)
			mm.set_instance_transform(i,t)
			mm.set_instance_color(i,row.tint)
			center+=row.root
			for mesh in meshes:
				var box:AABB=t*mesh.get_aabb()
				bounds=box if first else bounds.merge(box)
				first=false
		center/=group.rows.size()
		mm.custom_aabb=bounds.grow(.25)
		var instance:=MultiMeshInstance3D.new()
		instance.name="OrganicTree_"+group.variant+"_"+str(group.coord.x)+"_"+str(group.coord.y)
		instance.multimesh=mm
		add_child(instance)
		cells.append({"center":center,"mm":mm,"meshes":meshes,"lod":2,"rows":group.rows.size(),"items":group.rows,"bounds":bounds,"custom_bounds":bounds.grow(.25)})
	set_process(not cells.is_empty())

func update_for_camera(pos:Vector3)->void:
	for cell in cells:
		var d:float=cell.center.distance_to(pos)
		var lod:int=cell.lod
		if lod==0 and d>NEAR+PAD:lod=1 if d<MID+PAD else 2
		elif lod==1:
			if d<NEAR-PAD:lod=0
			elif d>MID+PAD:lod=2
		elif lod==2 and d<MID-PAD:lod=0 if d<NEAR-PAD else 1
		if lod!=cell.lod:
			cell.mm.mesh=cell.meshes[lod]
			cell.lod=lod

func _process(delta:float)->void:
	elapsed+=delta
	if elapsed<.20:return
	elapsed=0.
	var camera:=get_viewport().get_camera_3d()
	if camera!=null:update_for_camera(camera.global_position)
