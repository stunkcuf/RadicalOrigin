extends SceneTree
# Headless technical import only. No display, no GPU alpha/wind measurement.
func _initialize()->void:
	call_deferred("run")
func run()->void:
	var res=load("res://Tidewatch-Distant-Coastal-Trees-R1.glb")
	if not res is PackedScene:push_error("GLB missing or invalid");quit(1);return
	var root=res.instantiate()
	var records=[]
	for key in ["A","B"]:
		var n=root.find_child("CoastalTree_"+key+"_Distant_R1",true,false)
		assert(n is MeshInstance3D)
		assert(n.transform.is_equal_approx(Transform3D.IDENTITY))
		var m=n.mesh
		assert(m.get_surface_count()==2)
		var rec={"node":n.name,"surfaces":[]}
		for i in range(m.get_surface_count()):
			var a=m.surface_get_arrays(i)
			var v=a[Mesh.ARRAY_VERTEX];var ix=a[Mesh.ARRAY_INDEX]
			var uv=a[Mesh.ARRAY_TEX_UV];var normal=a[Mesh.ARRAY_NORMAL]
			var color=a[Mesh.ARRAY_COLOR];var tangent=a[Mesh.ARRAY_TANGENT]
			assert(v.size()>0 and ix.size()>0 and ix.size()%3==0)
			assert(uv.size()==v.size() and normal.size()==v.size() and color.size()==v.size() and tangent.size()==v.size()*4)
			var material=m.surface_get_material(i) as StandardMaterial3D
			assert(material!=null and material.albedo_texture!=null and material.normal_texture!=null and material.roughness_texture!=null and material.ao_texture!=null)
			assert(material.metallic==0)
			if i==1:
				assert(material.transparency==BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR)
				assert(is_equal_approx(material.alpha_scissor_threshold,.45))
				assert(material.cull_mode==BaseMaterial3D.CULL_DISABLED)
			var bad=0
			var radius=0.
			for q in v:radius=maxf(radius,Vector2(q.x,q.z).length())
			for j in range(0,ix.size(),3):
				var v0=v[ix[j]];var v1=v[ix[j+1]];var v2=v[ix[j+2]]
				var u0=uv[ix[j]];var u1=uv[ix[j+1]];var u2=uv[ix[j+2]]
				if (v1-v0).cross(v2-v0).length()<1e-9 or absf((u1-u0).cross(u2-u0))<1e-10:bad+=1
			assert(bad==0)
			rec.surfaces.append({"index":i,"triangles":ix.size()/3,"vertices":v.size(),"uv_count":uv.size(),"normal_count":normal.size(),"color_count":color.size(),"tangent_count":tangent.size(),"radius":radius,"bad_triangles":bad,"alpha_scissor":material.transparency,"albedo_px":[material.albedo_texture.get_width(),material.albedo_texture.get_height()],"normal_px":[material.normal_texture.get_width(),material.normal_texture.get_height()],"roughness_channel":material.roughness_texture_channel,"ao_channel":material.ao_texture_channel})
		var aabb=m.get_aabb()
		rec["aabb"]={"min":[aabb.position.x,aabb.position.y,aabb.position.z],"size":[aabb.size.x,aabb.size.y,aabb.size.z]}
		records.append(rec)
	var f=FileAccess.open("res://native-result.json",FileAccess.WRITE)
	f.store_string(JSON.stringify({"status":"HEADLESS IMPORT ONLY, native visual/alpha/wind/performance HOLD","mesh_records":records},"\t"));f.close()
	print("Distant Coastal Trees R1: exact 2 nodes, PBR and alpha scissor, normals UV tangents and geometry verified.")
	root.free();quit(0)
