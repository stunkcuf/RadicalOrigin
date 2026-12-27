extends SceneTree
const Old=preload("res://tests/macro_tree_baseline_probe.gd")
const Reach=preload("res://tests/macro_tree_candidate_probe.gd")
const TreeArt=preload("res://tidewatch_macro_tree_art.gd")
var failures:Array=[]
var checks:=0
func _initialize():run.call_deferred()
func expect(pass_:bool,msg:String): 
	checks+=1
	if not pass_:failures.append(msg);push_error(msg)
func xyz(v:Vector3)->Array:return [v.x,v.y,v.z]
func rgba(c:Color)->Array:return [c.r,c.g,c.b,c.a]
func box(a:AABB)->Dictionary:return {"position":xyz(a.position),"size":xyz(a.size)}
func root_record(r:Dictionary)->Dictionary:
	return {"root":xyz(r.root),"scale":r.scale,"source_size":r.source_size,"source_outer":r.source_outer,"variant":r.variant,"angle":r.angle,"source_color":rgba(r.source_color),"tint":rgba(r.tint),"old":r.old.map(xyz),"route_distance":r.route_distance,"canopy_clearance":r.canopy_clearance,"height_error":r.height_error}
func run():
	if not "--isolated-local-qa" in OS.get_cmdline_user_args() or not OS.get_user_data_dir().contains("macro-tree-qa"):
		quit(3);return
	var native_meshes:Array=[]
	for v in ["A","B"]:
		var path:String=TreeArt.DIR+"Tidewatch_Coastal_Trees_R2.glb"
		var p=load(path) as PackedScene
		expect(p!=null,"import "+path)
		if p==null:continue
		var scene=p.instantiate()
		for lod in ["Near","Mid","Far"]:
			var ob:=scene.find_child("CoastalTree_"+v+"_"+lod,true,false) as MeshInstance3D
			expect(ob!=null,"named mesh "+v+lod)
			if ob==null:continue
			expect(ob.transform.is_equal_approx(Transform3D.IDENTITY),"root transform identity")
			var m:=ob.mesh as ArrayMesh
			expect(m!=null and m.get_surface_count()==2,"two PBR surfaces")
			if m==null:continue
			var stats:Array=[]
			for i in range(m.get_surface_count()):
				var a:=m.surface_get_arrays(i)
				var material:=m.surface_get_material(i) as StandardMaterial3D
				var verts:int=a[Mesh.ARRAY_VERTEX].size()
				var index_count:int=a[Mesh.ARRAY_INDEX].size()
				expect(verts>0 and index_count>0 and index_count%3==0,"indexed tris")
				expect(a[Mesh.ARRAY_TEX_UV].size()==verts,"UV all verts")
				expect(a[Mesh.ARRAY_NORMAL].size()==verts,"normals all verts")
				expect(a[Mesh.ARRAY_TANGENT].size()==verts*4,"tangents all verts")
				expect(a[Mesh.ARRAY_COLOR].size()==verts,"colors all verts")
				expect(material!=null,"PBR material")
				if material==null:continue
				var maps:=[material.albedo_texture,material.normal_texture,material.roughness_texture,material.ao_texture]
				expect(maps.all(func(t):return t!=null),"embedded albedo, normal, roughness, AO")
				expect(material.metallic==0.0,"nonmetal bark/leaf")
				stats.append({"vertices":verts,"triangles":index_count/3,"material":material.resource_name,"roughness_channel":material.roughness_texture_channel,"ao_channel":material.ao_texture_channel,"images":maps.map(func(t):return [t.get_width(),t.get_height()] if t!=null else [])})
			native_meshes.append({"name":ob.name,"bounds":box(m.get_aabb()),"surfaces":stats})
		scene.free()
	var start:=Time.get_ticks_msec()
	Old.vegetation()
	var old_ms:=Time.get_ticks_msec()-start
	start=Time.get_ticks_msec()
	Reach.vegetation()
	var candidate_ms:=Time.get_ticks_msec()-start
	var p:Dictionary=Reach.cached_tree_plan
	expect(p.kit.size()==2,"both exact GLBs usable; all-or-nothing guard")
	expect(p.roots.size()>0,"eligible tree groups")
	if p.roots.is_empty():
		print("TREE PLAN EMPTY; native_meshes ",JSON.stringify(native_meshes))
	var skipped:Array=[0,0,0,0]
	var counts:Array=[]
	for k in range(4):
		var before:Array=Old.exact_rows[k]
		var after:Array=Reach.exact_rows[k]
		var j:=0
		for i in range(before.size()):
			var tr:Transform3D=before[i][0]
			if k<2 and p.skip[k].has(tr.origin):
				skipped[k]+=1
				continue
			expect(j<after.size(),"residual count "+str(k))
			if j>=after.size():break
			expect(after[j][0]==tr,"exact residual transform "+str(k)+"/"+str(i))
			expect(after[j][1]==before[i][1],"exact residual tint "+str(k)+"/"+str(i))
			j+=1
		expect(j==after.size(),"residual final "+str(k))
		counts.append({"kind":k,"before":before.size(),"after":after.size()})
	expect(skipped[0]==p.roots.size() and skipped[1]==p.roots.size()*3,"one trunk/three original crowns per exact root")
	expect(skipped[2]==0 and skipped[3]==0,"crystals and grass untouched")
	var seen:Dictionary={}
	for r in p.roots:
		expect(not seen.has(r.root),"unique exact root")
		seen[r.root]=true
		expect(r.old.size()==4,"whole-tree selection")
		expect(r.route_distance>=TreeArt.MIN_DISTANCE and r.route_distance<=TreeArt.MAX_DISTANCE,"route-scoped root")
		expect(r.canopy_clearance>=TreeArt.ROAD_CANOPY_CLEARANCE-.001,"wind-padded canopy radius remains off road center")
		expect(absf(r.height_error)<=.32,"terrain anchor error within limit")
		expect(r.root.is_equal_approx(r.old[0]-Vector3.UP*(2.6 if r.source_outer else 2.0)*r.source_size),"root derives from original trunk")
	var n:=TreeArt.new()
	root.add_child(n)
	n.mount(p)
	var total:=0
	var groups:Array=[]
	for cell in n.cells:
		total+=cell.rows
		var mm:MultiMesh=cell.mm
		n.update_for_camera(cell.center+Vector3(2000,0,0))
		expect(mm.instance_count==cell.rows and cell.lod==2,"far default instance count")
		for row in cell.items:
			var tr:=Transform3D(Basis(Vector3.UP,row.angle).scaled_local(Vector3.ONE*row.scale),row.root)
			for mesh in cell.meshes:
				var b:AABB=tr*mesh.get_aabb()
				expect(cell.custom_bounds.encloses(b),"all LOD bounds in CPU cell AABB")
		n.update_for_camera(cell.center)
		expect(cell.lod==0 and mm.mesh==cell.meshes[0],"near LOD switch")
		n.update_for_camera(cell.center+Vector3(33,0,0))
		expect(cell.lod==1 and mm.mesh==cell.meshes[1],"mid LOD switch")
		n.update_for_camera(cell.center+Vector3(80,0,0))
		expect(cell.lod==2 and mm.mesh==cell.meshes[2],"far LOD switch")
		groups.append({"center":xyz(cell.center),"count":cell.rows,"bounds":box(cell.bounds)})
	expect(total==p.roots.size(),"every original root represented exactly once")
	var report={"checks":checks,"failed":failures,"native_meshes":native_meshes,"scatter_counts":counts,"skipped":skipped,"roots":p.roots.map(root_record),"groups":groups,"old_generation_cpu_ms":old_ms,"candidate_generation_cpu_ms":candidate_ms,
	"visual":"HEADLESS only: exact source CPU rows and explicit bounds; dummy MultiMesh GPU readback unavailable, no GPU frame/actual motion/camera fidelity or frame-rate claim","scope":"exact East Connector R2 cumulative isolated source; not a game branch or release"}
	var f:=FileAccess.open("user://macro-tree-r2-native.json",FileAccess.WRITE)
	f.store_string(JSON.stringify(report,"  "));f.close()
	print("MACRO TREE R2 ",checks-failures.size(),"/",checks," checks; roots ",p.roots.size()," groups ",groups.size()," counts ",counts," warnings ",failures.size())
	quit(0 if failures.is_empty() else 1)
