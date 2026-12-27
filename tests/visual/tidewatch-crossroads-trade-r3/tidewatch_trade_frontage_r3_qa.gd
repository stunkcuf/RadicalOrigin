extends SceneTree
const Frontage=preload("res://tidewatch_trade_frontage_art.gd")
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

func snapshot(st:Node3D)->Dictionary:
 var hashes:Dictionary={}
 var visible:Array=[]
 var triangles:=0
 var surfaces:=0
 for m:MeshInstance3D in st.model.find_children("*","MeshInstance3D",true,false):
  var sig:Array=[]
  for si in m.mesh.get_surface_count():
   sig.append(Frontage.digest(m.mesh.surface_get_arrays(si)))
   if m.is_visible_in_tree():
    triangles+=m.mesh.surface_get_array_index_len(si)/3
    surfaces+=1
  hashes[String(m.name)]=sig
  if m.is_visible_in_tree():visible.append(bag(m))
 return {"hashes":hashes,"rows":visible,"tris":triangles,"surfaces":surfaces,"collisions":st.model.find_children("*","CollisionObject3D",true,false).size()}
func kit_stats()->Dictionary:
 var result:Dictionary={}
 for k in Frontage.kit():
  var mesh:Mesh=Frontage.kit()[k]
  var tris:=0;var verts:=0;var bad_geo:=0;var bad_uv:=0
  var mats:Array=[]
  var lod_levels:Array=[]
  for si in mesh.get_surface_count():
   var a:=mesh.surface_get_arrays(si)
   var levels:int=mesh.get("_surfaces")[si].get("lods",[]).size()/2
   lod_levels.append(levels)
   ck(levels==0,"explicit closed near/far, no extra automatic decimation")
   var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
   var uv:PackedVector2Array=a[Mesh.ARRAY_TEX_UV]
   var n:PackedVector3Array=a[Mesh.ARRAY_NORMAL]
   var t:PackedFloat32Array=a[Mesh.ARRAY_TANGENT]
   var idx:PackedInt32Array=a[Mesh.ARRAY_INDEX]
   ck(v.size()==uv.size() and v.size()==n.size() and v.size()*4==t.size(),"native vertex attributes")
   for x in v:ck(x.is_finite(),"vertex finite")
   for x in n:ck(x.is_finite() and absf(x.length()-1.)<.025,"normal finite normalized")
   for x in uv:ck(x.is_finite(),"UV finite")
   for x in t:ck(is_finite(x),"tangent finite")
   for i in range(0,idx.size(),3):
    var x:=idx[i];var y:=idx[i+1];var z:=idx[i+2]
    ck(min(x,y,z)>=0 and max(x,y,z)<v.size(),"valid indices")
    if (v[y]-v[x]).cross(v[z]-v[x]).length_squared()<1e-18:bad_geo+=1
    if absf((uv[y]-uv[x]).cross(uv[z]-uv[x]))<1e-10:bad_uv+=1
   tris+=idx.size()/3;verts+=v.size()
   var mat:=mesh.surface_get_material(si) as StandardMaterial3D
   ck(mat!=null,"PBR standard material")
   var row:=mat_data(mat)
   row["name"]=mat.resource_name
   if mat.resource_name.contains("canvas") or mat.resource_name.contains("wood") or mat.resource_name.contains("bronze") or mat.resource_name.contains("burlap"):
    ck(mat.albedo_texture!=null and mat.normal_enabled and mat.normal_texture!=null and mat.roughness_texture!=null,"texture channels")
    for tex in [mat.albedo_texture,mat.normal_texture,mat.roughness_texture]:
     var im:Image=tex.get_image()
     ck(im!=null and im.has_mipmaps() and im.get_width()>=256,"mips and texture size")
   mats.append(row)
  ck(bad_geo==0 and bad_uv==0,"nondegenerate triangles/UV")
  result[k]={"tris":tris,"verts":verts,"surfaces":mesh.get_surface_count(),"bad_geo":bad_geo,"bad_uv":bad_uv,"bounds":[v3(mesh.get_aabb().position),v3(mesh.get_aabb().size)],"materials":mats,"auto_lod_levels":lod_levels}
 return result
func run():
 if not "--isolated-local-qa" in OS.get_cmdline_user_args():quit(2);return
 var out:=OS.get_cmdline_user_args()[-1]
 var g:=G.new();var world:=Node3D.new();root.add_child(world);g.world=world
 world.set_meta("tidewatch_street_terrain",true)
 Reach.towns(g)
 var town:=world.get_node("Town0") as Node3D
 var rows:Array=[]
 var summary:=kit_stats()
 ck(summary.size()==2,"exact near/far pair")
 var anchors:Array=[]
 for st in town.find_children("TidewatchStream","Node3D",true,false):
  if st.asset_index!=1:continue
  anchors.append(v3(st.global_position))
  var entry:Dictionary={"anchor":v3(st.global_position),"index":1}
  for far in [false,true]:
   st.trade_frontage_path="res://missing_trade_frontage.glb"
   st.change_model(far)
   var old=snapshot(st)
   ck(not st.model.has_node("TradeFrontageR3"),"missing kit original fallback")
   st.unload_model()
   st.trade_frontage_path=Tower.PREFIX+"tidewatch_cottage_a.glb"
   st.change_model(far)
   ck(snapshot(st).hashes==old.hashes,"malformed kit original arrays")
   st.unload_model()
   st.trade_frontage_path=Frontage.PATH
   st.change_model(far)
   var new=snapshot(st)
   ck(st.model.has_node("TradeFrontageR3"),"overlay mounted on original anchor")
   ck(new.collisions==old.collisions and new.collisions==0,"no change in collision")
   ck(st.model.has_node("TradeSacks")==not far,"prior hearth R2 sacks preserved")
   for name in old.hashes:
    if name=="Surface | Weathered driftwood":continue
    ck(new.hashes.get(name)==old.hashes[name],"original unmodified "+name)
   for cloth in Frontage.CLOTH:ck(not st.model.get_node("Surface | "+cloth).visible,"only original canvas, teal, ochre hidden")
   var wood:=st.model.get_node("Surface | Weathered driftwood") as MeshInstance3D
   ck(wood.mesh.surface_get_array_index_len(0)==(2115 if far else 6276),"exact crate cuts, prior cap cuts")
   entry["far" if far else "near"]={"baseline":old,"candidate":new}
   st.unload_model()
  var at:Vector3=st.global_position
  st.stream_at(at+Vector3(0,0,100));ck(st.distant and st.model.has_node("TradeFrontageR3"),"far load")
  st.stream_at(at+Vector3(0,0,64.1));ck(st.distant,"far hysteresis")
  st.stream_at(at+Vector3(0,0,63.9));ck(not st.distant and st.model.has_node("TradeFrontageR3"),"near switch")
  st.stream_at(at+Vector3(0,0,70.1));ck(st.distant and st.model.has_node("TradeFrontageR3"),"far switch")
  st.stream_at(at+Vector3(0,0,330.1));ck(not is_instance_valid(st.model),"unchanged unload")
  rows.append(entry)
 ck(rows.size()==4,"four original trade cottages")
 var f:=FileAccess.open(out,FileAccess.WRITE)
 f.store_string(JSON.stringify({"checks":count,"failures":failed,"kit":summary,"anchors":anchors,"cottage_rows":rows,"meshes":mesh_defs}))
 f.close()
 print("TRADE FRONTAGE INTERNAL QA ",count," checks; ",failed," failures; original anchors ",anchors)
 world.free();g.free();quit(0 if failed==0 else 1)
