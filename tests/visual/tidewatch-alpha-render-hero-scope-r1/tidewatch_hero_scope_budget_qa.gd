extends SceneTree
## Diagnostic only. Original source macro tree planner, actual mounted
## MultiMesh cell metadata and LOD selection; no new hero geometry or mount
## to a player scene, no graphics/performance claim.
const Reach=preload("res://reach_art.gd")
const Macro=preload("res://tidewatch_macro_tree_art.gd")
const Detail=preload("res://ground_detail_preferences.gd")
const IDS=[13,2,1,18,26]
const TIERS=["Near","Mid","Far"]
var checks:=0
var failures:Array=[]
func ck(v:bool,label:String):
 checks+=1
 if not v:failures.append(label)
func vec(a:Array)->Vector3:return Vector3(float(a[0]),float(a[1]),float(a[2]))
func xyz(v:Vector3)->Array:return [v.x,v.y,v.z]
func tri(mesh:Mesh)->int:
 var count:=0
 for i in mesh.get_surface_count():
  var a:=mesh.surface_get_arrays(i)
  count+=a[Mesh.ARRAY_INDEX].size()/3 if a[Mesh.ARRAY_INDEX]!=null else a[Mesh.ARRAY_VERTEX].size()/3
 return count
func _initialize():call_deferred("run")
func run():
 var args:=OS.get_cmdline_user_args()
 if args.size()!=2:quit(2);return
 var art=JSON.parse_string(FileAccess.get_file_as_string(args[0]))
 var context=JSON.parse_string(FileAccess.get_file_as_string("res://Tidewatch-Distant-Coastal-Trees-R1-Context-QA.json"))
 var ranked:Dictionary={}
 for row in art.roots_ranked:ranked[int(row.root_index)]=row
 Reach.vegetation()
 var plan:Dictionary=Reach.cached_tree_plan
 ck(plan.roots.size()==32 and ranked.size()==32,"32 original macro roots")
 if plan.roots.size()!=32:quit(2);return
 var selected:Dictionary={}
 for id in IDS:selected[id]=true
 var roots=[]
 var root_id:Dictionary={}
 var geometry={}
 for variant in ["A","B"]:
  var rows=[]
  for i in 3:
   var mesh:Mesh=plan.kit[variant][i];var box:=mesh.get_aabb();var radius:=0.
   for surf in mesh.get_surface_count():
    for v in mesh.surface_get_arrays(surf)[Mesh.ARRAY_VERTEX]:radius=maxf(radius,Vector2(v.x,v.z).length())
   rows.append({"tier":TIERS[i],"triangles":tri(mesh),"radius":radius,"bounds_min":xyz(box.position),"bounds_max":xyz(box.end)})
  geometry[variant]=rows
 for i in plan.roots.size():
  var a:Dictionary=plan.roots[i];var b:Dictionary=ranked[i]
  ck(a.root.distance_to(vec(b.root))<.0001 and absf(a.scale-float(b.scale))<.000001 and absf(a.angle-float(b.angle))<.000001 and a.variant==b.variant,"exact ordered source root/scale/yaw "+str(i))
  ck(absf(a.canopy_clearance-float(b.canopy_clearance))<.00001 and a.canopy_clearance>=Macro.ROAD_CANOPY_CLEARANCE,"original clearance "+str(i))
  root_id[a.root]=i
  if selected.has(i):roots.append({"id":i,"variant":a.variant,"position":xyz(a.root),"scale":a.scale,"yaw":a.angle,"prior_canopy_clearance":a.canopy_clearance,"route_distance":a.route_distance,"source_height_error":a.height_error,"max_existing_local_radius_all_tiers":(a.route_distance-a.canopy_clearance)/a.scale-.16})
 var node:=Macro.new()
 root.add_child(node)
 node.mount(plan)
 var groups=[]
 var total:=0
 var mixed:=0
 for ci in node.cells.size():
  var cell:Dictionary=node.cells[ci]
  var ids:Array=[]
  var heroes:Array=[]
  var regular:Array=[]
  for a in cell.items:
   var id:int=root_id[a.root];ids.append(id)
   if selected.has(id):heroes.append(id)
   else:regular.append(id)
  total+=ids.size()
  if not heroes.is_empty() and not regular.is_empty():mixed+=1
  ck(cell.mm.instance_count==ids.size(),"native cell rows "+str(ci))
  groups.append({"cell":ci,"center":xyz(cell.center),"root_ids":ids,"hero_ids":heroes,"remaining_ids":regular,"variant":cell.items[0].variant,"custom_bounds_min":xyz(cell.custom_bounds.position),"custom_bounds_max":xyz(cell.custom_bounds.end)})
 ck(total==32,"32 mounted original cell instances")
 var profiles=[]
 for quality in [0,1,2]:
  node.detail_profile=quality
  for camera in context.cameras:
   # Reset all cells to original mount Far state before real update. Preserve
   # the exact source hysteresis/cell centre rather than per-root distance.
   for cell in node.cells:
    cell.lod=2;cell.mm.mesh=cell.meshes[2]
   var cam=vec(camera.eye);node.update_for_camera(cam)
   var n:=[0,0,0]
   var hero:=[0,0,0]
   var original_tri:=0
   var hero_tri:=0
   var split_surface_upper:=0
   var root_tiers:Dictionary={}
   for ci in node.cells.size():
    var cell:Dictionary=node.cells[ci]
    var lod:int=cell.lod
    var gp:Dictionary=groups[ci]
    n[lod]+=int(cell.rows)
    hero[lod]+=gp.hero_ids.size()
    var t:=tri(cell.mm.mesh)
    original_tri+=t*int(cell.rows)
    # Current Far untouched; only Near/Mid revision scope. Extra surface
    # submission upper bound if hero and ordinary rows share a cell, and
    # both visuals have separate batches. Not measured draw calls.
    hero_tri+=t*gp.hero_ids.size()
    if lod<2 and not gp.hero_ids.is_empty() and not gp.remaining_ids.is_empty():split_surface_upper+=2
    for id in gp.root_ids:root_tiers[str(id)]=TIERS[lod]
   ck(n[0]+n[1]+n[2]==32 and hero[0]+hero[1]+hero[2]==5,"all root identities "+str(camera.name))
   profiles.append({"quality":Detail.LABELS[quality],"camera":camera.name,"root_tiers":root_tiers,"all_counts":n,"hero_counts":hero,"original_macro_pre_cull_triangles":original_tri,"original_hero_pre_cull_triangles":hero_tri,"max_extra_surface_submissions_for_near_mid_split":split_surface_upper})
 node.queue_free()
 var result={"status":"ISOLATED exact original native macro planner, MultiMesh cell resource metadata and LOD selection. No new hero meshes, actual GPU draw or scene mount.","checks":checks,"failed":failures,"roots":roots,"original_geometry":geometry,"original_cells":groups,"groups_total":groups.size(),"mixed_hero_cells":mixed,"profiles":profiles}
 FileAccess.open(args[1],FileAccess.WRITE).store_string(JSON.stringify(result,"\t"))
 print("Hero scope native ",checks-failures.size(),"/",checks," original cells ",groups.size()," mixed ",mixed)
 quit(0 if failures.is_empty() else 1)
