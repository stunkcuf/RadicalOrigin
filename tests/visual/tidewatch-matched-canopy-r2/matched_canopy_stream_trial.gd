extends Node3D
## Test-only candidate. Do not attach to Reach.scatter or production client.
## Matched-family selection only. Preserve exact roots/tints and reject incomplete kits/rows.
const Bark=preload("res://tidewatch_macro_trees_r2/Tidewatch-Macro-Trees-R2.gdshader")
const Leaves=preload("res://leaves.gdshader")
const Foliage=preload("res://Tidewatch-Distant-Coastal-Trees-R1-Foliage.gdshader")
const MAX_WIND_XZ=0.16*sqrt(1.0+0.60*0.60)
const TIERS=["Near","Mid","Far"]
const TRIANGLES={"A_Near":1446,"A_Mid":978,"A_Far":906,"B_Near":1446,"B_Mid":982,"B_Far":858}
const CENTER=Vector3(.3,4.6,0.)
var groups:Array=[]
var unselected:Array=[]
var unselected_trace:Array=[[],[]]
var selected_indices:Array=[{},{}]
var tier_mm:Dictionary={}
var tier_trace:Dictionary={}
var tiers:Array[int]=[]
var bounds_by_key:Dictionary={}
var updates:=0
var rows_touched:=0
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
	var scene:=load(path) as PackedScene if ResourceLoader.exists(path) else null
	if scene==null:return {}
	var node:=scene.instantiate()
	var out:Dictionary={}
	var leaves:Dictionary={}
	var materials:Dictionary={}
	for variant in ["A","B"]:
		for tier in TIERS:
			var key:String=variant+"_"+tier
			var n:=node.find_child("CoastalTree_"+variant+"_Matched_R2_"+tier,true,false) as MeshInstance3D
			if n==null or n.mesh==null or not n.transform.is_equal_approx(Transform3D.IDENTITY) or n.mesh.get_surface_count()!=2 or mesh_tri(n.mesh)!=TRIANGLES[key]:
				node.free();return {}
			var mesh:=n.mesh.duplicate() as ArrayMesh
			var arrays:=mesh.surface_get_arrays(1)
			if leaves.has(variant):
				if arrays!=leaves[variant]:
					node.free();return {}
			else:leaves[variant]=arrays
			for i in 2:
				var s:=mesh.surface_get_material(i) as StandardMaterial3D
				if s==null or s.albedo_texture==null or s.normal_texture==null or s.roughness_texture==null or s.ao_texture==null or s.roughness_texture_channel!=BaseMaterial3D.TEXTURE_CHANNEL_GREEN or s.ao_texture_channel!=BaseMaterial3D.TEXTURE_CHANNEL_RED:
					node.free();return {}
				if i==1 and (s.transparency!=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR or !is_equal_approx(s.alpha_scissor_threshold,.45) or s.cull_mode!=BaseMaterial3D.CULL_DISABLED):
					node.free();return {}
				var maps=[s.albedo_texture,s.normal_texture,s.roughness_texture,s.ao_texture]
				if materials.has(i):
					# Exact shared texture resources in the imported GLB, not lookalikes.
					if maps!=materials[i].maps:
						node.free();return {}
				else:
					var mat:=ShaderMaterial.new()
					mat.shader=Bark if i==0 else Foliage
					if i==0:mat.set_shader_parameter("foliage",false)
					mat.set_shader_parameter("surface_albedo",maps[0])
					mat.set_shader_parameter("surface_normal",maps[1])
					mat.set_shader_parameter("surface_orm",maps[2])
					mat.set_shader_parameter("surface_ao",maps[3])
					mat.set_shader_parameter("normal_strength",.85 if i==0 else .58)
					materials[i]={"maps":maps,"material":mat}
				mesh.surface_set_material(i,materials[i].material)
			out[key]=mesh
	node.free()
	return out
func prepare(source:Array,source_rows:Array,placements:Array,path:String, camera:Vector3)->bool:
	if not groups.is_empty() or get_child_count()!=0 or source.size()!=4 or source_rows.size()!=4 or placements.size()!=23 or !camera.is_finite():return false
	var kit:=load_kit(path)
	if kit.size()!=6:return false
	var selected:Array=[{},{}]
	var planned:Array=[]
	var group_ids:Dictionary={}
	for p:Dictionary in placements:
		var rows:Array=p.old_exact_rows
		if rows.size()!=4 or p.old_rows.size()!=4 or p.old_rows[0]==81 or group_ids.has(p.old_rows[0]) or not kit.has(p.variant+"_Near"):return false
		group_ids[p.old_rows[0]]=true
		var g:Dictionary={"root":v3(p.root),"variant":p.variant,"rows":[[],[]],"old_id":p.old_rows[0],"scale":v3(p.scale_xyz),"angle":float(p.angle),"tint":c4(p.tint),"allowed_radius":float(p.allowed_radius)}
		if !g.root.is_finite() or !g.scale.is_finite() or g.scale.x<=0 or g.scale.y<=0 or g.scale.z<=0:return false
		g.transform=Transform3D(Basis(Vector3.UP,g.angle).scaled_local(g.scale),g.root)
		var center:Vector3=g.transform*CENTER-g.root
		var radius:=Vector2(center.x,center.z).length()
		for tier in TIERS:
			var mesh:Mesh=kit[p.variant+"_"+tier]
			for si in mesh.get_surface_count():
				for v:Vector3 in mesh.surface_get_arrays(si)[Mesh.ARRAY_VERTEX]:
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
	for variant in ["A","B"]:
		for tier in TIERS:
			var key:String=variant+"_"+tier
			var count:=0
			var bounds:=AABB()
			for g:Dictionary in groups:
				if g.variant!=variant:continue
				var box:AABB=g.transform*kit[key].get_aabb()
				box=box.expand(g.transform*CENTER)
				var pad:=MAX_WIND_XZ*maxf(g.scale.x,g.scale.z)
				box=box.grow(pad)
				bounds=box if count==0 else bounds.merge(box)
				count+=1
			var mm:=mm_new(kit[key],count)
			mm.custom_aabb=bounds
			bounds_by_key[key]=bounds
			tier_mm[key]=mm
			mm.visible_instance_count=0
			add_mm(mm,"Matched"+key)
	for g:Dictionary in groups:
		var d:float=g.root.distance_to(camera)
		tiers.append(0 if d<36. else (1 if d<64. else 2))
	rebuild()
	return true
static func select_tier(old:int,d:float)->int:
	if old==0:
		return 2 if d>=68. else (1 if d>=40. else 0)
	if old==1:
		return 0 if d<=32. else (2 if d>=68. else 1)
	return 0 if d<=32. else (1 if d<=60. else 2)
func update_for_camera(camera:Vector3)->bool:
	if groups.is_empty() or !camera.is_finite():return false
	var change:=false
	for i in groups.size():
		var next:=select_tier(tiers[i],groups[i].root.distance_to(camera))
		if next!=tiers[i]:
			tiers[i]=next
			change=true
	if change:rebuild()
	return change
func rebuild():
	tier_trace={}
	for key in tier_mm:tier_trace[key]=[]
	for i in groups.size():
		var g:Dictionary=groups[i]
		var key:String=g.variant+"_"+TIERS[tiers[i]]
		var mm:MultiMesh=tier_mm[key]
		var index:int=tier_trace[key].size()
		mm.set_instance_transform(index,g.transform)
		mm.set_instance_color(index,g.tint)
		tier_trace[key].append({"id":g.old_id,"transform":g.transform,"color":g.tint})
		rows_touched+=1
	for key in tier_mm:
		var mm:MultiMesh=tier_mm[key]
		mm.visible_instance_count=tier_trace[key].size()
	updates+=1
