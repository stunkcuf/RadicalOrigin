extends SceneTree
## Engineering placement study only. Samples native authored geography and exact
## prior foliage rows; emits candidate sockets for Art, never creates an asset,
## alters terrain, installs colliders or modifies world/saved state.
const Reach=preload("res://reach_art.gd")
const Probe=preload("res://tests/macro_tree_candidate_probe.gd")
const Cover=preload("res://ground_cover.gd")
const Land=preload("res://eldryth_land.gd")
const Paths=preload("res://wilderness_paths.gd")
const RADIUS:=1.25 # planning envelope only, not a new collision radius
var checks:=0
var failures:=0
func ck(ok:bool, text:String):
 checks+=1
 if not ok:failures+=1;push_error(text)
func xyz(v:Vector3)->Array:return [v.x,v.y,v.z]
func _initialize():run.call_deferred()
func flat(p:Vector3)->Vector2:return Vector2(p.x,p.z)
func dist_box(q:Vector2,b:AABB)->float:
 return q.distance_to(q.clamp(flat(b.position),flat(b.end)))
func run():
 var args:=OS.get_cmdline_user_args()
 if not "--isolated-local-qa" in args or not OS.get_user_data_dir().contains("landmark-plan-qa-") or args.size()<2:
  quit(3);return
 Probe.vegetation()
 ck(Probe.cached_tree_plan.roots.size()==32,"exact 32 original roots")
 ck(Probe.exact_rows[0].size()==875 and Probe.exact_rows[1].size()==2622 and Probe.exact_rows[2].size()==35,"exact retained scatter rows")
 var bounds:Array[AABB]=[]
 for k in range(3):
  var box:AABB=Probe.cached_scatter[k].mesh.get_aabb()
  for row in Probe.exact_rows[k]:
   var a:AABB=row[0]*box
   if a.end.x>=95 and a.position.x<=220 and a.end.z>=-20 and a.position.z<=55:
    bounds.append(a)
 var macro:Array=[]
 for item in Probe.cached_tree_plan.roots:
  var swept_radius:float=item.route_distance-item.canopy_clearance
  macro.append([flat(item.root),swept_radius])
 var cover_points:Array[Vector2]=[]
 for x in range(3,10):
  for z in range(-1,3):
   for site in Cover.sites(Vector2i(x,z),Reach.cover_height,true):
    cover_points.append(flat(site[0]))
 var candidates:Array=[]
 var rejects:Dictionary={"road":0,"protected":0,"grade":0,"macro":0,"scatter":0}
 var sampled:=0
 for x in range(100,217,2):
  for z in range(-12,49,2):
   var p:=Vector3(x,0,z)
   # Later turn / crossings: focus near existing bend and crossroads, not
   # random props scattered through the world.
   if minf(flat(p).distance_to(Vector2(134,24)),flat(p).distance_to(Vector2(188,24)))>32.:continue
   sampled+=1
   var path:=Paths.nearest(p,32.,true)
   if path<8.+RADIUS or path>23.:rejects.road+=1;continue
   var h:=Reach.cover_height(p,true)
   var low:=h
   var high:=h
   var blocked:=Cover.protected(p,true,true)
   for i in range(16):
    var v:=Vector2.RIGHT.rotated(TAU*i/16.)*RADIUS
    var q:=p+Vector3(v.x,0,v.y)
    var y:=Reach.cover_height(q,true)
    low=minf(low,y);high=maxf(high,y)
    if Cover.protected(q,true,true) or Paths.nearest(q,32.,true)<8.:blocked=true
   if blocked:rejects.protected+=1;continue
   if low<-.02 or high-low>.32:rejects.grade+=1;continue
   var macro_gap:=999.
   for row in macro:macro_gap=minf(macro_gap,flat(p).distance_to(row[0])-row[1])
   if macro_gap<RADIUS+.5:rejects.macro+=1;continue
   var old_gap:=999.
   for box in bounds:old_gap=minf(old_gap,dist_box(flat(p),box))
   if old_gap<RADIUS+.5:rejects.scatter+=1;continue
   var cover_gap:=999.
   for q in cover_points:cover_gap=minf(cover_gap,flat(p).distance_to(q))
   # Ground cover is not a collider. Report exact nearby rooted detail,
   # never silently omit or move it to fit a hypothetical artwork.
   candidates.append({"root":xyz(p+Vector3.UP*h),"road_axis_m":path,"terrain_span_m":high-low,"macro_canopy_margin_m":macro_gap,"old_scatter_aabb_margin_m":old_gap,"cover_root_margin_m":cover_gap})
 ck(sampled==candidates.size()+int(rejects.road)+int(rejects.protected)+int(rejects.grade)+int(rejects.macro)+int(rejects.scatter),"all sampled points classified")
 for c in candidates:
  ck(c.road_axis_m>=8.+RADIUS and c.terrain_span_m<=.32 and c.macro_canopy_margin_m>=RADIUS+.5 and c.old_scatter_aabb_margin_m>=RADIUS+.5,"all candidate envelopes safe by sampled native source")
 var report:Dictionary={"status":"placement-study only, sampled source constraints not collision or graphical clearance","radius_m":RADIUS,"checks":checks,"failures":failures,"sampled":sampled,"rejected":rejects,"macro_roots":macro.size(),"old_scatter_bounds":bounds.size(),"cover_rows":cover_points.size(),"candidates":candidates}
 var f:=FileAccess.open(args[-1],FileAccess.WRITE)
 f.store_string(JSON.stringify(report,"  "));f.close()
 print("LANDMARK PLACEMENT PLAN ",checks," checks; ",failures," failures; ",sampled," sampled; ",candidates.size()," eligible envelopes; ",rejects)
 quit(0 if failures==0 else 1)
