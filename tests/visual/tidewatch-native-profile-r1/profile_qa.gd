extends SceneTree
const Base=preload("res://reach_art.gd")
const Candidate=preload("res://profile_reach.gd")
const BaseTrace=preload("res://reach_rib_trace.gd")
const CandidateTrace=preload("res://profile_trace.gd")
const Delta=preload("res://profile_delta.gd")
const Cover=preload("res://ground_cover.gd")
const Sim=preload("res://trial_sim.gd")
const Land=Sim.Land
const Contracts=preload("res://field_contracts.gd")
const Waymarks=preload("res://trail_waymarks.gd")
var checks:=0
var failures:Dictionary={}
var sample_errors:Array=[]
func ck(ok:bool,kind:String,label:String="")->void:
	checks+=1
	if not ok:
		failures[kind]=int(failures.get(kind,0))+1
		if sample_errors.size()<20:sample_errors.append([kind,label])
func seg(p:Vector3,a:Vector3,b:Vector3)->float:
	return Vector2(p.x,p.z).distance_to(Geometry2D.get_closest_point_to_segment(Vector2(p.x,p.z),Vector2(a.x,a.z),Vector2(b.x,b.z)))
func gap(p:Vector3,points:Array)->float:
	var best:=9999.
	for a:Vector3 in points:best=minf(best,p.distance_to(a))
	return best
func resource_gap(p:Vector3,kind:Script)->float:
	var at:Vector2i=kind.cell(p)
	var best:=9999.
	for i in range(-1,2):
		for j in range(-1,2):
			best=minf(best,p.distance_to(kind.point(at+Vector2i(i,j))))
	return best
func low_sites(k:Vector2i,sample:Callable,modern:bool)->Array:
	var places:=Cover.sites(k,sample,modern)
	for site in Cover.east_shoulder(k,sample,modern):
		if places.all(func(old):return (site[0] as Vector3).distance_squared_to(old[0])>=.64):places.append(site)
	places.append_array(Cover.turn_sites(k,sample,modern))
	return places
func root_key(p:Vector3)->Vector2:return Vector2(p.x,p.z)
func compare_low(a:Array,b:Array,offset:Callable,kind:String)->Dictionary:
	var a_keys:Dictionary={}
	var b_keys:Dictionary={}
	var same:=0
	var y_changed:=0
	var max_reseat:=0.
	# Include all variant metadata; duplicate exact XZ roots are invalid.
	for row in a:
		var k:=root_key(row[0])
		ck(not a_keys.has(k),kind+"_base_duplicate",str(k))
		a_keys[k]=row
	for row in b:
		var k:=root_key(row[0])
		ck(not b_keys.has(k),kind+"_candidate_duplicate",str(k))
		b_keys[k]=row
	ck(a_keys.size()==b_keys.size(),kind+"_count",str([a_keys.size(),b_keys.size()]))
	for k in a_keys:
		ck(b_keys.has(k),kind+"_retained_root",str(k))
		if not b_keys.has(k):continue
		var prev:Array=a_keys[k]
		var next:Array=b_keys[k]
		ck(prev.slice(1)==next.slice(1),kind+"_metadata",str(k))
		var dy:float=next[0].y-prev[0].y
		var expected:float=offset.call(prev[0])
		ck(absf(dy-expected)<.0002,kind+"_vertical_contact",str(k))
		if absf(dy)>.001:y_changed+=1;max_reseat=maxf(max_reseat,dy)
		same+=1
	for k in b_keys:ck(a_keys.has(k),kind+"_no_new_root",str(k))
	return {"before":a.size(),"after":b.size(),"matched":same,"vertical_reseated":y_changed,"max_reseat":max_reseat}
func _initialize()->void:
	if "--isolated-profile-qa" not in OS.get_cmdline_user_args():quit(2);return
	call_deferred("run")
func run()->void:
	var args:=OS.get_cmdline_user_args()
	var f:=FileAccess.open(args[-2],FileAccess.READ)
	var input:Dictionary=JSON.parse_string(f.get_as_text())
	f.close()
	var town:Vector3=Land.SITES[0]
	var quests:Array=[town+Sim.Story.GUIDE,town+Land.Sites.REST,town+Contracts.GIVER_POS]
	for a in Sim.Story.SHARDS+Sim.Story.HOMES:quests.append(town+a)
	for a in Contracts.sites(0):quests.append(town+a.p)
	var foes:Array=Sim.WildEncounters.HOMES+Sim.WildEncounters.PATROL_HOMES+Sim.Champions.HOMES+Sim.HUNTS+Sim.PASSES
	var base_trace:Dictionary=BaseTrace.vegetation()
	var base_mesh:ArrayMesh=Base.generate()
	var base_arrays:Array=base_mesh.surface_get_arrays(0)
	var results:Array=[]
	for recipe in input.shortlist:
		checks=0;failures={};sample_errors=[]
		var center:=Vector2(recipe.center[0],recipe.center[1])
		var radii:=Vector2(recipe.radius_x,recipe.radius_z)
		Delta.configure(center,radii,recipe.height)
		var mins:Dictionary={"road":INF,"arrival":INF,"quest":INF,"foe":INF,"herb":INF,"vein":INF,"escort":INF,"town":INF,"start":INF,"baseline_height":INF}
		var peak:=0.;var maximum_grade:=0.;var baseline_grade:=0.;var max_added_grade:=0.;var height_parity:=0.
		var surface_count:=0
		var max_foot_error:=0.
		for ix in range(floori((center.x-radii.x-4)*4),ceili((center.x+radii.x+4)*4)+1):
			for iz in range(floori((center.y-radii.y-4)*4),ceili((center.y+radii.y+4)*4)+1):
				var p:=Vector3(ix*.25,0,iz*.25)
				var d:=Delta.sample(p)
				var base_y:=Base.cover_height(p)
				var next_y:=Candidate.cover_height(p)
				var actor_error:=absf((Candidate.height_at(p)-next_y)-(Base.height_at(p)-base_y))
				max_foot_error=maxf(max_foot_error,actor_error)
				height_parity=maxf(height_parity,absf(next_y-base_y-d))
				ck(absf(next_y-base_y-d)<.0001 and actor_error<.0001,"same_mesh_actor_delta",str(p))
				ck(absf(Candidate.cover_height(p,false)-Base.cover_height(p,false)-d)<.0001,"legacy_delta",str(p))
				if d<.00001:continue
				surface_count+=1;peak=maxf(peak,d)
				var road:=minf(Land.Wild.Trails.nearest(p,80.,true),Land.Wild.Trails.nearest(p,80.,false))
				var arrival:=seg(p,Land.START,town);var q:=gap(p,quests);var foe:=gap(p,foes)
				var herb:=resource_gap(p,Sim.Herbs);var vein:=resource_gap(p,Sim.Veins)
				var escort:=seg(p,town+Contracts.GIVER_POS,town+Contracts.sites(0)[0].p)
				var tc:=p.distance_to(town);var start:=p.distance_to(Land.START)
				for pair in [["road",road],["arrival",arrival],["quest",q],["foe",foe],["herb",herb],["vein",vein],["escort",escort],["town",tc],["start",start],["baseline_height",base_y-.045]]:
					mins[pair[0]]=minf(mins[pair[0]],pair[1])
				ck(road>=8.25 and arrival>=10. and q>=12. and foe>=12. and herb>=4.5 and vein>=5. and escort>=8. and tc>=48. and start>=14. and base_y-.045>=.35,"protected_clearance",str(p))
				ck(Sim.Camps.nearby(p,22.)<0 and not Sim.FieldJobs.clear(p,7.) and not Waymarks.clear(p,18.,true) and not Waymarks.clear(p,18.,false) and Sim.Landmarks.nearby(p,8.)<0 and not Land.Wild.Capital.clearing(p) and Land.Wild.Bridge.crossing(p)<0,"reserved",str(p))
				# Four diagonal and four cardinals; bounded slopes, no visual cliff.
				for dir_idx in 8:
					var dir:=Vector3(cos(dir_idx*TAU/8),0,sin(dir_idx*TAU/8))
					var to:=p+dir*.25
					var b_grade:=absf(Base.cover_height(to)-base_y)/.25
					var n_grade:=absf(Candidate.cover_height(to)-next_y)/.25
					var add_grade:=absf(Delta.sample(to)-d)/.25
					maximum_grade=maxf(maximum_grade,n_grade);baseline_grade=maxf(baseline_grade,b_grade);max_added_grade=maxf(max_added_grade,add_grade)
					ck(n_grade<=maxf(.78,b_grade+.01) and add_grade<=.5,"grade_cap",str(p))
		var sweep_count:=0
		for i in 8:
			var dir:=Vector3(cos(i*TAU/8),0,sin(i*TAU/8))
			var start:=Vector3(center.x,0,center.y)-dir*(maxf(radii.x,radii.y)+3.)
			var end:=Vector3(center.x,0,center.y)+dir*(maxf(radii.x,radii.y)+3.)
			for radius in [.55,.32]:
				var at:=start
				while at.distance_to(end)>.001:
					var dest:=at.move_toward(end,.5)
					var moved:=Sim.static_walk(at,dest-at,"outpost",radius)
					ck(moved.distance_to(dest)<.001,"authority_walk",str([at,dest,radius]))
					sweep_count+=1
					at=dest
		var trace:Dictionary=CandidateTrace.vegetation()
		var large_counts:Array=[]
		for k in range(3):
			ck(base_trace.batch[k]==trace.batch[k],"large_scatter_unchanged",str(k))
			large_counts.append([base_trace.batch[k].size(),trace.batch[k].size()])
		var br:Array=base_trace.plan.roots;var nr:Array=trace.plan.roots
		ck(br.size()==nr.size(),"macro_count")
		for j in mini(br.size(),nr.size()):
			ck(br[j].root==nr[j].root and br[j].variant==nr[j].variant and br[j].scale==nr[j].scale,"macro_preserved",str(j))
		ck(base_trace.plan.skip==trace.plan.skip,"macro_skip_unchanged")
		var legacy:=compare_low(base_trace.batch[3],trace.batch[3],Delta.sample,"legacy_low_scatter")
		var cover_stats:Array=[]
		for modern in [true,false]:
			var old:Array=[];var revised:Array=[]
			var bs:=func(p):return Base.cover_height(p,modern)
			var ns:=func(p):return Candidate.cover_height(p,modern)
			for i in range(1,12):
				for j in range(-3,6):
					old.append_array(low_sites(Vector2i(i,j),bs,modern))
					revised.append_array(low_sites(Vector2i(i,j),ns,modern))
			cover_stats.append(compare_low(old,revised,Delta.sample,"cover_"+str(modern)))
		# Generate actual current terrain mesh using the trial sample, not a separate visual overlay.
		var mesh:ArrayMesh=Candidate.generate()
		var arrays:Array=mesh.surface_get_arrays(0)
		var bv:PackedVector3Array=base_arrays[Mesh.ARRAY_VERTEX]
		var cv:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		var modified_vertices:=0
		var modified_set:Dictionary={}
		var uv:PackedVector2Array=base_arrays[Mesh.ARRAY_TEX_UV2]
		ck(bv.size()==cv.size() and base_arrays[Mesh.ARRAY_INDEX]==arrays[Mesh.ARRAY_INDEX],"terrain_topology")
		ck(base_arrays[Mesh.ARRAY_TEX_UV]==arrays[Mesh.ARRAY_TEX_UV],"terrain_uv")
		ck(base_arrays[Mesh.ARRAY_TEX_UV2]==arrays[Mesh.ARRAY_TEX_UV2],"terrain_road_weight")
		for j in mini(bv.size(),cv.size()):
			var d:=Delta.vertex(bv[j])
			ck(bv[j].x==cv[j].x and bv[j].z==cv[j].z and absf(cv[j].y-bv[j].y-d)<.0001,"actual_mesh_vertex",str(j))
			if absf(d)>.00001:
				modified_vertices+=1
				modified_set[j]=true
				ck(uv[j].x<.000001,"no_painted_road_vertex",str(bv[j]))
			if base_arrays[Mesh.ARRAY_NORMAL][j].distance_squared_to(arrays[Mesh.ARRAY_NORMAL][j])>1e-12:
				ck(uv[j].x<.000001,"no_painted_road_normal",str(bv[j]))
		var ids:PackedInt32Array=base_arrays[Mesh.ARRAY_INDEX]
		var touched_faces:=0
		for j in range(0,ids.size(),3):
			if modified_set.has(ids[j]) or modified_set.has(ids[j+1]) or modified_set.has(ids[j+2]):
				touched_faces+=1
				ck(uv[ids[j]].x<.000001 and uv[ids[j+1]].x<.000001 and uv[ids[j+2]].x<.000001,"no_painted_road_triangle",str(j))
		results.append({"recipe":recipe,"checks":checks,"failures":failures,"failure_samples":sample_errors,"sampled_affected_points":surface_count,"actual_mesh_modified_vertices":modified_vertices,"actual_mesh_touched_faces":touched_faces,"actual_mesh_total_vertices":bv.size(),"peak_m":peak,"max_grade":maximum_grade,"baseline_max_grade":baseline_grade,"max_added_grade":max_added_grade,"max_mesh_sample_delta_error":height_parity,"max_existing_actor_offset_change":max_foot_error,"min_clearances":mins,"authority_walk_steps":sweep_count,"macro_roots_before_after":[br.size(),nr.size()],"large_scatter_before_after":large_counts,"legacy_low_scatter":legacy,"cover_by_mode":cover_stats})
		print("PROFILE_TRIAL ",center," checks ",checks," failures ",failures," clearance ",mins," grade ",maximum_grade," reseat ",legacy," cover ",cover_stats)
	var out:=FileAccess.open(args[-1],FileAccess.WRITE)
	out.store_string(JSON.stringify({"status":"WIP source-only profile trials. No graphical or live acceptance.","results":results},"  "))
	out.close()
	quit()
