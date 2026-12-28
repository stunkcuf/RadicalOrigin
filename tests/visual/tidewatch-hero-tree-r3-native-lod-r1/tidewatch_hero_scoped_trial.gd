extends "res://tidewatch_macro_tree_art.gd"
## Isolated acceptance fixture ONLY. Never referenced by production scene.
const HERO_IDS=[13,2,1,18,26]
const EXPECTED=["A","A","A","B","B"]
const CANDIDATE="res://tidewatch_macro_trees_r3/Tidewatch-Approach-Hero-Trees-R3.glb"
var splits:Dictionary={}
var hero_cells:Dictionary={}
var kit:Dictionary={}
var bound:=false

static func image_pin(tex:Texture2D)->Dictionary:
	if tex==null:return {}
	var im:=tex.get_image()
	if im==null:return {}
	if im.is_compressed():im.decompress()
	var h:=HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(im.get_data())
	return {"size":im.get_size(),"format":im.get_format(),"sha":h.finish().hex_encode()}

static func exact_surface(candidate:StandardMaterial3D,old:ShaderMaterial,i:int)->bool:
	if candidate==null or old==null:return false
	if candidate.metallic!=0.0 or candidate.transparency!=BaseMaterial3D.TRANSPARENCY_DISABLED or candidate.cull_mode!=(BaseMaterial3D.CULL_DISABLED if i==1 else BaseMaterial3D.CULL_BACK):return false
	if candidate.roughness_texture_channel!=BaseMaterial3D.TEXTURE_CHANNEL_GREEN or candidate.ao_texture_channel!=BaseMaterial3D.TEXTURE_CHANNEL_RED:return false
	for pair in [[candidate.albedo_texture,"surface_albedo"],[candidate.normal_texture,"surface_normal"],[candidate.roughness_texture,"surface_orm"],[candidate.ao_texture,"surface_ao"]]:
		var p:=image_pin(pair[0])
		if p.is_empty() or p!=image_pin(old.get_shader_parameter(pair[1])):return false
	return bool(old.get_shader_parameter("foliage"))==(i==1)

static func load_hero(path:String,base:Dictionary)->Dictionary:
	if not ResourceLoader.exists(path):return {}
	var packed:=load(path) as PackedScene
	if packed==null:return {}
	var root_node:=packed.instantiate()
	var result:Dictionary={}
	var valid:=root_node.get_child_count()==4
	for variant in ["A","B"]:
		var meshes:Array=[]
		if not base.has(variant):valid=false;break
		for i in 2:
			var name_="HeroTree_"+variant+"_"+["Near","Mid"][i]
			var n:=root_node.find_child(name_,true,false) as MeshInstance3D
			if n==null or not n.mesh is ArrayMesh or not n.transform.is_equal_approx(Transform3D.IDENTITY):valid=false;break
			var m:=n.mesh.duplicate() as ArrayMesh
			if m.get_surface_count()!=2:valid=false;break
			for s in 2:
				var a=m.surface_get_arrays(s)
				var b=base[variant][i].surface_get_arrays(s)
				if a[Mesh.ARRAY_VERTEX].size()!=b[Mesh.ARRAY_VERTEX].size() or a[Mesh.ARRAY_INDEX].size()!=b[Mesh.ARRAY_INDEX].size() or not exact_surface(m.surface_get_material(s),base[variant][i].surface_get_material(s),s):
					valid=false;break
			if not valid or not mesh_materials(m):valid=false;break
			meshes.append(m)
		if not valid:break
		meshes.append(base[variant][2])
		result[variant]=meshes
	root_node.free()
	return result if valid and result.size()==2 else {}

# Bind only after all resources and exact retained root identity / envelopes pass.
# No source plan mutation, no change to base row transforms, groups or centers.
func mount_scoped(plan_:Dictionary,reference:Dictionary,path:=CANDIDATE)->bool:
	if not cells.is_empty():return false
	mount(plan_)
	if plan_.roots.size()!=32 or reference.roots.size()!=5:return false
	var candidate:=load_hero(path,plan_.kit)
	if candidate.is_empty():return false
	var selected:Dictionary={}
	for i in HERO_IDS.size():
		var id:int=HERO_IDS[i]
		var row:Dictionary=plan_.roots[id]
		var matches=reference.roots.filter(func(r):return int(r.id)==id)
		if matches.size()!=1:return false
		var ref:Dictionary=matches[0]
		if row.variant!=EXPECTED[i] or row.root.distance_to(Vector3(ref.position[0],ref.position[1],ref.position[2]))>.0001 or absf(row.scale-float(ref.scale))>.000001 or absf(row.angle-float(ref.yaw))>.000001:return false
		selected[row.root]=id
	var proposed:Dictionary={}
	for ci in cells.size():
		var cell:Dictionary=cells[ci]
		var heroes:Array=[]
		var ordinary:Array=[]
		for row in cell.items:
			if not selected.has(row.root):ordinary.append(row);continue
			var t:=Transform3D(Basis(Vector3.UP,row.angle).scaled_local(Vector3.ONE*row.scale),row.root)
			for lod in 2:
				var m:Mesh=candidate[row.variant][lod]
				var radius:=0.
				for s in m.get_surface_count():
					for v in m.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:radius=maxf(radius,Vector2(v.x,v.z).length())
				if row.route_distance-(radius+.16)*row.scale<row.canopy_clearance-.00001 or not cell.custom_bounds.encloses((t*m.get_aabb()).grow(.16*row.scale)):return false
			heroes.append(row)
		if not heroes.is_empty():proposed[ci]={"heroes":heroes,"ordinary":ordinary}
	if proposed.size()!=4:return false
	# The single mixed cell and its original rows must be the expected source identities.
	var mixed:=0
	for ci in proposed:
		var p:Dictionary=proposed[ci]
		if not p.ordinary.is_empty():
			mixed+=1
			if p.heroes.size()!=1 or selected[p.heroes[0].root]!=18 or p.ordinary.size()!=1 or p.ordinary[0].root!=plan_.roots[19].root:return false
	if mixed!=1:return false
	kit=candidate
	for ci in proposed:
		var cell:Dictionary=cells[ci]
		var p:Dictionary=proposed[ci]
		hero_cells[ci]=p
		if p.ordinary.is_empty():
			cell.meshes=kit[cell.items[0].variant]
		else:
			var base_instance:=get_child(ci) as MultiMeshInstance3D
			var hero:=make_batch("HeroScoped_"+str(ci),p.heroes,kit[cell.items[0].variant][2],cell.custom_bounds)
			var ordinary:=make_batch("OrdinaryScoped_"+str(ci),p.ordinary,cell.meshes[2],cell.custom_bounds)
			hero.visible=false
			ordinary.visible=false
			splits[ci]={"base":base_instance,"hero":hero,"ordinary":ordinary}
	bound=true
	return true

func make_batch(name_:String,rows:Array,mesh:Mesh,bounds:AABB)->MultiMeshInstance3D:
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_colors=true
	mm.mesh=mesh
	mm.instance_count=rows.size()
	for i in rows.size():
		var row:Dictionary=rows[i]
		mm.set_instance_transform(i,Transform3D(Basis(Vector3.UP,row.angle).scaled_local(Vector3.ONE*row.scale),row.root))
		mm.set_instance_color(i,row.tint)
	mm.custom_aabb=bounds
	var inst:=MultiMeshInstance3D.new()
	inst.name=name_
	inst.multimesh=mm
	add_child(inst)
	return inst

func update_for_camera(pos:Vector3)->void:
	super.update_for_camera(pos)
	for ci in splits:
		var cell:Dictionary=cells[ci]
		var split:Dictionary=splits[ci]
		var lod:int=cell.lod
		split.base.visible=lod==2
		split.hero.visible=lod<2
		split.ordinary.visible=lod<2
		split.hero.multimesh.mesh=kit[cell.items[0].variant][lod]
		split.ordinary.multimesh.mesh=cell.meshes[lod]
