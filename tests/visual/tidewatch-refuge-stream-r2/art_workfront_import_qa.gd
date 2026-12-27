extends SceneTree
func _initialize()->void:
	call_deferred("run")
func run()->void:
	var scene=load("res://Tidewatch-Inner-Workfronts-R2.glb") as PackedScene
	if scene==null:push_error("Missing GLB");quit(1);return
	var root=scene.instantiate()
	var records=[]
	var defects=[]
	for key in ["Mending_Near","Mending_Far","Provisions_Near","Provisions_Far"]:
		var n=root.find_child("Tidewatch_Workfront_"+key,true,false)
		assert(n is MeshInstance3D and n.transform.is_equal_approx(Transform3D.IDENTITY))
		var m=n.mesh;var rec={"node":n.name,"surfaces":[],"triangles":0}
		for i in range(m.get_surface_count()):
			var ar=m.surface_get_arrays(i)
			var v=ar[Mesh.ARRAY_VERTEX];var ix=ar[Mesh.ARRAY_INDEX];var uv=ar[Mesh.ARRAY_TEX_UV];var nor=ar[Mesh.ARRAY_NORMAL];var tan=ar[Mesh.ARRAY_TANGENT]
			assert(v.size()>0 and ix.size()>0 and ix.size()%3==0 and uv.size()==v.size() and nor.size()==v.size() and tan.size()==v.size()*4)
			var geom_bad=0;var uv_bad=0
			for j in range(0,ix.size(),3):
				if (v[ix[j+1]]-v[ix[j]]).cross(v[ix[j+2]]-v[ix[j]]).length()<1e-10:geom_bad+=1
				if absf((uv[ix[j+1]]-uv[ix[j]]).cross(uv[ix[j+2]]-uv[ix[j]]))<1e-12:uv_bad+=1
			var mat=m.surface_get_material(i) as StandardMaterial3D
			assert(mat!=null)
			for q in v:
				assert(q.x>=-3.20 and q.x<=3.20 and q.z>=2.44 and q.z<=3.14 and q.y>=0.0 and q.y<=4.3)
			rec.triangles+=ix.size()/3
			rec.surfaces.append({"material":mat.resource_name,"triangles":ix.size()/3,"vertices":v.size(),"geom_bad":geom_bad,"uv_bad":uv_bad,"uv":uv.size(),"normals":nor.size(),"tangents":tan.size(),"has_albedo_map":mat.albedo_texture!=null,"has_normal_map":mat.normal_texture!=null,"has_rough_map":mat.roughness_texture!=null,"metallic":mat.metallic,"AO_map":mat.ao_texture!=null})
			if geom_bad or uv_bad:defects.append([n.name,i,geom_bad,uv_bad])
		var bb=m.get_aabb()
		rec["aabb"]={"min":[bb.position.x,bb.position.y,bb.position.z],"size":[bb.size.x,bb.size.y,bb.size.z]}
		records.append(rec)
	var f=FileAccess.open("res://workfront-r2-native-result.json",FileAccess.WRITE)
	f.store_string(JSON.stringify({"status":"HEADLESS IMPORT ONLY; native graphical/performance HOLD","records":records,"defects":defects},"\t"));f.close()
	print("WORKFRONT imported four meshes; geometry/UV defects=",defects)
	root.free();quit(0 if defects.is_empty() else 1)
