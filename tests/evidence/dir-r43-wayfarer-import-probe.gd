extends SceneTree
func v3(v:Vector3)->Array:
	return [v.x,v.y,v.z]
func v2(v:Vector2)->Array:
	return [v.x,v.y]
func read_mesh(node:MeshInstance3D)->Dictionary:
	var rows:Array=[]
	var mesh:Mesh=node.mesh
	for i in mesh.get_surface_count():
		var a:Array=mesh.surface_get_arrays(i)
		var mat:StandardMaterial3D=mesh.surface_get_material(i)
		var vv:Array=[]; var nn:Array=[]; var uv:Array=[]
		for q in a[Mesh.ARRAY_VERTEX]: vv.append(v3(q))
		for q in a[Mesh.ARRAY_NORMAL]: nn.append(v3(q))
		if a[Mesh.ARRAY_TEX_UV]!=null:
			for q in a[Mesh.ARRAY_TEX_UV]: uv.append(v2(q))
		var lods:Array=RenderingServer.mesh_get_surface(mesh.get_rid(),i).get("lods",[])
		var lod_rows:int=lods.size()
		rows.append({"material":mat.resource_name,"v":vv,"n":nn,"uv":uv,"i":Array(a[Mesh.ARRAY_INDEX]),"lod":lod_rows,"bone_array":a[Mesh.ARRAY_BONES]!=null,"weight_array":a[Mesh.ARRAY_WEIGHTS]!=null,"material_values":{"metallic":mat.metallic,"roughness":mat.roughness,"emission_enabled":mat.emission_enabled,"transparency":mat.transparency,"albedo_texture":mat.albedo_texture!=null,"normal_texture":mat.normal_texture!=null,"roughness_texture":mat.roughness_texture!=null}})
	return {"path":str(node.name),"position":v3(node.position),"rotation":v3(node.rotation),"scale":v3(node.scale),"skin":node.skin!=null,"surfaces":rows}
func traverse(node:Node, rows:Array):
	if node is MeshInstance3D: rows.append(read_mesh(node))
	for child in node.get_children(): traverse(child,rows)
func _initialize():
	var result:Dictionary={}
	for path in ["res://assets/peoples/pax.glb","res://assets/equipment/dawn_censer.glb"]:
		var s=load(path) as PackedScene
		assert(s!=null)
		var scene:Node=s.instantiate()
		var rows:Array=[]
		traverse(scene,rows)
		result[path]=rows
		scene.free()
	var out=FileAccess.open("../out/source-import.json",FileAccess.WRITE)
	out.store_string(JSON.stringify(result))
	out.close()
	print("Original exact GLBs imported; standalone, unmounted.")
	quit()
