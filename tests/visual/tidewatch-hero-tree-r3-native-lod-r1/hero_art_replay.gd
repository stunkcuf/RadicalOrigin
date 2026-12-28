extends SceneTree
# Exact GLB editor import and isolated source envelope only, not graphics/performance.
var failures:Array=[]
var count:=0
func ck(ok:bool,label:String)->void:
	count+=1
	if not ok:failures.append(label)
func _initialize()->void:
	call_deferred("run")
func xyz(p:Vector3)->Array:
	return [p.x,p.y,p.z]
func vec(a:Array)->Vector3:
	return Vector3(a[0],a[1],a[2])
func image_pin(t:Texture2D)->Dictionary:
	if t==null:return {}
	var im=t.get_image()
	if im==null:return {}
	if im.is_compressed():im.decompress()
	var h=HashingContext.new();h.start(HashingContext.HASH_SHA256);h.update(im.get_data())
	return {"width":im.get_width(),"height":im.get_height(),"format":im.get_format(),"pixels_sha256":h.finish().hex_encode()}
func mat_pin(m:StandardMaterial3D)->Dictionary:
	return {"albedo":image_pin(m.albedo_texture),"normal":image_pin(m.normal_texture),"roughness":image_pin(m.roughness_texture),"ao":image_pin(m.ao_texture),"metallic":m.metallic,"cull":m.cull_mode,"transparency":m.transparency,"vertex_color":m.vertex_color_use_as_albedo,"roughness_channel":m.roughness_texture_channel,"ao_channel":m.ao_texture_channel}
func run()->void:
	var old=(load("res://tidewatch_macro_trees_r2/Tidewatch_Coastal_Trees_R2.glb") as PackedScene).instantiate()
	var candidate=(load("res://tidewatch_macro_trees_r3/Tidewatch-Approach-Hero-Trees-R3.glb") as PackedScene).instantiate()
	var budget=JSON.parse_string(FileAccess.get_file_as_string("res://hero-scope-budget.json"))
	var records:Array=[];var mesh_by_name:Dictionary={}
	ck(candidate.get_child_count()==4,"exactly four candidate children")
	for variant in ["A","B"]:
		for tier in ["Near","Mid"]:
			var name_="HeroTree_"+variant+"_"+tier
			var n=candidate.find_child(name_,true,false) as MeshInstance3D
			var old_n=old.find_child("CoastalTree_"+variant+"_"+tier,true,false) as MeshInstance3D
			ck(n!=null and old_n!=null,name_+" exact nodes")
			if n==null or old_n==null:continue
			ck(n.transform.is_equal_approx(Transform3D.IDENTITY),name_+" identity metre pivot")
			var m=n.mesh;mesh_by_name[name_]=m
			ck(m.get_surface_count()==2,name_+" two surfaces")
			var radius:=0.;var triangles:=0;var surfaces:Array=[]
			for i in range(m.get_surface_count()):
				var a=m.surface_get_arrays(i);var oa=old_n.mesh.surface_get_arrays(i)
				var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX];var ix:PackedInt32Array=a[Mesh.ARRAY_INDEX]
				var uv:PackedVector2Array=a[Mesh.ARRAY_TEX_UV];var normal:PackedVector3Array=a[Mesh.ARRAY_NORMAL]
				var col:PackedColorArray=a[Mesh.ARRAY_COLOR];var tangent:PackedFloat32Array=a[Mesh.ARRAY_TANGENT]
				ck(v.size()>0 and ix.size()%3==0 and ix.size()==oa[Mesh.ARRAY_INDEX].size(),name_+" unchanged surface triangle count "+str(i))
				ck(uv.size()==v.size() and normal.size()==v.size() and col.size()==v.size() and tangent.size()==v.size()*4,name_+" UV/normals/tangents/tint "+str(i))
				var bad:=0;var bad_uv:=0
				for q in v:radius=maxf(radius,Vector2(q.x,q.z).length())
				for j in range(0,ix.size(),3):
					var v0=v[ix[j]];var v1=v[ix[j+1]];var v2=v[ix[j+2]]
					var u0=uv[ix[j]];var u1=uv[ix[j+1]];var u2=uv[ix[j+2]]
					if (v1-v0).cross(v2-v0).length()<1e-9:bad+=1
					if absf((u1-u0).cross(u2-u0))<1e-10:bad_uv+=1
				ck(bad==0 and bad_uv==0,name_+" zero degenerate triangles/UV "+str(i))
				var mp=mat_pin(m.surface_get_material(i) as StandardMaterial3D)
				var op=mat_pin(old_n.mesh.surface_get_material(i) as StandardMaterial3D)
				ck(mp==op and mp.albedo.size()>0 and mp.normal.size()>0 and mp.roughness.size()>0 and mp.ao.size()>0 and mp.metallic==0,name_+" exact original imported PBR pixels and state "+str(i))
				triangles+=ix.size()/3
				surfaces.append({"triangles":ix.size()/3,"vertices":v.size(),"degenerate":bad,"bad_uv":bad_uv,"material_same_as_R2":mp==op,"material":mp})
			ck(triangles==(16472 if tier=="Near" else 6200),name_+" hard triangle cap")
			var limit=3.75861525535583 if variant=="A" else 4.83149337768555
			ck(radius<=limit+.00001,name_+" original local radial envelope")
			var box=m.get_aabb()
			records.append({"name":name_,"triangles":triangles,"local_radius":radius,"bounds_min":xyz(box.position),"bounds_max":xyz(box.end),"surfaces":surfaces})
	var roots:Array=[]
	for r in budget.roots:
		var exact_cell:Dictionary={}
		for c in budget.original_cells:
			if c.hero_ids.has(r.id):exact_cell=c
		ck(not exact_cell.is_empty(),"root cell exact "+str(r.id))
		var tr:=Transform3D(Basis(Vector3.UP,r.yaw).scaled_local(Vector3.ONE*r.scale),vec(r.position))
		var cell_box:=AABB(vec(exact_cell.custom_bounds_min),vec(exact_cell.custom_bounds_max)-vec(exact_cell.custom_bounds_min))
		for tier in ["Near","Mid"]:
			var n="HeroTree_"+str(r.variant)+"_"+tier
			var m:Mesh=mesh_by_name[n];var box:AABB=tr*m.get_aabb()
			# Full near/mid transformed bounds plus exact 0.16m wind allowance; original cell bounds + .25.
			var margin:=.16*float(r.scale)
			var grown:=box.grow(margin)
			var same_cell=cell_box.encloses(grown)
			ck(same_cell,"root "+str(r.id)+" "+tier+" cell custom bounds with wind")
			var radius:=0.
			for s in range(m.get_surface_count()):
				for p in m.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:radius=maxf(radius,Vector2(p.x,p.z).length())
			var clearance=float(r.route_distance)-(radius+.16)*float(r.scale)
			ck(clearance>=float(r.prior_canopy_clearance)-.00001,"root "+str(r.id)+" "+tier+" original clearance")
			roots.append({"id":r.id,"tier":tier,"exact_transform_source":r,"cell":exact_cell.cell,"cell_center":exact_cell.center,"clearance":clearance,"original_clearance":r.prior_canopy_clearance,"cell_bounds_with_wind_ok":same_cell,"candidate_grown_min":xyz(grown.position),"candidate_grown_max":xyz(grown.end)})
	var f=FileAccess.open("res://hero-art-replay.json",FileAccess.WRITE)
	f.store_string(JSON.stringify({"status":"HEADLESS ONLY; runtime wind/collision/renderer/performance not tested","checks":count,"failures":failures,"mesh_records":records,"root_envelope":roots}, "  "));f.close()
	print("Checks ",count," failures ",failures)
	old.free();candidate.free();quit(0 if failures.is_empty() else 1)
