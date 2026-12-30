extends SceneTree
const Sim=preload("res://trial_sim.gd")
const Reach=preload("res://reach_art.gd")
const Land=Sim.Land
const Waymarks=preload("res://trail_waymarks.gd")
func _initialize():call_deferred("run")
func point(a:Array)->Vector3:return Vector3(float(a[0]),float(a[1]),float(a[2]))
func test_point(p:Vector3)->Dictionary:
 var q=Vector3(p.x,0,p.z)
 var ground=Reach.height_at(q)
 return {"p":[p.x,p.y,p.z],"terrain_y":ground,"ground_mesh_y":Reach.cover_height(q),"nearest_site":Land.nearest(q),"camp_near":Sim.Camps.nearby(p,22.),"field_clear_exclusion":Sim.FieldJobs.clear(p,6.),"waymark_exclusion":Waymarks.clear(p),"trail_distance":Land.Wild.Trails.nearest(p,10.),"trail_required":Land.Wild.Trails.WIDTH+1.5}
func run():
 var source=OS.get_environment("QA_PLAN")
 var plan=JSON.parse_string(FileAccess.get_file_as_string(source))
 var results=[]
 for row in plan.rows:
  var box=row.proposed_bounds
  var low=point(box[0]);var high=point(box[1])
  var n=Vector2i(ceili((high.x-low.x)/.5),ceili((high.z-low.z)/.5))
  var blocked=0;var worst=0.;var trail_min=INF;var restricted=0;var points=0;var bad=[]
  for i in range(n.x+1):
   for j in range(n.y+1):
    var q=Vector3(lerpf(low.x,high.x,float(i)/n.x),0,lerpf(low.z,high.z,float(j)/n.y))
    var d=test_point(q);points+=1
    trail_min=minf(trail_min,d.trail_distance)
    if d.camp_near>=0 or d.field_clear_exclusion or d.waymark_exclusion or d.trail_distance<=d.trail_required:restricted+=1;if bad.size()<3:bad.append(d)
    for h in range(8):
     var delta=Vector3(cos(h*TAU/8.),0,sin(h*TAU/8.))*.15
     var got=Sim.static_walk(q,delta,"outpost",.55)
     var error=(got-q-delta).length()
     if error>.01:blocked+=1
     worst=maxf(worst,error)
  var src=test_point(point(row.donor_root))
  var dest=test_point(point(row.destination))
  results.append({"group":row.group,"src":src,"dest":dest,"samples":points,"static_8dir_blocked":blocked,"max_step_error_m":worst,"exclusion_samples":restricted,"min_trail_distance":trail_min,"examples":bad})
 var f=FileAccess.open(OS.get_environment("QA_SHOTS")+"/clearance.json",FileAccess.WRITE)
 f.store_string(JSON.stringify({"scope":"stock native geometry and indicated source scatter filter only; all direction samples are static, not input or free traversal","rows":results}, "  "));f.close()
 print("R12 CLEARANCE ",JSON.stringify(results))
 quit(0)
