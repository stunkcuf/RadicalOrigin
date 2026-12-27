extends SceneTree
const G=preload("res://game.gd")
const Reach=preload("res://reach_art.gd")
const BeforeReach=preload("res://tests/tidewatch_hearth_baseline_reach.gd")
const TideArt=preload("res://tidewatch_art.gd")
const Hearth=preload("res://tidewatch_hearth_art.gd")
const Outpost=preload("res://realm_outpost.gd")
const Sites=preload("res://settlement_sites.gd")
const MISSING="res://assets/no_hearth_kit.glb"
var checks:=0
var failures:=0
var mesh_stats:Dictionary={}
var trace:Array=[]
func ck(ok:bool,msg:String):
 checks+=1
 if not ok:
  failures+=1
  if failures<=30:push_error(msg)
func xyz(v:Vector3)->Array:return [v.x,v.y,v.z]
func _initialize():run.call_deferred()
func triangle_count(n:MeshInstance3D)->int:
 var sum:=0
 for i in n.mesh.get_surface_count():
  var a:=n.mesh.surface_get_arrays(i)
  sum+=int((a[Mesh.ARRAY_INDEX].size() if a[Mesh.ARRAY_INDEX]!=null else a[Mesh.ARRAY_VERTEX].size())/3)
 return sum
func check_meshes(kit:Dictionary):
 ck(kit.size()==3,"all three exact GLB meshes")
 for key in Hearth.KINDS:
  if not kit.has(key):continue
  var mesh:ArrayMesh=kit[key]
  var bounds:=mesh.get_aabb()
  var stats:Dictionary={"triangles":0,"surfaces":mesh.get_surface_count(),"bounds_position":xyz(bounds.position),"bounds_size":xyz(bounds.size),"max_walk_radius":0.,"lod_surfaces":0,"lod_levels":0,"material_names":[],"textures":[],"degenerate":0,"uv_degenerate":0}
  for i in mesh.get_surface_count():
   var a:=mesh.surface_get_arrays(i)
   var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
   var norm:PackedVector3Array=a[Mesh.ARRAY_NORMAL]
   var uv:PackedVector2Array=a[Mesh.ARRAY_TEX_UV]
   var tan:PackedFloat32Array=a[Mesh.ARRAY_TANGENT]
   var idx:PackedInt32Array=a[Mesh.ARRAY_INDEX]
   ck(v.size()>0 and norm.size()==v.size() and uv.size()==v.size() and tan.size()==4*v.size(),"all UV normal tangent attributes "+key)
   ck(idx.size()%3==0 and idx.size()>0,"triangle index count")
   var valid:=true
   for j in v.size():
    valid=valid and v[j].is_finite() and norm[j].is_finite() and uv[j].is_finite() and is_finite(tan[j*4]) and absf(norm[j].length()-1.)<.015
    if key=="HearthBeacon" and v[j].y>=0. and v[j].y<=2.05:stats.max_walk_radius=maxf(stats.max_walk_radius,Vector2(v[j].x,v[j].z).length())
   ck(valid,"all finite normalized attributes "+key)
   for z in range(0,idx.size(),3):
    var x:=idx[z];var y:=idx[z+1];var w:=idx[z+2]
    if min(x,y,w)<0 or max(x,y,w)>=v.size():
     ck(false,"index out of bounds")
     continue
    if (v[y]-v[x]).cross(v[w]-v[x]).length_squared()<1e-19:stats.degenerate+=1
    if absf((uv[y]-uv[x]).cross(uv[w]-uv[x]))<1e-12:stats.uv_degenerate+=1
   stats.triangles+=int(idx.size()/3)
   var mat:=mesh.surface_get_material(i) as StandardMaterial3D
   ck(mat!=null,"PBR material "+key)
   if mat!=null:
    stats.material_names.append(mat.resource_name)
    for t:Texture2D in [mat.albedo_texture,mat.normal_texture,mat.roughness_texture]:
     if t==null:continue
     var im:=t.get_image()
     ck(im!=null and im.get_width()==512 and im.get_height()==512 and im.get_mipmap_count()==9,"texture 512 full mip")
     stats.textures.append([t.resource_path,im.get_mipmap_count()])
  for surface in mesh.get("_surfaces"):
   if surface.has("lods") and not surface.lods.is_empty():
    stats.lod_surfaces+=1
    stats.lod_levels+=surface.lods.size()/2 if surface.lods is Array else surface.lods.size()
  ck(stats.lod_surfaces>0,"engine LOD data present "+key)
  ck(stats.degenerate==0,"nondegenerate triangles "+key)
  ck(stats.uv_degenerate==0,"nondegenerate UV triangles "+key)
  mesh_stats[key]=stats
  match key:
   "HearthBeacon":
    ck(stats.triangles==3080 and stats.max_walk_radius<=.51,"beacon budget / max walk envelope")
    ck(bounds.position.x>=-.92 and bounds.end.x<=.92 and bounds.position.z>=-.51 and bounds.end.z<=.51 and bounds.end.y<=3.92,"original 3D envelope")
   "HearthInlay":
    ck(stats.triangles==1728 and bounds.size.y<=.021 and bounds.size.x<=5.74 and bounds.size.z<=5.74,"original ring footprint no thick surface")
   "TradeSacks":
    ck(stats.triangles==1572 and bounds.position.x>=.55-.00001 and bounds.position.y>=.66-.00001 and bounds.position.z>=2.56-.00001 and bounds.end.x<=1.47+.00001 and bounds.end.y<=1.14+.00001 and bounds.end.z<=3.02+.00001,"exact original crate envelope")
func snapshot(g:Node,active:bool,baseline:bool,path:String=MISSING)->Dictionary:
 var w:=Node3D.new();root.add_child(w);g.world=w
 g.obstacles=[Vector3(1,2,3)] as Array[Vector3]
 w.set_meta("tidewatch_street_terrain",active)
 var posts:Array[Node3D]
 if baseline:posts=BeforeReach.towns(g)
 else:posts=Reach.towns(g,path)
 ck(g.world==w and g.obstacles==[Vector3(1,2,3)],"caller world/obstacles restored")
 var rows:Array=[];var pos:Array=[];var mesh_ids:Array=[];var wood_ids:Array=[]
 ck(posts.size()==70,"same returned camera-transparent root count")
 for p in posts:pos.append(xyz(p.global_position))
 for i in 7:
  var t:=w.get_node("Town"+str(i)) as Node3D
  var streams:Array=[]
  for st in t.find_children("TidewatchStream","Node3D",true,false):
   streams.append([st.asset_index,xyz(st.global_position),xyz(st.rotation),xyz(st.scale)])
  var geos=t.find_children("*","MeshInstance3D",true,false)
  var models=[]
  for n:MeshInstance3D in geos:
   models.append([xyz(n.global_position),xyz(n.mesh.get_aabb().position),xyz(n.mesh.get_aabb().size)])
  var beacons:=t.find_children("HearthBeacon","MeshInstance3D",true,false)
  var rings:=t.find_children("HearthInlay","MeshInstance3D",true,false)
  ck(t.find_children("*","CollisionObject3D",true,false).is_empty(),"no new colliders in art assembly")
  if not baseline and path==Hearth.PATH and i==0:
   ck(beacons.size()==2 and rings.size()==1,"exact paired replacements")
   if beacons.size()==2:
    ck(beacons[0].mesh==beacons[1].mesh,"shared cached mesh")
    ck(beacons[0].get_parent()==posts[0] and beacons[1].get_parent()==posts[1],"original camera-hide post roots")
    var a0=posts[0].global_position
    Outpost.clear_view({"hearth_posts":posts},a0+Vector3(0,1,-4),a0+Vector3(0,1,4))
    ck(not posts[0].visible and posts[1].visible,"same camera obstruction hide only intersected post")
    Outpost.clear_view({"hearth_posts":posts},a0+Vector3(0,1,90),a0+Vector3(0,1,100))
    ck(posts[0].visible and posts[1].visible,"same visibility restored")
   if rings.size()==1:ck(is_equal_approx(rings[0].global_position.y,-.042 if active else .058),"surface-relative inlay")
  else:ck(beacons.is_empty() and rings.is_empty(),"unchanged other towns or missing fallback")
  if i==0 and not baseline and path==Hearth.PATH:
   for st in t.find_children("TidewatchStream","Node3D",true,false):
    if st.asset_index!=1:continue
    st.change_model(false)
    var exact=st.model.find_child("Surface | Sack jute",false,false)
    var new=st.model.find_child("TradeSacks",false,false)
    ck(exact!=null and not exact.visible and new!=null and new.visible,"exact R1 near sack surface overlay")
    if exact!=null:ck(triangle_count(exact)==56,"old sack geometry exact")
    if new!=null:
     ck(new.mesh==Hearth.meshes()["TradeSacks"],"shared overlay mesh resource")
     mesh_ids.append(new.mesh.get_instance_id())
    var wood:MeshInstance3D=st.model.find_child("Surface | Weathered driftwood",false,false)
    ck(wood!=null and triangle_count(wood)==2176,"only 72 obsolete original wooden cap triangles removed")
    if wood!=null:
     wood_ids.append(wood.mesh.get_instance_id())
     var original_root=(load("res://assets/tidewatch_r1/tidewatch_trade_cottage.glb") as PackedScene).instantiate()
     var original_wood:ArrayMesh=original_root.get_node("Surface | Weathered driftwood").mesh
     var a:=original_wood.surface_get_arrays(0);var b:=wood.mesh.surface_get_arrays(0)
     ck(Hearth.without_caps(a[Mesh.ARRAY_VERTEX],a[Mesh.ARRAY_INDEX]).indices==b[Mesh.ARRAY_INDEX],"exact ordered original indices minus two identified caps")
     ck(a[Mesh.ARRAY_VERTEX]==b[Mesh.ARRAY_VERTEX] and a[Mesh.ARRAY_TEX_UV]==b[Mesh.ARRAY_TEX_UV],"unchanged driftwood geometry and UV arrays")
     ck(original_wood.surface_get_material(0)==wood.mesh.surface_get_material(0),"identical original wood material")
     ck(original_wood.get("_surfaces")[0].lods==wood.mesh.get("_surfaces")[0].lods,"unchanged three original LOD index buffers")
     original_root.free()
    ck(st.model.get_meta("review_asset")=="tidewatch_trade_cottage","original near identity")
    st.stream_at(st.global_position+Vector3(80,0,0))
    ck(st.distant and st.model.get_meta("review_asset")=="tidewatch_trade_cottage-far" and st.model.find_child("TradeSacks",false,false)==null,"original distant GLB")
    st.stream_at(st.global_position+Vector3(62,0,0))
    ck(not st.distant and st.model.find_child("TradeSacks",false,false)!=null,"near reload retains overlay")
    st.stream_at(st.global_position+Vector3(400,0,0))
    ck(st.model==null,"original unload")
    st.hearth_kit_path=MISSING
    st.change_model(false)
    exact=st.model.find_child("Surface | Sack jute",false,false)
    ck(exact!=null and exact.visible and st.model.find_child("TradeSacks",false,false)==null,"missing kit leaves original sacks")
    ck(triangle_count(st.model.find_child("Surface | Weathered driftwood",false,false))==2248,"missing kit leaves original wooden caps")
   ck(mesh_ids.size()==4 and mesh_ids.all(func(id):return id==mesh_ids[0]),"four original trade anchors share overlay")
   ck(wood_ids.size()==4 and wood_ids.all(func(id):return id==wood_ids[0]),"four original trade anchors share trimmed wood")
  rows.append({"origin":xyz(t.position),"colliders":t.get_meta("colliders"),"streams":streams,"models":models,"beacons":beacons.size(),"inlay":rings.size()})
 w.free()
 return {"towns":rows,"posts":pos}
func run():
 var kit:=Hearth.meshes()
 check_meshes(kit)
 ck(Hearth.meshes(MISSING).is_empty(),"missing kit fails atomic")
 ck(Hearth.meshes("res://assets/tidewatch_r1/tidewatch_trade_cottage.glb").is_empty(),"incomplete/wrong kit fails atomic")
 # Actual engine authority has exact unchanged shared rest point radius 4.
 var c:Vector3=Sites.POINTS[0]+Sites.REST
 ck(Sites.hearth(c) and Sites.hearth(c+Vector3(4,0,0)) and not Sites.hearth(c+Vector3(4.01,0,0)),"same rest mechanic boundary")
 var g:=G.new()
 var flags:=[false] if "--base" in OS.get_cmdline_user_args() else [false,true]
 for active in flags:
  var old:=snapshot(g,active,true)
  var fallback:=snapshot(g,active,false)
  var new:=snapshot(g,active,false,Hearth.PATH)
  ck(old==fallback,"missing kit exact original assembly")
  ck(old.posts==new.posts,"all world post and lamp positions unchanged")
  for i in 7:
   for k in ["origin","colliders","streams"]:ck(old.towns[i][k]==new.towns[i][k],"unchanged town structure "+str(i)+" "+k)
   if i!=0:ck(old.towns[i]==new.towns[i],"identical other town geometry")
   else:ck(old.towns[i].models.size()-new.towns[i].models.size()==10,"13 old primitive surfaces replaced with 3 exact meshes")
  trace.append({"street_terrain":active,"original_posts":old.posts,"old_tidewatch":old.towns[0],"candidate_tidewatch":new.towns[0]})
 g.free()
 var f:=FileAccess.open("../Tidewatch-Hearth-R2-Native-"+("Base" if flags.size()==1 else "Street")+"-QA.json",FileAccess.WRITE)
 f.store_string(JSON.stringify({"status":"HEADLESS_TECHNICAL_ONLY","checks":checks,"failures":failures,"mesh_stats":mesh_stats,"towns":trace},"\t"));f.close()
 print("Hearth R2 checks ",checks," failures ",failures)
 quit(0 if failures==0 else 1)
