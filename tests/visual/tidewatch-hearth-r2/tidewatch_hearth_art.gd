extends RefCounted
## Tidewatch original rest-landmark and trade-sack surface revision.
## No collision, lights, interaction, rest or streaming-authority change.
const PATH="res://assets/tidewatch_hearth_r2/Tidewatch-Hearth-R2-Kit.glb"
const KINDS=["HearthBeacon","HearthInlay","TradeSacks"]
static var _cache:Dictionary={}
static var _trimmed_wood:Dictionary={}

static func meshes(path:String=PATH)->Dictionary:
	if path==PATH and not _cache.is_empty():return _cache
	if not ResourceLoader.exists(path,"PackedScene"):return {}
	var scene:=load(path) as PackedScene
	if scene==null:return {}
	var root:=scene.instantiate() as Node3D
	if root==null:return {}
	var out:Dictionary={}
	for node in root.find_children("*","MeshInstance3D",true,false):
		var mi:=node as MeshInstance3D
		var key:=String(mi.name)
		if key not in KINDS or out.has(key) or mi.mesh==null or mi.get_parent()!=root or not mi.transform.is_equal_approx(Transform3D.IDENTITY):
			root.free()
			return {}
		out[key]=mi.mesh
	root.free()
	if out.size()!=KINDS.size():return {}
	if path==PATH:_cache=out
	return out

static func mount(parent:Node3D,kind:String,kit:Dictionary)->MeshInstance3D:
	if not kit.has(kind):return null
	var node:=MeshInstance3D.new()
	node.name=kind
	node.mesh=kit[kind]
	node.visibility_range_end=242.
	node.visibility_range_end_margin=12.
	node.lod_bias=1.
	if kind=="HearthInlay":node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node

# Exact R1 sack closure caps are separate 36-triangle driftwood components.
# Remove only those two caps; preserve all other indices/material/UV/LOD.
static func cap_id(v:Vector3)->int:
	for i in range(2):
		var x:float=.66+.46*i
		if v.x>=x-.001 and v.x<=x+.24+.001 and v.y>=1.125-.001 and v.y<=1.175+.001 and v.z>=2.7662234-.001 and v.z<=2.8137765+.001:
			return i
	return -1

static func without_caps(v:PackedVector3Array,ids:PackedInt32Array)->Dictionary:
	var out:=PackedInt32Array()
	var removed:=[0,0]
	for i in range(0,ids.size(),3):
		var a:=cap_id(v[ids[i]])
		var b:=cap_id(v[ids[i+1]])
		var c:=cap_id(v[ids[i+2]])
		if a==b and b==c and a>=0:
			removed[a]+=1
		elif a<0 and b<0 and c<0:
			out.append(ids[i]);out.append(ids[i+1]);out.append(ids[i+2])
		else:
			# Unexpected mixed triangle: never alter any other wood.
			return {}
	return {"indices":out,"removed":removed}

static func trimmed_wood(original:ArrayMesh)->ArrayMesh:
	var key:=original
	if _trimmed_wood.has(key):return _trimmed_wood[key]
	if original.get_surface_count()!=1:return null
	var mat:=original.surface_get_material(0)
	if mat==null or mat.resource_name!="Weathered driftwood":return null
	var a:=original.surface_get_arrays(0)
	var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
	var ids:PackedInt32Array=a[Mesh.ARRAY_INDEX]
	if v.size()!=3888 or ids.size()!=6744:return null
	var cut:=without_caps(v,ids)
	if cut.is_empty() or cut.removed!=[36,36]:return null
	var lods:Dictionary={}
	var encoded:Array=original.get("_surfaces")[0].get("lods",[])
	for k in range(0,encoded.size(),2):
		var bytes:PackedByteArray=encoded[k+1]
		if bytes.size()%6!=0:return null
		var indices:=PackedInt32Array()
		# Exact indexed R1 mesh is below 65536 vertices (16-bit indices).
		for j in range(0,bytes.size(),2):indices.append(bytes.decode_u16(j))
		var simplified:=without_caps(v,indices)
		if simplified.is_empty():return null
		if not simplified.indices.is_empty():lods[encoded[k]]=simplified.indices
	a[Mesh.ARRAY_INDEX]=cut.indices
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,[],lods)
	mesh.surface_set_material(0,mat)
	mesh.resource_name="Tidewatch R2 original driftwood minus two sack closure caps"
	_trimmed_wood[key]=mesh
	return mesh

static func replace_sacks(model:Node3D,path:String=PATH)->bool:
	# Match exact R1 surface identity, mesh shape and transform before replacing.
	# Any unexpected reauthoring falls back to the original instead of hiding it.
	var exact:MeshInstance3D
	var wood:MeshInstance3D
	for node in model.find_children("*","MeshInstance3D",true,false):
		var mi:=node as MeshInstance3D
		if String(mi.name)=="Surface | Weathered driftwood" and mi.get_parent()==model and mi.transform.is_equal_approx(Transform3D.IDENTITY):wood=mi
		if String(mi.name)!="Surface | Sack jute" or mi.mesh==null or mi.get_parent()!=model:continue
		if mi.mesh.get_surface_count()!=1 or not mi.transform.is_equal_approx(Transform3D.IDENTITY):continue
		var mat:=mi.mesh.surface_get_material(0)
		if mat==null or mat.resource_name!="Sack jute":continue
		var bounds:=mi.mesh.get_aabb()
		if not bounds.position.is_equal_approx(Vector3(.55,.66,2.56)) or not bounds.size.is_equal_approx(Vector3(.92,.48,.46)):continue
		if exact!=null:return false
		exact=mi
	if exact==null or wood==null or not wood.mesh is ArrayMesh:return false
	var trimmed:=trimmed_wood(wood.mesh)
	if trimmed==null:return false
	var kit:=meshes(path)
	if kit.is_empty():return false
	var candidate:=mount(model,"TradeSacks",kit)
	if candidate==null:return false
	wood.mesh=trimmed
	exact.hide()
	return true
