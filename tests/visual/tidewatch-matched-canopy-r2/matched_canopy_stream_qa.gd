extends SceneTree
const Reach=preload("res://reach_stream_trace.gd")
const Trial=preload("res://matched_canopy_stream_trial.gd")
const PATH="res://Tidewatch-Matched-Coastal-Canopy-R2.glb"
const OLD="res://Tidewatch-Distant-Coastal-Trees-R1.glb"
var checks:=0
var errors:Array=[]
var samples:Array=[]
var worst_tri:=0
var min_tri:=999999
func ck(ok:bool,label:String):
 checks+=1
 if not ok and errors.size()<100:errors.append(label)
func _initialize():
 if "--isolated-matched-canopy" not in OS.get_cmdline_user_args():quit(2);return
 call_deferred("run")
func inspect(trial:Node3D,label:String)->Dictionary:
 var expected:Dictionary={}
 for i in trial.groups.size():
  var g:Dictionary=trial.groups[i]
  var key:String=g.variant+"_"+Trial.TIERS[trial.tiers[i]]
  expected[g.old_id]={"key":key,"transform":g.transform,"tint":g.tint}
 var seen:Dictionary={}
 var counts:Array=[0,0,0]
 var triangles:=0
 var submissions:=0
 for key in trial.tier_mm:
  var rows:Array=trial.tier_trace[key]
  var mm:MultiMesh=trial.tier_mm[key]
  ck(rows.size()<=mm.instance_count,label+" capacity "+key)
  if not rows.is_empty():submissions+=2
  counts[Trial.TIERS.find(key.substr(2))]+=rows.size()
  for row:Dictionary in rows:
   ck(expected.has(row.id) and !seen.has(row.id),label+" one identity")
   if not expected.has(row.id):continue
   seen[row.id]=true
   ck(expected[row.id].key==key,label+" selected tier")
   ck(expected[row.id].transform==row.transform,label+" exact root/basis")
   ck(expected[row.id].tint==row.color,label+" exact tint")
   triangles+=Trial.TRIANGLES[key]
 ck(seen.size()==23 and counts[0]+counts[1]+counts[2]==23,label+" all groups once")
 ck(triangles>=20262 and triangles<=33258,label+" geometry budget")
 worst_tri=maxi(worst_tri,triangles)
 min_tri=mini(min_tri,triangles)
 return {"tier_counts":counts,"triangles":triangles,"potential_surface_submissions":submissions}
func run():
 var result={"status":"ISOLATED CPU native import/whole-family write intent, not GPU readback or production mount"}
 var p:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://Tidewatch-Distant-Coastal-Trees-R1-Context-QA.json"))
 var placements:Array=p.placement
 Reach.vegetation()
 var sources:Array=Reach.cached_scatter
 var source_rows:Array=Reach.test_scatter_rows
 var original_counts:Array=sources.map(func(mm):return mm.instance_count)
 var before_rows=Reach.test_scatter_rows.duplicate(true)
 var macro_before=Reach.cached_tree_plan.duplicate(true)
 ck(macro_before.roots.size()==32,"original macro roots")
 var trial:=Trial.new()
 root.add_child(trial)
 var invalid=placements.duplicate(true);invalid[0].old_exact_rows[0].p[0]+=1.
 ck(!trial.prepare(sources,source_rows,invalid,PATH,Vector3.ZERO) and trial.get_child_count()==0,"bad source row rejects atomically")
 ck(!trial.prepare(sources,source_rows,placements,OLD,Vector3.ZERO) and trial.get_child_count()==0,"partial/legacy family rejects atomically")
 ck(!trial.prepare(sources,source_rows,placements,"res://absent.glb",Vector3.ZERO) and trial.get_child_count()==0,"missing family rejects atomically")
 ck(!trial.prepare(sources,source_rows,placements,PATH,Vector3(INF,0,0)) and trial.get_child_count()==0,"invalid initial camera rejects atomically")
 var dup=placements.duplicate(true);dup[1]=dup[0]
 ck(!trial.prepare(sources,source_rows,dup,PATH,Vector3.ZERO) and trial.get_child_count()==0,"duplicate group rejects atomically")
 var partial=placements.duplicate(true);partial.pop_back()
 ck(!trial.prepare(sources,source_rows,partial,PATH,Vector3.ZERO) and trial.get_child_count()==0,"partial group scope rejects atomically")
 var cold=Trial.v3(p.cameras[0].eye)
 ck(trial.prepare(sources,source_rows,placements,PATH,cold),"exact 23 group cold init")
 if trial.groups.size()!=23:
  result.checks=checks;result.failures=errors
  FileAccess.open(OS.get_cmdline_user_args()[-1],FileAccess.WRITE).store_string(JSON.stringify(result,"\t"));quit(1);return
 ck(trial.get_child_count()==8,"two old unselected and six matched batches only")
 var clear:=INF
 var capacities={}
 for key in trial.tier_mm:
  capacities[key]=trial.tier_mm[key].instance_count
 for g:Dictionary in trial.groups:
  ck(g.old_id!=81,"partial 81 excluded")
  clear=minf(clear,g.allowed_radius-g.swept_radius)
  ck(g.swept_radius<g.allowed_radius,"all-tier sweep safe")
  for tier in Trial.TIERS:
   var key:String=g.variant+"_"+tier
   var m:Mesh=trial.tier_mm[key].mesh
   var box:AABB=trial.bounds_by_key[key]
   var pad:float=Trial.MAX_WIND_XZ*maxf(g.scale.x,g.scale.z)
   ck(box.grow(.0001).has_point(g.transform*Trial.CENTER),"close reveal center inside bound")
   for si in m.get_surface_count():
    for v:Vector3 in m.surface_get_arrays(si)[Mesh.ARRAY_VERTEX]:
     var pt:Vector3=g.transform*v
     ck(box.grow(.0001).has_point(pt+Vector3(pad,0,pad)) and box.grow(.0001).has_point(pt-Vector3(pad,0,pad)),"every vertex and wind pad")
 for k in [0,1]:
  var j:=0
  for i in sources[k].instance_count:
   if trial.selected_indices[k].has(i):continue
   ck(trial.unselected_trace[k][j].transform==source_rows[k][i].transform,"unselected transform")
   ck(trial.unselected_trace[k][j].color==source_rows[k][i].color,"unselected color")
   j+=1
  ck(j==trial.unselected[k].instance_count,"unselected count")
 result.cold=inspect(trial,"cold")
 for i in trial.groups.size():
  var d:float=trial.groups[i].root.distance_to(cold)
  ck(trial.tiers[i]==(0 if d<36 else (1 if d<64 else 2)),"cold thresholds")
 var camera_records=[]
 for c in p.cameras:
  # Cold camera counts also calculated from exact placement, separate from hysteresis.
  trial.update_for_camera(Trial.v3(c.eye))
  camera_records.append({"name":c.name,"from_previous_camera":inspect(trial,"exact camera"),"cold_tiers":trial.groups.map(func(g):var d:float=g.root.distance_to(Trial.v3(c.eye));return 0 if d<36 else (1 if d<64 else 2))})
 # Each exact root (all slopes) swept from eight directions, from distant to
 # close and back. Large jumps must not leave stale tier or intermediate rows.
 var path=[[180.,2],[120.,2],[75.,2],[64.,2],[60.1,2],[59.9,1],[36.,1],[32.1,1],[31.9,0],[12.,0],[0.,0],[36.,0],[39.9,0],[40.1,1],[64.,1],[67.9,1],[68.1,2],[180.,2],[0.,0],[180.,2]]
 var changed_count:=0
 for i in trial.groups.size():
  var g:Dictionary=trial.groups[i]
  for yaw in 8:
   var a:=TAU*yaw/8.
   var d:=Vector3(cos(a),0,sin(a))
   for step in path:
    var point:Vector3=g.root+d*step[0]
    var before:Array=trial.tiers.duplicate()
    var u:int=trial.updates
    var changed:bool=trial.update_for_camera(point)
    ck(trial.tiers[i]==step[1],"target hysteresis "+str(i)+"/"+str(yaw)+"/"+str(step[0]))
    ck(changed==(before!=trial.tiers) and trial.updates==u+(1 if changed else 0),"write only when changed")
    if changed:changed_count+=1
    var obs=inspect(trial,"path")
    samples.append({"target":g.old_id,"yaw":yaw,"distance":step[0],"tier":trial.tiers[i],"tiers":obs.tier_counts,"triangles":obs.triangles,"changed":changed})
    var upd:int=trial.updates
    ck(!trial.update_for_camera(point) and trial.updates==upd,"stationary camera no rebuild")
 # Exact threshold behavior independently checked; floating trig samples use
 # .1m margins to avoid representational ambiguity.
 for row in [[0,40.,1],[1,32.,0],[1,68.,2],[2,60.,1],[0,68.,2],[2,32.,0]]:
  ck(Trial.select_tier(row[0],row[1])==row[2],"inclusive exact threshold")
 var u:int=trial.updates;var prior:Array=trial.tiers.duplicate()
 ck(!trial.update_for_camera(Vector3(NAN,0,0)) and trial.updates==u and trial.tiers==prior,"invalid update retained")
 ck(source_rows==before_rows and Reach.cached_tree_plan==macro_before and sources.map(func(mm):return mm.instance_count)==original_counts,"source cache and macro plan unchanged")
 # Deliberate all-far cost verification, no assertion that all-near is realizable.
 trial.update_for_camera(Vector3(9999,0,9999))
 var far=inspect(trial,"all far")
 ck(far.tier_counts==[0,0,23] and far.triangles==20262,"all far exact cost")
 result.merge({"checks":checks,"failures":errors,"source_counts":original_counts,"selected_counts":[trial.selected_indices[0].size(),trial.selected_indices[1].size()],"macro_roots":macro_before.roots.size(),"capacities":capacities,"min_clearance":clear,"wind_radial_local":Trial.MAX_WIND_XZ,"samples":samples.size(),"changed_samples":changed_count,"updates":trial.updates,"rows_touched":trial.rows_touched,"observed_triangles":[min_tri,worst_tri],"all_far":far,"camera_records":camera_records})
 var path_out:=OS.get_cmdline_user_args()[-1]
 FileAccess.open(path_out,FileAccess.WRITE).store_string(JSON.stringify(result,"\t"))
 FileAccess.open(path_out+".samples.json",FileAccess.WRITE).store_string(JSON.stringify(samples))
 print("MATCHED CANOPY ",checks-errors.size(),"/",checks," checks; ",samples.size()," camera samples; failures ",errors)
 trial.free();quit(0 if errors.is_empty() else 1)
