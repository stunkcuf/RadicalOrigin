extends SceneTree
const Reach=preload("res://reach_stream_trace.gd")
const Trial=preload("res://refuge_stream_trial.gd")
const Tide=preload("res://tidewatch_sites.gd")
const Sites=preload("res://settlement_sites.gd")
const Stream=preload("res://tidewatch_art.gd")
const Sim=preload("res://trial_sim.gd")
const Frontage=preload("res://tidewatch_trade_frontage_art.gd")
const Hearth=preload("res://tidewatch_hearth_art.gd")
var checks:=0
var fails:Array=[]
func ck(ok:bool,label:String)->void:
	checks+=1
	if !ok and fails.size()<100:fails.append(label)
func xyz(v:Vector3)->Array:return [v.x,v.y,v.z]
func serialize_mesh(mesh:Mesh,pose:=Transform3D.IDENTITY)->Array:
	var out:Array=[]
	for si in mesh.get_surface_count():
		var a:=mesh.surface_get_arrays(si)
		var mat:=mesh.surface_get_material(si)
		var verts:Array=[]
		for v:Vector3 in a[Mesh.ARRAY_VERTEX]:verts.append(xyz(pose*v))
		out.append({"surface":si,"material":mat.resource_name if mat!=null else "","vertices":verts,"indices":Array(a[Mesh.ARRAY_INDEX]),"uv":Array(a[Mesh.ARRAY_TEX_UV]).map(func(v):return [v.x,v.y]) if a[Mesh.ARRAY_TEX_UV]!=null else []})
	return out
func visible_model(model:Node3D,exclude:="")->Array:
	var records:Array=[]
	for n:MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		if !n.is_visible_in_tree() or n.name==exclude or n.mesh==null:continue
		for surf:Dictionary in serialize_mesh(n.mesh,model.global_transform.affine_inverse()*n.global_transform):
			surf["node"]=str(n.name)
			records.append(surf)
	return records
func inspect_draw(trial:Node3D,label:String)->Dictionary:
	var nc:Array=[0,0]
	var fc:Dictionary={"A":0,"B":0}
	var tri:=0
	for i in trial.groups.size():
		var g:Dictionary=trial.groups[i]
		if trial.far_modes[i]:
			var mm:MultiMesh=trial.far_mm[g.variant]
			var j:int=fc[g.variant]
			ck(trial.far_trace[g.variant][j].transform.is_equal_approx(g.transform),label+" far transform")
			ck(Trial.color_close(trial.far_trace[g.variant][j].color,g.tint),label+" far tint")
			fc[g.variant]+=1
			tri+=trial.mesh_triangles[g.variant]
		else:
			for k in [0,1]:
				for row:Dictionary in g.rows[k]:
					var mm:MultiMesh=trial.near_mm[k]
					ck(trial.near_trace[k][nc[k]].transform.is_equal_approx(row.transform),label+" near original transform")
					ck(Trial.color_close(trial.near_trace[k][nc[k]].color,row.color),label+" near original tint")
					nc[k]+=1
					tri+=Trial.mesh_tri(mm.mesh)
	for k in [0,1]:ck(trial.near_trace[k].size()==nc[k],label+" near count")
	for v in ["A","B"]:ck(trial.far_trace[v].size()==fc[v],label+" far count")
	ck(nc[0]+fc.A+fc.B==23 and nc[1]==3*nc[0],label+" one whole group, no duplicate or missing")
	return {"near":nc[0],"far":fc.A+fc.B,"triangles":tri,"surface_submissions_upper_bound":(2 if nc[0]>0 else 0)+(2 if fc.A>0 else 0)+(2 if fc.B>0 else 0)}
func _initialize()->void:
	if "--isolated-refuge-stream" not in OS.get_cmdline_user_args():quit(2);return
	call_deferred("run")
func run()->void:
	var result:Dictionary={"status":"ISOLATED GODOT HEADLESS TEST ONLY; NO PRODUCTION MOUNT; source pre-upload and candidate write traces only; dummy MultiMesh readback unavailable; no visual or GPU evidence"}
	var p:Array=JSON.parse_string(FileAccess.get_file_as_string("res://Tidewatch-Distant-Coastal-Trees-R1-Context-QA.json")).placement
	Reach.vegetation()
	var original:Array=Reach.cached_scatter
	result.source_counts=original.map(func(mm):return mm.instance_count)
	result.macro_roots=Reach.cached_tree_plan.roots.size()
	ck(result.macro_roots==32,"exact macro 32 unchanged")
	var trial:=Trial.new()
	root.add_child(trial)
	var bad:=p.duplicate(true)
	bad[0].old_exact_rows[0].p[0]+=1.
	ck(!trial.prepare(original,Reach.test_scatter_rows,bad,"res://Tidewatch-Distant-Coastal-Trees-R1.glb") and trial.get_child_count()==0,"mismatched transform fails atomically")
	ck(!trial.prepare(original,Reach.test_scatter_rows,p,"res://nonexistent.glb") and trial.get_child_count()==0,"missing kit fails atomically")
	ck(trial.prepare(original,Reach.test_scatter_rows,p,"res://Tidewatch-Distant-Coastal-Trees-R1.glb"),"exact 23 whole groups matched")
	if trial.groups.size()!=23:
		result.checks=checks;result.failures=fails
		FileAccess.open(OS.get_cmdline_user_args()[-1],FileAccess.WRITE).store_string(JSON.stringify(result,"\t"))
		quit(1);return
	result.selected_counts=[trial.selected_indices[0].size(),trial.selected_indices[1].size()]
	var idx:=0
	for k in [0,1]:
		var mm:MultiMesh=trial.unselected[k]
		var dst:=0
		for i in original[k].instance_count:
			if trial.selected_indices[k].has(i):continue
			ck(trial.unselected_trace[k][dst].transform==Reach.test_scatter_rows[k][i].transform,"unselected exact transform "+str(k)+":"+str(i))
			ck(trial.unselected_trace[k][dst].color==Reach.test_scatter_rows[k][i].color,"unselected exact color "+str(k)+":"+str(i))
			dst+=1
		ck(dst==mm.instance_count,"unselected count")
	var min_clear:=INF
	for g:Dictionary in trial.groups:
		min_clear=minf(min_clear,g.allowed_radius-g.swept_radius)
		ck(g.allowed_radius>g.swept_radius,"radial wind clearance")
		ck(g.old_id!=81,"partial #81 excluded")
		var candidate:Mesh=trial.far_mm[g.variant].mesh
		var b:AABB=trial.bounds_by_variant[g.variant]
		for s in candidate.get_surface_count():
			for v:Vector3 in candidate.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
				var w:Vector3=g.transform*v
				var pad:=Trial.MAX_WIND_XZ*maxf(g.scale.x,g.scale.z)
				ck(b.grow(.0001).has_point(w+Vector3(pad,0,pad)) and b.grow(.0001).has_point(w-Vector3(pad,0,pad)),"conservative wind bounds")
	result.min_extra_radial_clearance=min_clear
	result.wind_max_vector_local=Trial.MAX_WIND_XZ
	result.initial_draw=inspect_draw(trial,"initial")
	trial.update_for_camera(Vector3(999,2,999))
	result.far_draw=inspect_draw(trial,"all far")
	var update_count:int=trial.updates
	ck(!trial.update_for_camera(Vector3(998,2,998)) and trial.updates==update_count,"unchanged camera sector no rebuild")
	ck(!trial.update_for_camera(Vector3(INF,0,0)) and trial.updates==update_count,"invalid camera retains prior state")
	var d:Array=[]
	var source:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://Tidewatch-Distant-Coastal-Trees-R1-Context-QA.json"))
	for camera in source.cameras:
		trial.update_for_camera(Trial.v3(camera.eye))
		d.append({"name":camera.name,"draw":inspect_draw(trial,"exact camera "+camera.name)})
	# True distance transitions from eight camera directions at every exact root.
	var t0:=Time.get_ticks_usec()
	var paths:=0
	for i in trial.groups.size():
		var g:Dictionary=trial.groups[i]
		for j in 8:
			var a:=TAU*j/8.
			var dir:=Vector3(cos(a),0,sin(a))
			for step in [[75.,true],[64.,true],[59.,false],[64.,false],[69.,true],[64.,true],[0.,false]]:
				trial.update_for_camera(g.root+dir*float(step[0]))
				ck(trial.far_modes[i]==step[1],"hysteresis "+str(i)+":"+str(j)+":"+str(step[0]))
				inspect_draw(trial,"travel")
				paths+=1
	result.transitions={"updates":trial.updates,"rows_touched":trial.rows_touched,"camera_samples":paths,"elapsed_cpu_test_usec":Time.get_ticks_usec()-t0,"exact_cameras":d}
	# Original source and partial macro plan remain unchanged.
	ck(Reach.cached_tree_plan.roots.size()==32 and original[0].instance_count==result.source_counts[0] and original[1].instance_count==result.source_counts[1],"source cache remains unchanged")
	# Workfront: exact original source streaming with the already-integrated R3
	# candidate, in the real target variant 1; test-only attach new role mesh.
	var candidate_scene:=load("res://Tidewatch-Inner-Workfronts-R2.glb") as PackedScene
	var work:=candidate_scene.instantiate()
	var payload:Dictionary={}
	var work_records:Array=[]
	for i in [0,1]:
		var anchor:=Node3D.new()
		root.add_child(anchor)
		var side:=-1 if i==0 else 1
		anchor.position=Tide.SITE+Vector3(side*19,0,39)
		anchor.rotation.y=-side*PI/2.
		var stream:=Stream.mount(anchor,1)
		ck(stream!=null,"exact original trade cottage available")
		if stream==null:anchor.free();continue
		for dist in [0.,65.,71.,67.,63.,340.,260.,0.]:
			stream.stream_at(anchor.position+Vector3(0,0,dist))
			if dist==340.:
				ck(!is_instance_valid(stream.model),"far unload original")
				continue
			ck(is_instance_valid(stream.model),"original stream active")
			if !is_instance_valid(stream.model):continue
			var far:bool=stream.distant
			ck(far==(dist in [71.,67.,260.]),"actual 64/70 stream transition")
			var active:=stream.model.get_node_or_null("TradeFrontageR3") as MeshInstance3D
			ck(active!=null,"R3 actual overlay active at "+str(dist))
			var role:="Mending" if i==0 else "Provisions"
			var name_:="Tidewatch_Workfront_"+role+("_Far" if far else "_Near")
			var piece:=work.find_child(name_,true,false) as MeshInstance3D
			ck(piece!=null,"role LOD exact")
			if piece==null:continue
			var check_key:=role+("_Far" if far else "_Near")
			if !payload.has(check_key):
				var record:Dictionary={"role":role,"far":far,"anchor":xyz(anchor.position),"r3_mounted":active!=null,"role_triangles":Trial.mesh_tri(piece.mesh),"r3_triangles":Trial.mesh_tri(active.mesh) if active!=null else 0,"vertices_inside_collision":0,"vertices_outside_collision":0}
				var verts:=0
				var rect:Rect2=Tide.BOXES[1 if i==0 else 6]
				for si in piece.mesh.get_surface_count():
					for v:Vector3 in piece.mesh.surface_get_arrays(si)[Mesh.ARRAY_VERTEX]:
						var world:=anchor.global_transform*v
						var pt:=Vector2(world.x-Tide.SITE.x,world.z-Tide.SITE.z)
						var contained:=rect.grow(-.25).has_point(pt)
						ck(contained,"workfront inside core")
						if contained:record.vertices_inside_collision+=1
						else:record.vertices_outside_collision+=1
				var r3:=serialize_mesh(active.mesh) if active!=null else []
				# The role is proposed overlay, not actually mounted; check local geometry against
				# exact R3 mesh with a separate triangle-level diagnostic.
				var old_scene:PackedScene=load(Stream.PREFIX+"tidewatch_trade_cottage"+("-far" if far else "")+".glb")
				var old_model:=old_scene.instantiate() as Node3D
				anchor.add_child(old_model)
				if !far:ck(Hearth.replace_sacks(old_model),"actual R2 near sack overlay")
				var old:=visible_model(old_model)
				old_model.free()
				var combined:=visible_model(stream.model)
				payload[check_key]={"workfront":serialize_mesh(piece.mesh),"frontage":r3,"original_without_frontage":old,"original_with_frontage":combined,"anchor":xyz(anchor.position),"rotation_y":anchor.rotation.y}
				work_records.append(record)
		anchor.free()
	work.free()
	result.workfront=work_records
	var tree_payload:Dictionary={"legacy":[serialize_mesh(original[0].mesh),serialize_mesh(original[1].mesh)],"candidate":{"A":serialize_mesh(trial.far_mm.A.mesh),"B":serialize_mesh(trial.far_mm.B.mesh)}}
	FileAccess.open(OS.get_cmdline_user_args()[-1]+".trees.json",FileAccess.WRITE).store_string(JSON.stringify(tree_payload))
	result.checks=checks
	result.failures=fails
	var path:=OS.get_cmdline_user_args()[-1]
	FileAccess.open(path,FileAccess.WRITE).store_string(JSON.stringify(result,"\t"))
	FileAccess.open(path+".meshes.json",FileAccess.WRITE).store_string(JSON.stringify(payload))
	print("REFUGE_STREAM_QA ",checks-fails.size(),"/",checks," failures=",fails)
	trial.free()
	quit(0 if fails.is_empty() else 1)
