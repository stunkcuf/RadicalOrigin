extends SceneTree
## Actual Godot imported mesh QA, isolated, no publishing, no frame claims.
const Game=preload("res://game.gd")
const Outpost=preload("res://realm_outpost.gd")
const Base=preload("res://tests/waystation_frontage_baseline_outpost.gd")
const Kit=preload("res://waystation_frontage_art.gd")
const Sim=preload("res://trial_sim.gd")
const Reach=preload("res://reach_art.gd")
var errors:Array=[]
func _initialize():run.call_deferred()
func ck(ok:bool,msg:String):
 if not ok:errors.append(msg);printerr("FAIL: ",msg)
func tri(mesh:Mesh)->int:
 var n:=0
 for i in mesh.get_surface_count():
  var a:=mesh.surface_get_arrays(i)
  var ind:Variant=a[Mesh.ARRAY_INDEX]
  n+=int((a[Mesh.ARRAY_VERTEX].size() if ind==null or ind.size()==0 else ind.size())/3)
 return n
func vec(v:Vector3)->Array:return [v.x,v.y,v.z]
func xyz(t:Transform3D)->Array:return [vec(t.basis.x),vec(t.basis.y),vec(t.basis.z),vec(t.origin)]
func snapshot(story:bool,mode:int,source_path: String="res://assets/waystation_frontage_r2/not_present.glb")->Dictionary:
 var g:=Game.new()
 var scene:=Node3D.new();root.add_child(scene);g.world=scene;g.atmosphere(0)
 var world:=g.node(scene,Vector3.ZERO);g.world=world
 var art:Dictionary
 if mode==0:art=Base.create(g,story,true)
 elif mode==1:art=Outpost.create(g,story,true)
 else:art=Outpost.create(g,story,true,source_path)
 var rows:Dictionary={}
 var labels:Array=[]
 for n:Label3D in world.find_children("*","Label3D",true,false):
  labels.append([n.text,vec(n.global_position),n.font_size,n.pixel_size])
 labels.sort_custom(func(a,b):return JSON.stringify(a)<JSON.stringify(b))
 var covers:Array=[]
 for n:Node3D in art.get("covers",[]):covers.append(vec(n.position))
 var targets:Dictionary={}
 for n in ["steward","artisan","wild_gate","trial_ready","trial_busy","wild_open","wild_closed"]:
  if art.has(n):targets[n]=vec(art[n].global_position)
 var counts:Dictionary={}
 var new_instances:Array=[]
 var total_tri:=0
 var visible_tri:=0
 var mesh_count:=0
 var shape_count:=0
 var physical_shapes:Array=[]
 for mn:MeshInstance3D in world.find_children("*","MeshInstance3D",true,false):
  if mn.mesh==null:continue
  var local_bounds:=mn.global_transform*mn.mesh.get_aabb()
  if local_bounds.size.x<55 and local_bounds.size.z<55 and local_bounds.size.y<19 and local_bounds.position.x<22 and local_bounds.end.x> -22 and local_bounds.position.z<30 and local_bounds.end.z> -20:
   var ntri:=tri(mn.mesh)
   mesh_count+=1;total_tri+=ntri
   if mn.is_visible_in_tree():visible_tri+=ntri
   if mn.has_meta("waystation_asset"):
    var kind:String=mn.get_meta("waystation_asset")
    new_instances.append([kind,vec(mn.global_position),ntri,mn.mesh.get_surface_count()]);counts[kind]=counts.get(kind,0)+1
 for n:CollisionShape3D in world.find_children("*","CollisionShape3D",true,false):
  if n.shape==null:continue
  shape_count+=1
  physical_shapes.append([n.shape.get_class(),xyz(n.global_transform),n.disabled])
 physical_shapes.sort_custom(func(a,b):return JSON.stringify(a)<JSON.stringify(b))
 var walk:Array=[]
 for p in [Vector3(0,0,13),Vector3(-4.5,0,13),Vector3(-8,0,11),Vector3(8,0,11),Vector3(14,0,11),Vector3(-12,0,8)]:
  for delta in [Vector3(1,0,0),Vector3(0,0,-1),Vector3(-1,0,0),Vector3(0,0,1)]:
   walk.append([vec(p),vec(delta),vec(Sim.static_walk(p,delta,"outpost"))])
 var hide_rows:Array=[]
 if not story:
  for c in [[Vector3(-3.5,5.2,23),Vector3(-4.5,1.5,12.5)],[Vector3(-3.5,1.8,16),Vector3(-8.7,1.65,11.2)],[Vector3(2.9,1.8,16.7),Vector3(8.4,1.65,11.2)],[Vector3(7.2,1.7,8.6),Vector3(8,1,11.1)],[Vector3(1,2,11),Vector3(14,1.5,15)]]:
   Outpost.clear_view(art,c[0],c[1])
   var v:Array=[]
   for n:Node3D in art.covers:v.append(n.visible)
   hide_rows.append(v)
 var slots:Array=[]
 for i in Sim.REALM_CAPACITY:slots.append(vec(Sim.arrival_position(i)))
 var report={"labels":labels,"covers":covers,"targets":targets,"counts":counts,"new_instances":new_instances,"mesh_count_near":mesh_count,"triangles_near_all":total_tri,"triangles_near_visible_before_cover":visible_tri,"physical_count":shape_count,"physical_shapes":physical_shapes,"walk":walk,"slots":slots,"cover_visibility":hide_rows,"waystation_obstacles":g.obstacles.map(vec),"hearth_posts":art.get("hearth_posts",[]).size()}
 scene.free();g.world=null;g.free();return report
func run():
 if not "--isolated-local-qa" in OS.get_cmdline_user_args() or not OS.get_user_data_dir().contains("waystation-qa-"):quit(3);return
 var imported:=Kit.meshes()
 ck(imported.size()==10,"ten exact imported meshes accepted by KIT guard")
 ck(Kit.meshes("res://missing-asset.glb").is_empty(),"missing entire kit fallback")
 var packed:=load(Kit.PATH) as PackedScene
 var partial:=packed.instantiate()
 var erase:=partial.find_child("SurveyLamp",true,false)
 if erase!=null:erase.free()
 var bad:=PackedScene.new()
 ck(bad.pack(partial)==OK and ResourceSaver.save(bad,"user://waystation-partial.tscn")==OK,"isolated partial kit fixture")
 partial.free()
 ck(Kit.meshes("user://waystation-partial.tscn").is_empty(),"partial entire kit rejected")
 var wrong:=packed.instantiate()
 var wrong_node:=wrong.find_child("ArrivalDeck",true,false) as MeshInstance3D
 if wrong_node!=null:wrong_node.mesh=BoxMesh.new()
 var invalid:=PackedScene.new()
 ck(invalid.pack(wrong)==OK and ResourceSaver.save(invalid,"user://waystation-wrong.tscn")==OK,"isolated wrong geometry fixture")
 wrong.free()
 ck(Kit.meshes("user://waystation-wrong.tscn").is_empty(),"wrong geometry entire kit rejected")
 var mesh_report:Dictionary={}
 var tex:Dictionary={}
 for item in imported:
  var mesh:ArrayMesh=imported[item]
  var independent:Dictionary={"CentralAvenue":Vector3(4,.07,36),"CrossPlaza":Vector3(26,.08,5),"ArrivalDeck":Vector3(13.8,.10,5.4),"ArrivalTile":Vector3(2.48,.04,2.30),"ShelterDeck":Vector3(6,.12,4),"StewardShelter":Vector3(6.4,3.776,4.3),"ForgeShelter":Vector3(6.4,3.776,4.3),"ConduitForge":Vector3(2.1,1.72,1.3),"RelicRack":Vector3(3.13,1.17,.83),"SurveyLamp":Vector3(.8,2.77,.8)}
  ck(mesh.get_aabb().size.distance_to(independent[item])<.0002,item+" independent original dimension envelope")
  var mr:Dictionary={"triangles":tri(mesh),"materials":[],"dims":vec(mesh.get_aabb().size),"min":vec(mesh.get_aabb().position),"lods":[],"vertices":0}
  for i in mesh.get_surface_count():
   var a:=mesh.surface_get_arrays(i)
   var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
   var n:PackedVector3Array=a[Mesh.ARRAY_NORMAL]
   var t:PackedFloat32Array=a[Mesh.ARRAY_TANGENT]
   var u:PackedVector2Array=a[Mesh.ARRAY_TEX_UV]
   var ind:PackedInt32Array=a[Mesh.ARRAY_INDEX]
   ck(n.size()==v.size() and t.size()==4*v.size() and u.size()==v.size(),item+" vertex normal tangent UV counts")
   var bad_n:=0;var bad_t:=0;var bad_uv:=0;var bad_face:=0
   for j in v.size():
    if not v[j].is_finite() or not n[j].is_finite() or absf(n[j].length()-1)>0.019:bad_n+=1
    if not u[j].is_finite():bad_uv+=1
    var tan:=Vector3(t[4*j],t[4*j+1],t[4*j+2])
    if not tan.is_finite() or absf(tan.length()-1)>0.019 or absf(absf(t[4*j+3])-1)>0.019:bad_t+=1
   for j in range(0,ind.size(),3):
    var a0:=ind[j];var b0:=ind[j+1];var c0:=ind[j+2]
    if (v[b0]-v[a0]).cross(v[c0]-v[a0]).length_squared()<1e-17:bad_face+=1
    if absf((u[b0]-u[a0]).cross(u[c0]-u[a0]))<1e-12:bad_uv+=1
   ck(bad_n+bad_t+bad_uv+bad_face==0,item+" zero degenerate or nonfinite native normals/tangents/faces/UV")
   mr.vertices+=v.size()
   var mat:StandardMaterial3D=mesh.surface_get_material(i)
   mr.materials.append(mat.resource_name)
   var surf_rows:Array=mesh.get("_surfaces")
   var surf:Dictionary=surf_rows[i]
   var lod:Array=surf.get("lods",[])
   var lr:Array=[]
   var index_width:=2 if int(surf["vertex_count"])<=65536 else 4
   for j in range(0,lod.size(),2):
    var lbytes:PackedByteArray=lod[j+1]
    var ltri:=int(lbytes.size()/index_width/3)
    ck(ltri>0 and ltri<int(ind.size()/3),item+" native generated LOD index bytes smaller than LOD0")
    lr.append([lod[j],ltri])
   mr.lods.append(lr)
   for texture:Texture2D in [mat.albedo_texture,mat.normal_texture,mat.roughness_texture]:
    if texture==null or tex.has(texture.resource_path):continue
    var im:=texture.get_image()
    var expected:=roundi(log(float(texture.get_width()))/log(2.0))
    ck(im!=null and im.get_mipmap_count()==expected,"full native mip chain "+texture.resource_path)
    tex[texture.resource_path]={"dimensions":[texture.get_width(),texture.get_height()],"mips":im.get_mipmap_count() if im else -1,"image_format":im.get_format() if im else -1,"decoded_bytes":im.get_data().size() if im else -1}
  mesh_report[item]=mr
 var base:=snapshot(false,0)
 var candidate:=snapshot(false,1)
 var missing:=snapshot(false,2)
 var partial_fallback:=snapshot(false,2,"user://waystation-partial.tscn")
 var wrong_fallback:=snapshot(false,2,"user://waystation-wrong.tscn")
 var story_base:=snapshot(true,0)
 var story_candidate:=snapshot(true,1)
 for k in base:
  if k not in ["counts","new_instances","mesh_count_near","triangles_near_all","triangles_near_visible_before_cover"]:
   ck(base[k]==candidate[k],"unchanged native authority / primitives "+k)
  ck(base[k]==missing[k],"missing-path exact baseline "+k)
  ck(base[k]==partial_fallback[k],"partial-kit exact baseline "+k)
  ck(base[k]==wrong_fallback[k],"wrong-geometry exact baseline "+k)
 for k in story_base:ck(story_base[k]==story_candidate[k],"story mode unchanged "+k)
 var expected={"CentralAvenue":1,"CrossPlaza":1,"ArrivalDeck":1,"ArrivalTile":8,"ShelterDeck":2,"StewardShelter":1,"ForgeShelter":1,"ConduitForge":1,"RelicRack":1,"SurveyLamp":6}
 ck(candidate.counts==expected,"23 actual instances mounted")
 var locations:Dictionary={"CentralAvenue":[Vector3(0,0,-1)],"CrossPlaza":[Vector3(0,0,11)],"ArrivalDeck":[Vector3(0,0,14.4)],"ArrivalTile":[],"ShelterDeck":[Vector3(-9.6,0,12),Vector3(9.8,0,12)],"StewardShelter":[Vector3(-9.6,0,12)],"ForgeShelter":[Vector3(9.8,0,12)],"ConduitForge":[Sim.WORKSHOP],"RelicRack":[Sim.WORKSHOP+Vector3(-2.15,0,1.65)],"SurveyLamp":[]}
 for slot in Sim.REALM_CAPACITY:locations.ArrivalTile.append(Sim.arrival_position(slot))
 for side in [-1,1]:
  for z in [-16,-2,15]:locations.SurveyLamp.append(Vector3(side*14.8,0,z))
 for row in candidate.new_instances:
  var v:=Vector3(row[1][0],row[1][1],row[1][2])
  var found:=false
  for dest:Vector3 in locations[row[0]]:
   if dest.distance_to(v)<.0001:found=true
  ck(found,"exact source anchor "+row[0])
 for k in ["StewardShelter","ForgeShelter","ConduitForge","RelicRack","SurveyLamp"]:
  var l:int=0
  for surfaces in mesh_report[k].lods:l+=surfaces.size()
  ck(l>0,k+" actual native generated LOD buffers")
 var report={"status":"PASS_HEADLESS_TECHNICAL_ONLY" if errors.is_empty() else "FAIL","errors":errors,"imported":mesh_report,"textures":tex,"baseline":base,"candidate":candidate,"missing":missing,"partial_kit_matches_baseline":partial_fallback==base,"wrong_kit_matches_baseline":wrong_fallback==base,"story":story_candidate}
 var file:=FileAccess.open("user://Waystation-Frontage-R2-Native-QA.json",FileAccess.WRITE);file.store_string(JSON.stringify(report,"  "));file.close()
 print("Waystation R2 ",report.status," | kit ",imported.size()," | imported tex ",tex.size()," | near visible baseline/candidate ",base.triangles_near_visible_before_cover," / ",candidate.triangles_near_visible_before_cover," | errors ",errors.size())
 quit(0 if errors.is_empty() else 1)
