extends SceneTree
## Exact actual Outpost assembly, headless geometry diagnostic only, not framebuffer.
const Game=preload("res://game.gd")
const Outpost=preload("res://realm_outpost.gd")
const Base=preload("res://tests/waystation_frontage_baseline_outpost.gd")
const Reach=preload("res://reach_art.gd")
const Sim=preload("res://trial_sim.gd")
var shapes:Dictionary={}
var materials:Dictionary={}
var instances:Array=[]
var cams:Array=[]
func _initialize():run.call_deferred()
func xyz(v:Vector3)->Array:return [v.x,v.y,v.z]
func xy(v:Vector2)->Array:return [v.x,v.y]
func rgba(v:Color)->Array:return [v.r,v.g,v.b,v.a]
func transform_row(t:Transform3D)->Array:return [xyz(t.basis.x),xyz(t.basis.y),xyz(t.basis.z),xyz(t.origin)]
func mat(m:Material)->String:
 if m==null:return ""
 var key:=str(m.get_instance_id())
 if materials.has(key):return key
 if m is StandardMaterial3D:
  materials[key]={"name":m.resource_name,"kind":"standard","color":rgba(m.albedo_color),"roughness":m.roughness,"metallic":m.metallic,"emission":rgba(m.emission),"emission_strength":m.emission_energy_multiplier if m.emission_enabled else 0.,"albedo_path":m.albedo_texture.resource_path if m.albedo_texture!=null else "","normal_path":m.normal_texture.resource_path if m.normal_texture!=null else ""}
 elif m is ShaderMaterial:
  var c:Variant=m.get_shader_parameter("base_color")
  materials[key]={"name":m.resource_name,"kind":"shader","shader":m.shader.resource_path,"color":rgba(c) if c is Color else [.40,.44,.43,1],"roughness":.83}
 else:materials[key]={"kind":"unknown","color":[.5,.5,.5,1]}
 return key
func shape(m:Mesh)->String:
 var key:=str(m.get_instance_id())
 if shapes.has(key):return key
 var surfs=[]
 for i in m.get_surface_count():
  if m is ArrayMesh and m.surface_get_primitive_type(i)!=Mesh.PRIMITIVE_TRIANGLES:continue
  var a:=m.surface_get_arrays(i);var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
  var idx:Variant=a[Mesh.ARRAY_INDEX]
  if idx==null or idx.size()==0:idx=range(v.size())
  if v.size()==0:continue
  var uv:Variant=a[Mesh.ARRAY_TEX_UV]
  var normal:Variant=a[Mesh.ARRAY_NORMAL]
  surfs.append({"v":Array(v).map(xyz),"i":Array(idx),"uv":Array(uv).map(xy) if uv!=null else [],"normal":Array(normal).map(xyz) if normal!=null else []})
 shapes[key]=surfs
 return key
func inside_local(b:AABB)->bool:
 # Exclude huge ground/horizon surfaces; use exact sampled ground below instead.
 return b.size.x<55 and b.size.z<55 and b.size.y<19 and b.position.x<22 and b.end.x> -22 and b.position.z<30 and b.end.z> -20
func run():
 var argv:=OS.get_cmdline_user_args()
 if not "--isolated-local-qa" in argv or not OS.get_user_data_dir().contains("waystation-qa-"):
  push_error("Requires isolated waystation-qa- user dir");quit(3);return
 var g:=Game.new()
 var scene:=Node3D.new();root.add_child(scene);g.world=scene;g.atmosphere(0)
 var world:=g.node(scene,Vector3.ZERO);world.name="Windreach";g.world=world
 var is_candidate:bool="--candidate" in argv
 var art:Dictionary=Outpost.create(g,false,true) if is_candidate else Base.create(g,false,true)
 var role_nodes:Array=[art.steward,art.artisan,art.atlas.actor]
 # Native geometry from original assembly, not synthetic actor replacement.
 var labels:Array=[]
 for mn:MeshInstance3D in world.find_children("*","MeshInstance3D",true,false):
  if mn.mesh==null or not mn.is_visible_in_tree() or not inside_local(mn.global_transform*mn.mesh.get_aabb()):continue
  var role:=""
  for node in role_nodes:
   if node.is_ancestor_of(mn):role="original_source_npc"
  var mats:Array=[]
  for i in mn.mesh.get_surface_count():mats.append(mat(mn.get_active_material(i)))
  instances.append({"name":String(mn.name),"waystation_asset":String(mn.get_meta("waystation_asset","")),"path":String(world.get_path_to(mn)),"parent_path":String(world.get_path_to(mn.get_parent())),"transform":transform_row(mn.global_transform),"mesh":shape(mn.mesh),"materials":mats,"role":role})
 for n:Label3D in world.find_children("*","Label3D",true,false):
  var p:=n.global_position
  if absf(p.x)<22 and p.z> -20 and p.z<30:labels.append({"text":n.text,"position":xyz(p)})
 # actual 2m grid ground elevation (render-only offset -0.045).
 var ground:Array=[]
 for x in range(-32,34,2):
  for z in range(-26,38,2):
   var p:=Vector3(x,0,z)
   ground.append([x,Reach.cover_height(p,true)-.045,z])
 # First normal orbit uses exact shared arrival, default pitch/distance/yaw.
 var spawn:=Sim.arrival_position(0);spawn.y=Reach.height_at(spawn,true)
 var default_eye:=spawn+Vector3(1,5.2,10);var default_focus:=spawn+Vector3(0,1.5,-.5)
 var samples=[
  ["actual_default_orbit",default_eye,default_focus],
  ["arrival_frontage",Vector3(0,3.2,22),Vector3(0,1.7,10.8)],
  ["steward_approach",Vector3(-3.5,1.8,16.0),Vector3(-8.7,1.65,11.2)],
  ["forge_approach",Vector3(2.9,1.8,16.7),Vector3(8.4,1.65,11.2)],
  ["forge_work_close",Vector3(7.2,1.7,8.6),Vector3(8,1.0,11.1)],
  ["cross_plaza_east",Vector3(1,2,11),Vector3(14,1.5,15)],
  ["rear_overview",Vector3(0,6,2.2),Vector3(0,1.4,12.5)],
  ["shared_steward",Vector3(2.9765625,5.19999980926514,16.12060546875),Vector3(-6.63587951660156,1.5,11.7794981002808)],
  ["shared_gather",Vector3(-5.0556640625,5.19999980926514,13.822265625),Vector3(-6.88578701019287,1.5,3.4347550868988)],
  ["shared_forge",Vector3(3.7119140625,5.19999980926514,-0.1904296875),Vector3(7.59819507598877,1.5,9.61506175994873)],
  ["shared_return",Vector3(3.6455078125,5.19999980926514,8.587890625),Vector3(-6.65874338150024,1.5,10.8381748199463)],
  ["shared_departure",Vector3(-15.0732421875,5.19999980926514,6.130859375),Vector3(-5.74422597885132,1.5,11.05246925354)],
  ["shared_east_exit",Vector3(5.2900390625,5.19999980926514,19.12744140625),Vector3(15.7558879852295,1.5,20.4390716552734)]]
 for s in samples:
  var eye:Vector3=s[1];var aim:Vector3=s[2]
  Outpost.clear_view(art,eye,aim)
  var hides=[]
  for n:Node3D in art.covers:
   if not n.visible:hides.append(String(world.get_path_to(n)))
  cams.append({"name":s[0],"eye":xyz(eye),"focus":xyz(aim),"fov":g.cam.fov,"far":g.cam.far,"hidden_covers":hides})
 var report={"status":"ACTUAL_HEADLESS_MESH_SAMPLE_NOT_RENDER","source":{"outpost_sha256":FileAccess.get_sha256("res://realm_outpost.gd" if is_candidate else "res://tests/waystation_frontage_baseline_outpost.gd"),"gear_sha256":FileAccess.get_sha256("res://realm_gear_art.gd" if is_candidate else "res://tests/waystation_frontage_baseline_gear.gd"),"trial_sim_sha256":FileAccess.get_sha256("res://trial_sim.gd"),"reach_sha256":FileAccess.get_sha256("res://reach_art.gd"),"region_sha256":FileAccess.get_sha256("res://region_art.gd"),"game_sha256":FileAccess.get_sha256("res://game.gd")},"spawn":xyz(spawn),"fixtures":instances,"mesh_shapes":shapes,"materials":materials,"ground":ground,"labels":labels,"cameras":cams}
 var name_:="waystation-candidate-sample.json" if "--candidate" in argv else "waystation-baseline-sample.json"
 var file:=FileAccess.open("user://"+name_,FileAccess.WRITE);file.store_string(JSON.stringify(report));file.close()
 print("ACTUAL OUTPOST sample ",instances.size()," instances; ",shapes.size()," shared geometry resources; ",labels.size()," native labels; ",cams.size()," exact camera rows")
 scene.free();g.world=null;g.free();quit()
