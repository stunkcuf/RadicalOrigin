extends Node3D
## Test-only candidate. Do not attach to Reach.scatter or production client.
## Selected groups switch as a unit, preserve old transforms & colors, fail closed.
const Bark=preload("res://tidewatch_macro_trees_r2/Tidewatch-Macro-Trees-R2.gdshader")
const Leaves=preload("res://leaves.gdshader")
const Foliage=preload("res://Tidewatch-Distant-Coastal-Trees-R1-Foliage.gdshader")
const CLOSE=60.0
const DISTANT=68.0
const MAX_WIND_XZ=0.16*sqrt(1.0+0.60*0.60)
var groups:Array=[]
var unselected:Array=[]
var unselected_trace:Array=[[],[]]
var near_trace:Array=[[],[]]
var far_trace:Dictionary={"A":[],"B":[]}
var near_mm:Array=[]
var far_mm:Dictionary={}
var far_modes:Array=[]
var selected_indices:Array=[{},{}]
var updates:=0
var rows_touched:=0
var mesh_triangles:Dictionary={}
var bounds_by_variant:Dictionary={}
static func v3(a:Array)->Vector3:return Vector3(float(a[0]),float(a[1]),float(a[2]))
static func c4(a:Array)->Color:return Color(float(a[0]),float(a[1]),float(a[2]),float(a[3]))
static func transform_row(row:Dictionary)->Transform3D:
	return Transform3D(Basis(v3(row.basis[0]),v3(row.basis[1]),v3(row.basis[2])),v3(row.p))
static func color_close(a:Color,b:Color)->bool:
	return absf(a.r-b.r)<.0001 and absf(a.g-b.g)<.0001 and absf(a.b-b.b)<.0001 and absf(a.a-b.a)<.0001
static func mesh_tri(m:Mesh)->int:
	var tot:=0
	for i in m.get_surface_count():
		var a:=m.surface_get_arrays(i)
		if a[Mesh.ARRAY_INDEX]!=null:tot+=a[Mesh.ARRAY_INDEX].size()/3
		else:tot+=a[Mesh.ARRAY_VERTEX].size()/3
	return tot
static func mm_new(mesh:Mesh,n:int)->MultiMesh:
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_colors=true
	mm.mesh=mesh
	mm.instance_count=n
	return mm
func add_mm(mm:MultiMesh, label:String, old:=false)->void:
	var inst:=MultiMeshInstance3D.new()
	inst.name=label
	inst.multimesh=mm
	if old:
		var material:=ShaderMaterial.new()
		material.shader=Leaves
		inst.material_override=material
	add_child(inst)
func load_kit(path:String)->Dictionary:
	var res:=load(path) as PackedScene if ResourceLoader.exists(path) else null
	if res==null:return {}
	var node:=res.instantiate()
	var out:Dictionary={}
	for variant in ["A","B"]:
		var child:=node.find_child("CoastalTree_"+variant+"_Distant_R1",true,false) as MeshInstance3D
		if child==null or child.mesh==null or not child.transform.is_equal_approx(Transform3D.IDENTITY) or child.mesh.get_surface_count()!=2:
			node.free();return {}
		var mesh:=child.mesh.duplicate() as ArrayMesh
		if mesh_tri(mesh)!=(978 if variant=="A" else 982):
			node.free();return {}
		var valid:=true
		for i in range(2):
			var src:=mesh.surface_get_material(i) as StandardMaterial3D
			if src==null or src.albedo_texture==null or src.normal_texture==null or src.roughness_texture==null or src.ao_texture==null or src.roughness_texture_channel!=BaseMaterial3D.TEXTURE_CHANNEL_GREEN or src.ao_texture_channel!=BaseMaterial3D.TEXTURE_CHANNEL_RED:
				valid=false;break
			if i==1 and (src.transparency!=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR or !is_equal_approx(src.alpha_scissor_threshold,.45)):
				valid=false;break
			var mat:=ShaderMaterial.new()
			mat.shader=Bark if i==0 else Foliage
			if i==0:mat.set_shader_parameter("foliage",false)
			mat.set_shader_parameter("surface_albedo",src.albedo_texture)
			mat.set_shader_parameter("surface_normal",src.normal_texture)
			mat.set_shader_parameter("surface_orm",src.roughness_texture)
			mat.set_shader_parameter("surface_ao",src.ao_texture)
			mat.set_shader_parameter("normal_strength",.85 if i==0 else .58)
			mesh.surface_set_material(i,mat)
		if not valid:
			node.free();return {}
		out[variant]=mesh
	node.free()
	return out
func prepare(source:Array,source_rows:Array,placements:Array,path:String)->bool:
	if not groups.is_empty() or get_child_count()!=0 or source.size()!=4 or source_rows.size()!=4 or placements.size()!=23:return false
	var kit:=load_kit(path)
	if kit.size()!=2:return false
	var selected:Array=[{},{}]
	var planned:Array=[]
	var group_ids:Dictionary={}
	for p:Dictionary in placements:
		var rows:Array=p.old_exact_rows
		if rows.size()!=4 or p.old_rows.size()!=4 or p.old_rows[0]==81 or group_ids.has(p.old_rows[0]) or not kit.has(p.variant):return false
		group_ids[p.old_rows[0]]=true
		var g:Dictionary={"root":v3(p.root),"variant":p.variant,"rows":[[],[]],"old_id":p.old_rows[0],"scale":v3(p.scale_xyz),"angle":float(p.angle),"tint":c4(p.tint),"allowed_radius":float(p.allowed_radius)}
		if !g.root.is_finite() or !g.scale.is_finite() or g.scale.x<=0 or g.scale.y<=0 or g.scale.z<=0:return false
		var candidate:Mesh=kit[p.variant]
		g.transform=Transform3D(Basis(Vector3.UP,g.angle).scaled_local(g.scale),g.root)
		var radius:=0.
		for si in candidate.get_surface_count():
			for v:Vector3 in candidate.surface_get_arrays(si)[Mesh.ARRAY_VERTEX]:
				var world:Vector3=g.transform*v-g.root
				radius=maxf(radius,Vector2(world.x,world.z).length())
		g.swept_radius=radius+MAX_WIND_XZ*maxf(g.scale.x,g.scale.z)
		if g.swept_radius>=g.allowed_radius:return false
		for i in rows.size():
			var row:Dictionary=rows[i]
			var k:=int(row.kind)
			if k!=(0 if i==0 else 1):return false
			var want:=transform_row(row)
			var col:=c4(row.color)
			var found:=-1
			var mm:MultiMesh=source[k]
			for j in mm.instance_count:
				var t:Transform3D=source_rows[k][j].transform
				if t.origin.distance_to(want.origin)>0.0001:continue
				if !t.basis.is_equal_approx(want.basis) or !color_close(source_rows[k][j].color,col):continue
				if found>=0:return false
				found=j
			if found<0 or selected[k].has(found):return false
			selected[k][found]=true
			g.rows[k].append({"index":found,"transform":source_rows[k][found].transform,"color":source_rows[k][found].color})
		planned.append(g)
	if selected[0].size()!=23 or selected[1].size()!=69:return false
	# Nothing has been attached or removed until every exact source identity passes.
	groups=planned
	selected_indices=selected
	for k in [0,1]:
		var original:MultiMesh=source[k]
		var mm:=mm_new(original.mesh,original.instance_count-selected[k].size())
		var dst:=0
		for i in original.instance_count:
			if selected[k].has(i):continue
			mm.set_instance_transform(dst,source_rows[k][i].transform)
			mm.set_instance_color(dst,source_rows[k][i].color)
			unselected_trace[k].append(source_rows[k][i])
			dst+=1
		add_mm(mm,"UnselectedLegacy"+str(k),true)
		unselected.append(mm)
		var near:=mm_new(original.mesh,selected[k].size())
		add_mm(near,"SelectedNearLegacy"+str(k),true)
		near_mm.append(near)
	for variant in ["A","B"]:
		var count:=0
		var bounds:=AABB()
		for g:Dictionary in groups:
			if g.variant!=variant:continue
			var box:AABB=g.transform*kit[variant].get_aabb()
			# Conservative independent X/Z components, after scale. Vertical vertex displacement zero.
			var pad:=MAX_WIND_XZ*maxf(g.scale.x,g.scale.z)
			box=box.grow(pad)
			bounds=box if count==0 else bounds.merge(box)
			count+=1
		var mm:=mm_new(kit[variant],count)
		mm.custom_aabb=bounds
		bounds_by_variant[variant]=bounds
		far_mm[variant]=mm
		mesh_triangles[variant]=mesh_tri(kit[variant])
		add_mm(mm,"SelectedDistant"+variant)
	far_modes.resize(groups.size())
	far_modes.fill(false)
	# Initialize selected legacy data before exposing a test camera.
	rebuild()
	return true
func update_for_camera(pos:Vector3)->bool:
	if groups.is_empty() or !pos.is_finite():return false
	var changed:=false
	for i in groups.size():
		var distance:float=groups[i].root.distance_to(pos)
		var far:bool=far_modes[i]
		var next:=distance>=DISTANT if !far else distance>CLOSE
		if next!=far:
			far_modes[i]=next
			changed=true
	if changed:rebuild()
	return changed
func rebuild()->void:
	near_trace=[[],[]]
	far_trace={"A":[],"B":[]}
	var near_count:Array=[0,0]
	var far_count:Dictionary={"A":0,"B":0}
	for i in groups.size():
		var group:Dictionary=groups[i]
		if far_modes[i]:
			var mm:MultiMesh=far_mm[group.variant]
			var idx:int=far_count[group.variant]
			mm.set_instance_transform(idx,group.transform)
			mm.set_instance_color(idx,group.tint)
			far_trace[group.variant].append({"transform":group.transform,"color":group.tint})
			far_count[group.variant]+=1
			rows_touched+=1
		else:
			for k in [0,1]:
				for row:Dictionary in group.rows[k]:
					near_mm[k].set_instance_transform(near_count[k],row.transform)
					near_mm[k].set_instance_color(near_count[k],row.color)
					near_trace[k].append(row)
					near_count[k]+=1
					rows_touched+=1
	for k in [0,1]:near_mm[k].visible_instance_count=near_count[k]
	for variant in ["A","B"]:far_mm[variant].visible_instance_count=far_count[variant]
	updates+=1
