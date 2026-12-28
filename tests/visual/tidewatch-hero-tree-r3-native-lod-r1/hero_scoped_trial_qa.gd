extends SceneTree
const Reach=preload("res://reach_art.gd")
const Macro=preload("res://tidewatch_macro_tree_art.gd")
const Trial=preload("res://tidewatch_hero_scoped_trial.gd")
const D=preload("res://ground_detail_preferences.gd")
var checks:=0
var failures:Array=[]
func ck(v:bool,label:String):
	checks+=1
	if not v:failures.append(label)
func xyz(v:Vector3)->Array:return [v.x,v.y,v.z]
func vec(a:Array)->Vector3:return Vector3(a[0],a[1],a[2])
func tri(m:Mesh)->int:
	var total:=0
	for s in m.get_surface_count():total+=m.surface_get_arrays(s)[Mesh.ARRAY_INDEX].size()/3
	return total
func _initialize():call_deferred("run")
func make_mesh_dump(m:Mesh)->Array:
	var data:Array=[]
	for s in m.get_surface_count():
		var a=m.surface_get_arrays(s)
		data.append({"vertex":Marshalls.raw_to_base64(a[Mesh.ARRAY_VERTEX].to_byte_array()),"index":Marshalls.raw_to_base64(a[Mesh.ARRAY_INDEX].to_byte_array()),"vertices":a[Mesh.ARRAY_VERTEX].size(),"triangles":a[Mesh.ARRAY_INDEX].size()/3})
	return data
func run():
	var arg:=OS.get_cmdline_user_args()
	if arg.size()!=2:quit(2);return
	var budget=JSON.parse_string(FileAccess.get_file_as_string("res://hero-scope-budget.json"))
	var context=JSON.parse_string(FileAccess.get_file_as_string("res://Tidewatch-Distant-Coastal-Trees-R1-Context-QA.json"))
	Reach.vegetation()
	var plan:Dictionary=Reach.cached_tree_plan
	var original:=Macro.new()
	var trial:=Trial.new()
	root.add_child(original);root.add_child(trial)
	original.mount(plan)
	ck(trial.mount_scoped(plan,budget),"all-or-none scoped mount")
	if not trial.bound:
		print(failures);original.free();trial.free();quit(1);return
	var root_ids:Dictionary={}
	var rows:Array=[]
	for i in plan.roots.size():
		var r:Dictionary=plan.roots[i]
		root_ids[r.root]=i
		rows.append({"id":i,"root":xyz(r.root),"scale":r.scale,"yaw":r.angle,"variant":r.variant,"tint":[r.tint.r,r.tint.g,r.tint.b,r.tint.a],"hero":Trial.HERO_IDS.has(i)})
	var groups:Array=[]
	for ci in original.cells.size():
		var a:Dictionary=original.cells[ci];var b:Dictionary=trial.cells[ci]
		ck(a.center==b.center and a.custom_bounds==b.custom_bounds and a.items==b.items and a.rows==b.rows,"unchanged original row/cell layout "+str(ci))
		ck(a.mm.custom_aabb==b.mm.custom_aabb and a.mm.instance_count==b.mm.instance_count,"unchanged MultiMesh counts and AABB "+str(ci))
		var ids:Array=[]
		for r in a.items:ids.append(root_ids[r.root])
		groups.append({"cell":ci,"ids":ids,"center":xyz(a.center),"custom_min":xyz(a.custom_bounds.position),"custom_max":xyz(a.custom_bounds.end)})
	ck(original.cells.size()==20 and trial.cells.size()==20 and trial.hero_cells.size()==4 and trial.splits.size()==1 and trial.get_child_count()==22,"exact 20 original cells, one two-batch split")
	# A missing prototype or altered reference must keep all original resources.
	for bad in ["missing","misidentified"]:
		var rejected:=Trial.new();root.add_child(rejected)
		var ref:Dictionary=budget.duplicate(true)
		var path:String=Trial.CANDIDATE
		if bad=="missing":path="res://no_hero.glb"
		else:ref.roots[0].position[0]+=1
		ck(not rejected.mount_scoped(plan,ref,path) and not rejected.bound and rejected.splits.is_empty() and rejected.get_child_count()==20,bad+" fails closed")
		for ci in 20:ck(rejected.cells[ci].meshes==original.cells[ci].meshes,bad+" unchanged meshes "+str(ci))
		rejected.free()
	# Original profile path, continuous per-cell inward/outward samples and stationary.
	var steps:Array=[]
	var executed:=0
	for quality in [0,1,2]:
		original.detail_profile=quality;trial.detail_profile=quality
		for ci in trial.hero_cells:
			var center:Vector3=original.cells[ci].center
			for cell in original.cells:cell.lod=2;cell.mm.mesh=cell.meshes[2]
			for cell in trial.cells:cell.lod=2;cell.mm.mesh=cell.meshes[2]
			var distances:Array=[]
			# Sample epsilon on both sides, including hysteresis boundaries; replay twice.
			for threshold in [D.TREE_MID[quality]-3.,D.TREE_NEAR[quality]-3.]:
				for off in [1.25,.75,.25,-.25,-.75,-1.25]:distances.append(threshold+off)
			distances.append(4.)
			for threshold in [D.TREE_NEAR[quality]+3.,D.TREE_MID[quality]+3.]:
				for off in [-1.25,-.75,-.25,.25,.75,1.25]:distances.append(threshold+off)
			distances.append(60.)
			for distance in distances:
				var pos:=center+Vector3(0.8,0.16,0.58).normalized()*float(distance)
				var old_lods:Array=[]
				for cell in original.cells:old_lods.append(cell.lod)
				original.update_for_camera(pos);trial.update_for_camera(pos)
				executed+=1
				var old_tri:=0;var new_tri:=0;var surfaces_old:=0;var surfaces_new:=0
				var mapped:Dictionary={}
				var tiers:Array=[]
				for k in 20:
					var a:Dictionary=original.cells[k];var b:Dictionary=trial.cells[k];var lod:int=a.lod;tiers.append(lod)
					ck(lod==b.lod and a.center==b.center and a.custom_bounds==b.custom_bounds,"LOD center or bounds "+str(executed)+"/"+str(k))
					var old_mesh:Mesh=a.mm.mesh
					old_tri+=tri(old_mesh)*a.rows;surfaces_old+=2
					var active:Array=[]
					if trial.splits.has(k):
						var split:Dictionary=trial.splits[k]
						ck(split.base.visible==(lod==2) and split.hero.visible==(lod<2) and split.ordinary.visible==(lod<2),"mixed no double-draw "+str(executed))
						if lod==2:active.append([split.base,b.items])
						else:
							active.append([split.hero,trial.hero_cells[k].heroes])
							active.append([split.ordinary,trial.hero_cells[k].ordinary])
					else:active.append([trial.get_child(k),b.items])
					for pair in active:
						var inst:MultiMeshInstance3D=pair[0]
						var instance_rows:Array=pair[1]
						var mm:MultiMesh=inst.multimesh
						ck(inst.visible and mm.instance_count==instance_rows.size() and mm.custom_aabb==a.custom_bounds,"active native batch "+str(executed)+"/"+str(k))
						new_tri+=tri(mm.mesh)*mm.instance_count;surfaces_new+=2
						for r in instance_rows:
							var id:int=root_ids[r.root]
							var expected:Mesh=trial.kit[r.variant][lod] if Trial.HERO_IDS.has(id) and lod<2 else a.meshes[lod]
							ck(not mapped.has(id) and mm.mesh==expected,"exact mesh per root "+str(executed)+"/"+str(id))
							mapped[id]=true
				ck(mapped.size()==32 and new_tri==old_tri and surfaces_new-surfaces_old in [0,2],"all identities and same triangle cap "+str(executed))
				steps.append({"profile":quality,"focus_cell":ci,"distance":distance,"eye":xyz(pos),"tiers":tiers,"old_tiers":old_lods,"triangles":old_tri,"extra_submissions_upper":surfaces_new-surfaces_old})
				original.update_for_camera(pos);trial.update_for_camera(pos)
				for k in 20:ck(original.cells[k].lod==tiers[k] and trial.cells[k].lod==tiers[k],"stationary same LOD "+str(executed)+"/"+str(k))
	# Exact source camera presets all three profiles.
	for q in [0,1,2]:
		original.detail_profile=q;trial.detail_profile=q
		for cam in context.cameras:
			for cell in original.cells:cell.lod=2;cell.mm.mesh=cell.meshes[2]
			for cell in trial.cells:cell.lod=2;cell.mm.mesh=cell.meshes[2]
			original.update_for_camera(vec(cam.eye));trial.update_for_camera(vec(cam.eye))
			for k in 20:ck(original.cells[k].lod==trial.cells[k].lod,"source camera "+str(cam.name)+"/"+str(q)+"/"+str(k))
	var dumps:Dictionary={}
	for v in ["A","B"]:
		for lod in 3:
			dumps["R2_"+v+"_"+str(lod)]=make_mesh_dump(plan.kit[v][lod])
			if lod<2:dumps["R3_"+v+"_"+str(lod)]=make_mesh_dump(trial.kit[v][lod])
	var f=FileAccess.open(arg[1],FileAccess.WRITE)
	f.store_string(JSON.stringify({"meshes":dumps,"rows":rows,"groups":groups,"steps":steps}))
	f.close()
	f=FileAccess.open(arg[0],FileAccess.WRITE)
	f.store_string(JSON.stringify({"status":"isolated headless scoped MultiMesh resource QA; dummy renderer cannot attest real draw or native GPU","checks":checks,"failures":failures,"steps":executed,"original_cells":20,"split_cells":1,"roots":32,"hero_root_ids":Trial.HERO_IDS,"steps_detail":steps}, "\t"))
	f.close()
	print("Scoped native trial ",checks-failures.size(),"/",checks,"; frames ",executed," failures ",failures.slice(0,10))
	original.free();trial.free();quit(0 if failures.is_empty() else 1)
