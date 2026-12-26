extends SceneTree
const Cover=preload("res://ground_cover.gd")
const Art=preload("res://tests/tidewatch_art_r3_cover.gd")
const R2=preload("res://tests/tidewatch_combined_r2_cover.gd")
const Reach=preload("res://reach_art.gd")
const Land=preload("res://eldryth_land.gd")
const Sim=preload("res://trial_sim.gd")
var checks:=0
var failures:=0
func _initialize():run.call_deferred()
func ck(ok:bool,label_:String):
 checks+=1
 if not ok:
  failures+=1
  if failures<=12:push_error(label_)
func tris(m:Mesh)->int:
 var a=m.surface_get_arrays(0)
 var ids=a[Mesh.ARRAY_INDEX]
 return int(ids.size()/3) if ids!=null and not ids.is_empty() else int(a[Mesh.ARRAY_VERTEX].size()/3)
func budget(host:Node)->Dictionary:
 var count:=0;var groups:=0;var triangles:=0;var far_groups:=0;var far_instances:=0
 for k in host.patches:
  var patch:Node3D=host.patches[k]
  for child:MultiMeshInstance3D in patch.get_children():
   var mm:=child.multimesh
   count+=mm.instance_count;groups+=1;triangles+=mm.instance_count*tris(mm.mesh)
   if patch.get_meta("coastal_far",false):far_groups+=1;far_instances+=mm.instance_count
 return {"instances":count,"groups":groups,"triangles":triangles,"far_groups":far_groups,"far_instances":far_instances}
func compare(a:Node,b:Node):
 ck(a.patches.size()==b.patches.size(),"identical patch count")
 for k in a.patches:
  ck(b.patches.has(k),"same patch coordinates")
  var ap:Node3D=a.patches[k];var bp:Node3D=b.patches[k]
  ck(ap.position==bp.position and ap.get_meta("coastal_far",false)==bp.get_meta("coastal_far",false),"same tier and patch placement")
  ck(ap.get_child_count()==bp.get_child_count(),"same group count")
  for i in range(ap.get_child_count()):
   var ac:=ap.get_child(i) as MultiMeshInstance3D;var bc:=bp.get_child(i) as MultiMeshInstance3D
   ck(ac.multimesh.mesh==bc.multimesh.mesh or (not Cover.coastal_patch(k) and tris(ac.multimesh.mesh)==tris(bc.multimesh.mesh)),"same exact geometry resource in coast, equal unchanged procedural tris outside")
   ck(ac.multimesh.instance_count==bc.multimesh.instance_count and ac.multimesh.use_colors==bc.multimesh.use_colors,"same group layout")
   ck(ac.cast_shadow==bc.cast_shadow and ac.visibility_range_end==bc.visibility_range_end and ac.visibility_range_end_margin==bc.visibility_range_end_margin,"same shadow draw range")
   if Cover.coastal_patch(k):
    var kind:int=ac.get_meta("coastal_kind")
    ck(kind==bc.get_meta("coastal_kind"),"same group kind")
    ck((ac.material_override==null and bc.material_override==null) if kind==2 else (ac.material_override==a.plant_mat and bc.material_override==b.plant_mat),"same rock or plant override")
func fallback(host:Node,base:Node,at:Vector3,modern:bool):
 var h:=func(p:Vector3):return Reach.cover_height(p,modern)
 host.set_crossings(modern,h);base.set_crossings(modern,h)
 host.follow(at,true);base.follow(at,true)
 ck(host.coastal_near.is_empty() and host.coastal_far.is_empty(),"fallback stays wholly R2")
 ck(host.coastal_lod_attempted,"lookup memoized")
 ck(budget(host).triangles==budget(base).triangles and budget(host).groups==budget(base).groups and budget(host).instances==budget(base).instances,"fallback exact R2 potential triangle and group totals")
 for k in host.patches:
  var a:Node3D=host.patches[k];var b:Node3D=base.patches[k]
  ck(a.get_child_count()==b.get_child_count(),"fallback same groups")
  ck(not a.get_meta("coastal_far",false),"fallback cannot switch")
  for i in range(a.get_child_count()):
   var ac:=a.get_child(i) as MultiMeshInstance3D
   var bc:=b.get_child(i) as MultiMeshInstance3D
   ck(ac.multimesh.instance_count==bc.multimesh.instance_count and tris(ac.multimesh.mesh)==tris(bc.multimesh.mesh),"fallback original geometry and counts")
   ck((ac.material_override==host.stone_mat and bc.material_override==base.stone_mat) or (ac.material_override==host.plant_mat and bc.material_override==base.plant_mat),"fallback original materials")
func run():
 if not OS.get_environment("XDG_DATA_HOME").contains("cover-r3-stream-qa-"):quit(3);return
 var a:=Cover.new();var b:=Art.new();var old:=R2.new()
 root.add_child(a);root.add_child(b);root.add_child(old)
 a.ensure_coastal_lod();b.ensure_meshes();b.ensure_coastal_lod()
 ck(a.coastal_near.size()==3 and a.coastal_far.size()==3,"valid all-four kit and retained R2 dependencies")
 if a.coastal_near.size()!=3:quit(2);return
 var id_before:int=a.coastal_near[2].get_instance_id()
 a.ensure_coastal_lod("user://does-not-exist.tscn")
 ck(a.coastal_near[2].get_instance_id()==id_before,"one immutable resolution")
 # Missing file, incomplete packed scene and invalid transformed mount all
 # retain original R2, rather than changing only a subset when streaming.
 var partial:=Node3D.new();var item:=MeshInstance3D.new();item.name="Tidewatch_Oatgrass_R3_Far";item.mesh=a.coastal_far[0]
 partial.add_child(item);item.owner=partial
 var pack:=PackedScene.new();ck(pack.pack(partial)==OK,"pack incomplete negative fixture");partial.free()
 var path:="user://cover-r3-partial.tscn";ck(ResourceSaver.save(pack,path)==OK,"save isolated partial")
 var displaced:=Node3D.new()
 var names:=["Tidewatch_Oatgrass_R3_Far","Tidewatch_SeaHeather_R3_Far","Tidewatch_Limestone_Shale_R3_Near","Tidewatch_Limestone_Shale_R3_Far"]
 var meshes_=[a.coastal_far[0],a.coastal_far[1],a.coastal_near[2],a.coastal_far[2]]
 for i in range(names.size()):
  var n:=MeshInstance3D.new();n.name=names[i];n.mesh=meshes_[i];displaced.add_child(n);n.owner=displaced
  if i==0:n.position.x=.1
 var pack2:=PackedScene.new();ck(pack2.pack(displaced)==OK,"pack displaced negative fixture");displaced.free()
 var path2:="user://cover-r3-displaced.tscn";ck(ResourceSaver.save(pack2,path2)==OK,"save isolated displaced")
 for bad in ["user://cover-r3-missing.tscn",path,path2]:
  var fail:=Cover.new();root.add_child(fail)
  fail.ensure_coastal_lod(bad)
  ck(fail.coastal_near.is_empty() and fail.coastal_far.is_empty(),"invalid kit rejected atomically")
  fail.ensure_coastal_lod()
  ck(fail.coastal_near.is_empty(),"no mixed tier retry")
  fallback(fail,old,Land.START,true)
  fail.queue_free();await process_frame
 var results=[]
 for modern in [false,true]:
  var h:=func(p:Vector3):return Reach.cover_height(p,modern)
  a.set_crossings(modern,h);b.set_crossings(modern,h);old.set_crossings(modern,h)
  var anchors=[Land.START,Vector3(135,0,-36),Vector3(150,0,-20),Vector3(165,0,0),Land.SITES[0],Vector3(204,0,2),Land.SITES[0]+Sim.Story.GUIDE]
  for at:Vector3 in anchors:
   a.follow(at,true);b.follow(at,true);old.follow(at,true);await process_frame
   ck(a.patches.size()==25 and a.get_child_count()==25,"25 active cells")
   compare(a,b)
   var sample:=budget(a);var prior:=budget(old);var art:=budget(b)
   ck(sample==art,"equal total counts and potential triangles to original Art patch")
   ck(sample.instances==prior.instances and sample.groups==prior.groups and sample.triangles<=prior.triangles,"R2 placements retained and no increased potential triangle count")
   ck(a.update_coastal_lod(at)==0,"stationary camera repeats no mesh writes")
   results.append({"modern":modern,"anchor":[at.x,at.z],"R2":prior,"R3":sample})
  # Fresh distant tier is assigned before insertion into the stream; no
  # unnecessary near->far swap is needed at the initial camera location.
  var k:=Cover.key_at(Land.START)
  var far_pos:=Vector3(k.x*Cover.CELL-21.,0,(k.y+.5)*Cover.CELL)
  a.follow(Vector3(-1200,0,-1800),true);await process_frame
  var stale:Array=a.patches.values()
  a.follow(Land.START,false)
  ck(a.patches.size()==2,"ordinary budget two cells after return")
  for n:Node3D in stale:ck(not n.visible,"evicted patches hidden before deferred deletion")
  await process_frame
  ck(a.get_child_count()==2,"evicted children freed")
  a.follow(Land.START,true);await process_frame
  ck(a.get_child_count()==25,"bounded restored full stream")
  var direct:=a.make_patch(k,Cover.choose_far(k,far_pos,false))
  ck(direct.get_meta("coastal_far",false),"initial far tier assigned during creation")
  for n:MultiMeshInstance3D in direct.get_children():
   ck(n.multimesh.mesh==a.coastal_far[int(n.get_meta("coastal_kind"))],"no intermediate near mesh assignment")
  direct.queue_free();await process_frame
  var patch:Node3D=a.patches[k];var n_count:=patch.get_child_count()
  ck(not patch.get_meta("coastal_far",false),"same arrival center initially near")
  var swapped:=a.update_coastal_lod(far_pos)
  ck(swapped>=n_count and patch.get_meta("coastal_far",false),"existing site transitions far")
  var same:=a.update_coastal_lod(far_pos)
  ck(same==0,"unchanged camera zero rewrites")
  a.update_coastal_lod(far_pos+Vector3(5,0,0))
  ck(patch.get_meta("coastal_far",false),"hysteresis holds far in band")
  a.update_coastal_lod(far_pos+Vector3(8,0,0))
  ck(not patch.get_meta("coastal_far",true),"return near tier at close threshold")
 var report={"checks":checks,"failures":failures,"anchors":results,"gpu_instance_buffer_verified":false,"actual_graphics":false}
 var file:=FileAccess.open("../engineering-streaming.json",FileAccess.WRITE)
 file.store_string(JSON.stringify(report,"  "));file.close()
 print("Cover R3 streaming: ",checks-failures,"/",checks," checks; ",results.size()," anchor/mode budgets. Native GPU buffer and rendering not verified.")
 a.queue_free();b.queue_free();old.queue_free();await process_frame
 quit(2 if failures else 0)
