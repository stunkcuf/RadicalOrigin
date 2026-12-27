extends SceneTree
const G=preload("res://game.gd")
const Reach=preload("res://reach_art.gd")
const Tower=preload("res://tidewatch_art.gd")
const Paths=preload("res://wilderness_paths.gd")
const Sites=preload("res://settlement_sites.gd")
const Marks=preload("res://trail_waymarks.gd")
var count:=0
var failed:=0
var mesh_defs:Dictionary={}
var mesh_ids:Dictionary={}
func ck(ok:bool, msg:String):
 count+=1
 if not ok:
  failed+=1
  push_error(msg)
func v3(v:Vector3)->Array:return [v.x,v.y,v.z]
func v2(v:Vector2)->Array:return [v.x,v.y]
func rgb(c:Color)->Array:return [c.r,c.g,c.b,c.a]
func xf(t:Transform3D)->Dictionary:return {"p":v3(t.origin),"basis":[v3(t.basis.x),v3(t.basis.y),v3(t.basis.z)]}
func _initialize():run.call_deferred()
func mat_data(mat:Material)->Dictionary:
 if mat is StandardMaterial3D:
  var m:=mat as StandardMaterial3D
  return {"color":rgb(m.albedo_color),"metallic":m.metallic,"roughness":m.roughness,"emission":rgb(m.emission) if m.emission_enabled else [0,0,0,1],"emission_energy":m.emission_energy_multiplier,"albedo":m.albedo_texture.resource_path if m.albedo_texture!=null else "","normal":m.normal_texture.resource_path if m.normal_texture!=null else "","rough_map":m.roughness_texture.resource_path if m.roughness_texture!=null else ""}
 return {"color":[.44,.43,.40,1.],"metallic":0.,"roughness":.9,"emission":[0,0,0,1],"emission_energy":0.}
func model_stats(root:Node3D, revised:bool)->Dictionary:
 var box:=AABB()
 var first:=true
 var stats:Dictionary={}
 var sum:=0
 for o:MeshInstance3D in root.find_children("*","MeshInstance3D",true,false):
  var mat:Dictionary={}
  var tri:=0
  var bad:=0
  var baduv:=0
  var tangents:=0
  for si in o.mesh.get_surface_count():
   var a:=o.mesh.surface_get_arrays(si)
   var ver:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
   var uv:PackedVector2Array=a[Mesh.ARRAY_TEX_UV]
   var normals:PackedVector3Array=a[Mesh.ARRAY_NORMAL]
   var ix:PackedInt32Array=a[Mesh.ARRAY_INDEX]
   var tan:PackedFloat32Array=a[Mesh.ARRAY_TANGENT] if a[Mesh.ARRAY_TANGENT]!=null else PackedFloat32Array()
   ck(ver.size()>0 and ix.size()%3==0 and normals.size()==ver.size() and uv.size()==ver.size(),"native attrs "+o.name)
   if revised:ck(tan.size()==ver.size()*4,"native tangents "+o.name)
   tangents+=tan.size()/4
   for v in ver:ck(v.is_finite(),"finite v")
   for u in uv:ck(u.is_finite(),"finite UV")
   for n in normals:ck(n.is_finite() and absf(n.length()-1.)<.025,"finite normal")
   for t in tan:ck(is_finite(t),"finite tangent")
   for i in range(0,ix.size(),3):
    var x:=ix[i];var y:=ix[i+1];var z:=ix[i+2]
    ck(min(x,y,z)>=0 and max(x,y,z)<ver.size(),"in-range idx")
    if min(x,y,z)<0 or max(x,y,z)>=ver.size():continue
    if (ver[y]-ver[x]).cross(ver[z]-ver[x]).length_squared()<1e-18:bad+=1
    if absf((uv[y]-uv[x]).cross(uv[z]-uv[x]))<1e-10:baduv+=1
   tri+=ix.size()/3
   var m:=o.mesh.surface_get_material(si) as StandardMaterial3D
   ck(m!=null,"native PBR "+o.name)
   mat=mat_data(m)
   if revised and not ("Blackened iron" in o.name or "Honey amber glass" in o.name):
    ck(m.albedo_texture!=null and m.normal_enabled and m.normal_texture!=null and m.roughness_texture!=null,"PBR channels "+o.name)
    for t in [m.albedo_texture,m.normal_texture,m.roughness_texture]:
     var im:Image=t.get_image() if t!=null else null
     ck(im!=null and im.get_width()>=(256 if "Far" in o.name else 512) and im.get_height()>=(256 if "Far" in o.name else 512) and im.has_mipmaps(),"texture resolution + mips")
  if revised:ck(bad==0 and baduv==0,"no degenerate geometry or UV triangles "+o.name)
  sum+=tri
  var aabb:=o.transform*o.get_aabb()
  box=aabb if first else box.merge(aabb)
  first=false
  stats[String(o.name)]={"triangles":tri,"bad_geo":bad,"bad_uv":baduv,"tangent_vertices":tangents,"aabb":[v3(aabb.position),v3(aabb.size)],"material":mat}
  ck(o.visibility_range_end==Tower.DRAW_DISTANCE and o.visibility_range_end_margin==12. and o.lod_bias==1.,"original render & engine LOD controls")
 ck(stats.size()==9 and root.find_children("*","CollisionObject3D",true,false).is_empty(),"same surface count, no collisions")
 return {"triangles":sum,"aabb":[v3(box.position),v3(box.size)],"meshes":stats,"key":root.get_meta("review_key")}
func bag(n:MeshInstance3D)->Dictionary:
 var key:=str(n.mesh.get_instance_id())+"-"+str(n.material_override.get_instance_id() if n.material_override!=null else 0)
 if not mesh_ids.has(key):
  key=str(mesh_defs.size())
  mesh_ids[str(n.mesh.get_instance_id())+"-"+str(n.material_override.get_instance_id() if n.material_override!=null else 0)]=key
  var arr:Array=[]
  for si in n.mesh.get_surface_count():
   var a:=n.mesh.surface_get_arrays(si)
   var vs:Array=[];var uv:Array=[];var ix:Array=[];var normals:Array=[]
   for q in a[Mesh.ARRAY_VERTEX]:vs.append(v3(q))
   if a[Mesh.ARRAY_TEX_UV]!=null:
    for q in a[Mesh.ARRAY_TEX_UV]:uv.append(v2(q))
   if a[Mesh.ARRAY_NORMAL]!=null:
    for q in a[Mesh.ARRAY_NORMAL]:normals.append(v3(q))
   if a[Mesh.ARRAY_INDEX]!=null:ix=Array(a[Mesh.ARRAY_INDEX])
   else:
    for i in vs.size():ix.append(i)
   arr.append({"vertices":vs,"uv":uv,"normals":normals,"indices":ix,"mat":mat_data(n.material_override if n.material_override!=null else n.mesh.surface_get_material(si))})
  mesh_defs[key]=arr
 else:key=mesh_ids[key]
 return {"name":String(n.name),"mesh":key,"transform":xf(n.global_transform),"range":n.visibility_range_end}
func run():
 if not "--isolated-local-qa" in OS.get_cmdline_user_args():quit(2);return
 var out:=OS.get_cmdline_user_args()[-1]
 var g:=G.new();var world:=Node3D.new();root.add_child(world);g.world=world
 world.set_meta("tidewatch_street_terrain",true)
 var posts:=Reach.towns(g)
 var t:=world.get_node("Town0") as Node3D
 var streams:Array=[]
 var tower:Node3D
 for s in t.find_children("TidewatchStream","Node3D",true,false):
  streams.append({"index":s.asset_index,"transform":xf(s.global_transform),"path":Tower.MODELS[s.asset_index]})
  if s.asset_index==3:tower=s
 ck(streams.size()==11,"original 11 settlement streams")
 ck(tower!=null and tower.global_position.is_equal_approx(Sites.POINTS[0]+Vector3(-11.5,0,31)),"exact original location")
 var static_rows:Array=[]
 for n:MeshInstance3D in t.find_children("*","MeshInstance3D",true,false):static_rows.append(bag(n))
 # Capture exact source-native near/far mesh rows of all adjacent buildings,
 # including prior R2 trade sack replacements. Don't duplicate original
 # GLBs or infer the current context from old primitives.
 var cottage_rows:Array=[]
 for st in t.find_children("TidewatchStream","Node3D",true,false):
  if st.asset_index==3:continue
  var item:Dictionary={"anchor":v3(st.global_position),"index":st.asset_index}
  for far in [false,true]:
   st.change_model(far)
   var rows:Array=[]
   for m:MeshInstance3D in st.model.find_children("*","MeshInstance3D",true,false):
    if m.is_visible_in_tree():rows.append(bag(m))
   item["far" if far else "near"]=rows
  st.unload_model()
  cottage_rows.append(item)
 Reach.horizons(g)
 var hrows:Array=[]
 for n:Node3D in world.get_children():
  if n.name.begins_with("Town"):continue
  if n.global_position.distance_to(Sites.POINTS[0]+Vector3(49,0,2))>.01:continue
  for m:MeshInstance3D in n.find_children("*","MeshInstance3D",true,false):hrows.append(bag(m))
 var at:Vector3=tower.global_position
 ck(Paths.nearest(at,15.)>5.6,"landmark roadside clearance")
 var checks:Dictionary={}
 # Test R1 fallback first, then R2 same anchors and thresholds.
 tower.signal_r2_prefix="res://missing_signal_pair/"
 tower.change_model(false);checks.old_near=model_stats(tower.model,false)
 tower.change_model(true);checks.old_far=model_stats(tower.model,false)
 tower.unload_model();tower.signal_pair_checked=false;tower.signal_pair.clear()
 tower.signal_r2_prefix=Tower.SIGNAL_R3
 tower.stream_at(at+Vector3(0,0,100))
 ck(tower.distant and tower.model.get_meta("review_key")=="architecture-tidewatch:internal-qa:3","R3 far stream and explicit internal QA")
 checks.new_far=model_stats(tower.model,true)
 tower.stream_at(at+Vector3(0,0,64.1));ck(tower.distant,"original hysteresis far stays")
 tower.stream_at(at+Vector3(0,0,63.9));ck(not tower.distant,"old near threshold")
 checks.new_near=model_stats(tower.model,true)
 tower.stream_at(at+Vector3(0,0,69.9));ck(not tower.distant,"old near stays")
 tower.stream_at(at+Vector3(0,0,70.1));ck(tower.distant,"old far threshold")
 tower.stream_at(at+Vector3(0,0,330.1));ck(not is_instance_valid(tower.model),"old unload threshold")
 tower.stream_at(at+Vector3(0,0,286.1));ck(not is_instance_valid(tower.model),"old load threshold outside")
 tower.stream_at(at+Vector3(0,0,285.9));ck(is_instance_valid(tower.model) and tower.distant,"old load threshold inside")
 tower.unload_model()
 tower.signal_pair_checked=false;tower.signal_pair.clear();tower.signal_r2_prefix="res://assets/tidewatch_signal_tower_r3/Tidewatch-Signal-Tower-R3-missing-"
 tower.stream_at(at);ck(tower.model.get_meta("review_key")=="architecture-tidewatch:in-game:1" and not tower.distant,"missing R3 pair exact R1 fallback")
 # Other current settlement anchor, colliders, routes and labels remain unchanged by source-only helper.
 var labels:Array=[]
 for l:Label3D in t.find_children("*","Label3D",true,false):labels.append([l.text,v3(l.global_position)])
 var collisions:Array=[]
 for v in t.get_meta("colliders"):collisions.append(v3(v))
 var roots:Array=[]
 for row in posts:roots.append(v3(row.global_position))
 var marks:Array=[]
 for entry in Marks.SIGNS:
  var pos:Variant=Marks.position_for(entry,Reach.height_at)
  if pos is Vector3:marks.append({"p":v3(pos),"text":Marks.lines(entry)})
 # actual tower access view: source town street center, exact player-shaped camera height,
 # separate from Development camera pins, never represented as their exact native camera.
 var native:Dictionary={"checks":count,"failures":failed,"tower":checks,"tower_anchor":v3(at),"tower_path_distance":Paths.nearest(at,15.),"terrain_height":Reach.height_at(at),"streams":streams,"static_rows":static_rows,"cottage_rows":cottage_rows,"horizon_rows":hrows,"meshes":mesh_defs,"labels":labels,"colliders":collisions,"post_roots":roots,"existing_marks":marks}
 var f:=FileAccess.open(out,FileAccess.WRITE);f.store_string(JSON.stringify(native));f.close()
 print("SIGNAL TOWER INTERNAL QA ",count," checks; failures ",failed," static ",static_rows.size()," horizon ",hrows.size()," streams ",streams.size())
 world.free();g.free();quit(0 if failed==0 else 1)
