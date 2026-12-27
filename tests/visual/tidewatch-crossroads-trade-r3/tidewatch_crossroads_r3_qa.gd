extends SceneTree
const Reach=preload("res://reach_art.gd")
const BaseReach=preload("res://tests/crossroads_baseline_reach.gd")
const Cover=preload("res://ground_cover.gd")
const BaseCover=preload("res://tests/crossroads_baseline_cover.gd")
const Game=preload("res://game.gd")
const Land=preload("res://eldryth_land.gd")
var failures:Array=[]
var checks:=0
var models:Dictionary={}
func _initialize():run.call_deferred()
func check(test:bool,msg:String):
 checks+=1
 if not test:failures.append(msg)
func xyz(v:Vector3)->Array:return [v.x,v.y,v.z]
func xy(v:Vector2)->Array:return [v.x,v.y]
func rgba(v:Color)->Array:return [v.r,v.g,v.b,v.a]
func digest(v:Variant)->String:
 var hash_=HashingContext.new();hash_.start(HashingContext.HASH_SHA256);hash_.update(var_to_bytes(v));return hash_.finish().hex_encode()
func material(m:Material)->Dictionary:
 if m is StandardMaterial3D:
  return {"color":rgba(m.albedo_color),"roughness":m.roughness,"vertex_color":m.vertex_color_use_as_albedo,"albedo":m.albedo_texture.resource_path if m.albedo_texture else "","normal":m.normal_texture.resource_path if m.normal_texture else "","roughness_map":m.roughness_texture.resource_path if m.roughness_texture else ""}
 return {"color":[1.,1.,1.,1.],"roughness":.9}
func shape(m:Mesh)->String:
 var id:=str(m.get_instance_id())
 if models.has(id):return id
 var a:=m.surface_get_arrays(0);var vs:PackedVector3Array=a[Mesh.ARRAY_VERTEX];var ix:Variant=a[Mesh.ARRAY_INDEX]
 var cols:Variant=a[Mesh.ARRAY_COLOR];var uv:Variant=a[Mesh.ARRAY_TEX_UV];var nm:Variant=a[Mesh.ARRAY_NORMAL]
 models[id]={"vertices":Array(vs).map(xyz),"indices":Array(ix) if ix!=null and ix.size()>0 else range(vs.size()),"colors":Array(cols).map(rgba) if cols!=null else [],"uv":Array(uv).map(xy) if uv!=null else [],"normals":Array(nm).map(xyz) if nm!=null else [],"material":material(m.surface_get_material(0))}
 return id
func triangles(m:Mesh)->int:
 var a:=m.surface_get_arrays(0);var ix:Variant=a[Mesh.ARRAY_INDEX]
 return (ix.size() if ix!=null and ix.size()>0 else a[Mesh.ARRAY_VERTEX].size())/3
func rows(k:Vector2i,n:Node3D,source:Array,observe:Vector3)->Dictionary:
 var out:Array=[];var cost:=0;var count:=0;var groups:=0;var kinds:Dictionary={}
 for child:MultiMeshInstance3D in n.get_children():
  check(child.multimesh!=null,"missing multimesh")
  var mm:=child.multimesh
  var kind:int=child.get_meta("coastal_kind",-1)
  if kind<0:
   # Shape resource is selected using the same original mesh arrays as make_patch.
   var owner=n.get_parent()
   kind=owner.meshes.find(mm.mesh)
  check(kind>=0 and kind<=2,"unidentified group "+str(k))
  var list:=source.filter(func(site):return site[1]==kind)
  check(mm.instance_count>=list.size(),"baseline lost "+str(k))
  var id:=shape(mm.mesh);cost+=triangles(mm.mesh)*mm.instance_count;count+=mm.instance_count;groups+=1;kinds[kind]=mm.instance_count
  # Headless MultiMesh get_instance_transform gives identity on this machine.
  # Reconstruct with exact deterministic source placement rows, never claim buffer readback.
  for site in list:
   if Vector2(site[0].x,site[0].z).distance_to(Vector2(observe.x,observe.z))>69.:continue
   var tint:Color=site[4].lerp(Color.WHITE,.78) if child.has_meta("coastal_kind") else site[4]
   out.append({"p":xyz(site[0]),"kind":kind,"scale":site[2],"angle":site[3],"color":rgba(tint),"mesh":id})
 return {"count":count,"cost":cost,"groups":groups,"rows":out,"kinds":kinds}
func run():
 var args:=OS.get_cmdline_user_args()
 if not "--isolated-local-qa" in args or not OS.get_user_data_dir().contains("crossroads-qa"):quit(3);return
 var w:=Node3D.new();root.add_child(w)
 var g:=Game.new();g.world=w
 BaseReach.ground(g,true)
 var b:MeshInstance3D=w.get_node("BasinGround")
 var bmesh=b.mesh
 var bm:ShaderMaterial=b.material_override
 var baseline_shader=bm.shader.resource_path
 w.remove_child(b);b.queue_free()
 Reach.ground(g,true)
 var c:MeshInstance3D=w.get_node("BasinGround")
 var cm:ShaderMaterial=c.material_override
 var candidate_shader=cm.shader.resource_path
 check(candidate_shader==Reach.TIDEWATCH_CROSSROADS_SHADER,"candidate shader not loaded")
 var arr_b:=bmesh.surface_get_arrays(0);var arr_c:=c.mesh.surface_get_arrays(0)
 var geom_hash:=digest(arr_b)
 check(geom_hash==digest(arr_c),"geometry changed")
 var mat_keys:Array=[]
 for prefix in ["paving","trail","meadow"]:
  for suffix in ["albedo","normal","roughness"]:
   var key:String=prefix+"_"+suffix
   var a:Texture2D=bm.get_shader_parameter(key);var z:Texture2D=cm.get_shader_parameter(key)
   check(a!=null and z==a,"material binding mismatch "+key)
   mat_keys.append({"uniform":key,"path":z.resource_path if z!=null else "","size":[z.get_width(),z.get_height()] if z!=null else []})
 w.remove_child(c);c.queue_free()
 Reach.ground(g,true,Reach.TIDEWATCH_STREET_DIR,Reach.TIDEWATCH_EAST_SHADER,"res://absent-crossroads-shader.gdshader")
 var f:MeshInstance3D=w.get_node("BasinGround")
 var fallback_shader:String=f.material_override.shader.resource_path
 check(fallback_shader==baseline_shader,"missing candidate shader fallback")
 w.remove_child(f);f.queue_free()
 Reach.ground(g,true,"res://absent-street/")
 var f2:MeshInstance3D=w.get_node("BasinGround")
 check(f2.material_override.shader.resource_path=="res://tidewatch_surface_r2/Tidewatch-Surface-R2.gdshader","incomplete Street fallback")
 w.remove_child(f2);f2.queue_free()
 Reach.ground(g,false)
 var legacy:MeshInstance3D=w.get_node("BasinGround")
 check(legacy.material_override.shader.resource_path==Reach.TIDEWATCH_EAST_SHADER,"legacy shader changed")
 w.remove_child(legacy);legacy.queue_free()
 # Crop actual native source mesh vertices and exact topology, no resampling.
 var ground_v:Array=[];var ground_i:Array=[];var remap:Dictionary={}
 var vs:PackedVector3Array=arr_c[Mesh.ARRAY_VERTEX];var col:PackedColorArray=arr_c[Mesh.ARRAY_COLOR];var uv2_:PackedVector2Array=arr_c[Mesh.ARRAY_TEX_UV2];var normals:PackedVector3Array=arr_c[Mesh.ARRAY_NORMAL]
 for i in vs.size():
  var p:=vs[i]
  if p.x< -26 or p.x>258 or p.z< -58 or p.z>100:continue
  remap[i]=ground_v.size()
  ground_v.append({"p":xyz(p),"color":rgba(col[i]),"road":uv2_[i].x,"normal":xyz(normals[i])})
 var ix:PackedInt32Array=arr_c[Mesh.ARRAY_INDEX]
 for i in range(0,ix.size(),3):
  if remap.has(ix[i]) and remap.has(ix[i+1]) and remap.has(ix[i+2]):ground_i.append([remap[ix[i]],remap[ix[i+1]],remap[ix[i+2]]])
 check(ground_i.size()>0,"empty crop")
 var eyes=[
 ["shared_east_exit",Vector3(7.86328125,5.2164454460144,22.4423828125),Vector3(18.3993339538574,1.51644575595856,22.9239692687988)],
 ["shared_route_quarter",Vector3(37.83984375,7.1269645690918,22.75244140625),Vector3(48.1724166870117,3.42696475982666,20.6361255645752)],
 ["shared_route_mid",Vector3(94.666015625,8.53915786743164,20.3447265625),Vector3(105.210487365723,4.8391580581665,20.5876140594482)],
 ["shared_route_three_quarter",Vector3(151.927734375,5.19999980926514,24.7255859375),Vector3(162.434783935547,1.5,23.8053855895996)],
 ["shared_route_approach",Vector3(184.669921875,5.19999980926514,29.51416015625),Vector3(187.123352050781,1.5,39.7720756530762)],
 ["authored_road_crest",Vector3(82,1.59664106369019,17),Vector3(134,1.5,24)],
 ["authored_road_turn",Vector3(134,2.0866391658783,24),Vector3(188,2,24)],
 ["authored_crossroads",Vector3(188,1.79999995231628,24),Vector3(188,2,46)]]
 var old:=BaseCover.new();w.add_child(old)
 var now:=Cover.new();w.add_child(now)
 var height:Callable=func(p:Vector3):return Reach.cover_height(p,true)
 old.set_crossings(true,height);now.set_crossings(true,height)
 var camera_records:Array=[]
 var all_cells:Dictionary={}
 var unique_roots:Dictionary={}
 for row in eyes:
  var eye:Vector3=row[1]
  old.follow(eye,true);now.follow(eye,true)
  check(old.patches.size()==25 and now.patches.size()==25,"stream cap")
  var data={"name":row[0],"eye":xyz(eye),"focus":xyz(row[2]),"fov":64,"far":220,"baseline":[],"candidate":[],"counts":[0,0],"groups":[0,0],"triangles":[0,0]}
  for k:Vector2i in old.patches:
   check(now.patches.has(k),"cell loss")
   var orig:Array=BaseCover.sites(k,height,true)
   var retained:Array=Cover.sites(k,height,true)
   check(orig==retained,"original placement changed "+str(k))
   check(BaseCover.east_shoulder(k,height,true)==Cover.east_shoulder(k,height,true),"original east scatter changed")
   var orig_full:=orig.duplicate()
   if BaseCover.east_patch(k) and not old.coastal_near.is_empty():
    for site in BaseCover.east_shoulder(k,height,true):
     var clear:=true
     for prior in orig_full:
      if (site[0] as Vector3).distance_squared_to(prior[0])<.64:clear=false;break
     if clear:orig_full.append(site)
   var full:=orig_full.duplicate()
   var turn:Array=Cover.turn_sites(k,height,true)
   check(turn==Cover.turn_sites(k,height,true),"non deterministic turn")
   check(Cover.turn_sites(k,height,false).is_empty(),"legacy added roots")
   if now.patches[k].has_meta("coastal_far"):
    for site in turn:
     var q:Vector3=site[0];var flat:=Vector3(q.x,0,q.z)
     check(not Cover.protected(flat,true,true),"protected new root "+str(q))
     check(Cover.east_distance(Vector2(q.x,q.z))>=8.8 and Cover.east_distance(Vector2(q.x,q.z))<=23.,"new turn band")
     check(Land.Wild.Trails.nearest(flat,26.,true)>=8.8,"new root too near trail")
     check(absf(q.y-height.call(q)+.045)<.0002,"root height")
     for prior in full:check(q.distance_squared_to(prior[0])>=.81,"new root overlaps prior")
     full.append(site)
     unique_roots[str(q)]=q
   var bs:=rows(k,old.patches[k],orig_full,eye);var cs:=rows(k,now.patches[k],full,eye)
   check(bs.count==orig_full.size() and cs.count==full.size(),"actual native group count mismatch "+str(k))
   if turn.is_empty():check(bs.count==cs.count and bs.cost==cs.cost,"off-scope changed "+str(k))
   check(cs.groups<=3 and bs.groups<=3,"group budget")
   all_cells[str(k)]={"cell":[k.x,k.y],"baseline":orig_full.size(),"candidate":full.size(),"additions":full.size()-orig_full.size(),"east":Cover.east_patch(k)}
   data.baseline.append_array(bs.rows);data.candidate.append_array(cs.rows)
   data.counts[0]+=bs.count;data.counts[1]+=cs.count;data.groups[0]+=bs.groups;data.groups[1]+=cs.groups;data.triangles[0]+=bs.cost;data.triangles[1]+=cs.cost
  camera_records.append(data)
  print(row[0]," native counts ",data.counts," potential triangles ",data.triangles," groups ",data.groups)
 var rr:=unique_roots.values()
 for i in rr.size():
  var q:Vector3=rr[i]
  for j in range(i+1,rr.size()):check(q.distance_squared_to(rr[j])>=.81,"cross-cell new root overlap")
 print("Unique new roots: ",rr.size())
 # Guard a partial kit on an east-only cell. It must remain the original
 # generic placement/count with no partial R2 upgrade or new shoulder roots.
 var absent:=Cover.new();w.add_child(absent);absent.set_crossings(true,height)
 absent.ensure_coastal_lod("res://absent-east-cover-kit.glb")
 var east_only:=Vector2i(2,0)
 check(Cover.east_patch(east_only) and not BaseCover.coastal_patch(east_only),"fallback test cell not east-only")
 var ab:=absent.make_patch(east_only,false)
 var orig_abs:=BaseCover.sites(east_only,height,true)
 var abcount:=0
 for child:MultiMeshInstance3D in ab.get_children():
  check(not child.has_meta("coastal_kind"),"partial east cover enabled")
  abcount+=child.multimesh.instance_count
 check(abcount==orig_abs.size(),"fallback added/removed roots")
 for cell in all_cells.values():
  var k:=Vector2i(cell.cell[0],cell.cell[1])
  var lh:Callable=func(p:Vector3):return Reach.cover_height(p,false)
  check(BaseCover.sites(k,lh,false)==Cover.sites(k,lh,false),"legacy baseline placements changed "+str(k))
 # Headless native large vegetation scatter is identical, and may be visible;
 # sample source arrays separately instead of pretending GPU transforms read back.
 var result={"checks":checks,"unique_new_roots":rr.map(xyz),"failures":failures,"status":"HEADLESS_TECHNICAL_ONLY","geometry_sha256":geom_hash,"ground_native_vertices":vs.size(),"ground_native_indices":ix.size(),"crop_vertices":ground_v.size(),"crop_triangles":ground_i.size(),"baseline_shader":baseline_shader,"candidate_shader":candidate_shader,"fallback_shader":fallback_shader,"bindings":mat_keys,"cells":all_cells.values(),"cameras":camera_records.map(func(d):return {"name":d.name,"eye":d.eye,"focus":d.focus,"counts":d.counts,"groups":d.groups,"triangles":d.triangles}),"R3_near_mesh_count":now.coastal_near.size(),"R3_far_mesh_count":now.coastal_far.size()}
 var file:=FileAccess.open("user://crossroads-native-qa.json",FileAccess.WRITE);file.store_string(JSON.stringify(result,"  "));file.close()
 file=FileAccess.open("user://crossroads-context.json",FileAccess.WRITE);file.store_string(JSON.stringify({"ground":ground_v,"triangles":ground_i,"meshes":models,"cameras":camera_records,"status":"ACTUAL_NATIVE_GEOMETRY_AND_DETERMINISTIC_SCATTER_ROWS_NOT_FRAMEBUFFER"}));file.close()
 print("Checks ",checks," failures ",failures.size()," ",failures.slice(0,20))
 w.free();g.world=null;g.free();quit(0 if failures.is_empty() else 1)
