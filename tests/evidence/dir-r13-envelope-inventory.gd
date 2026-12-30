extends SceneTree
const G=preload("res://game.gd")
const T=preload("res://trial_runtime.gd")
const W=preload("res://realm_world.gd")
const S=W.Sim
const Reach=preload("res://reach_art.gd")
const Store=preload("res://realm_store.gd")
const Protocol=preload("res://trial_protocol.gd")
const Ground=preload("res://ground_cover.gd")
const Land=S.Land
const TA=preload("res://tidewatch_art.gd")
const TSite=preload("res://tidewatch_sites.gd")
class FixtureGame extends G:
 func _ready():rng.seed=1001;volume=0.;ui=CanvasLayer.new();add_child(ui)
 func _process(_dt):pass
class FixtureRuntime extends T:
 func _ready():set_process(false)
 func local_id()->int:return 1
var g:G
var t:T
var world=W.new()
func _initialize():call_deferred("run")
func v(p:Vector3)->Array:return [p.x,p.y,p.z]
func transform_record(p:Transform3D)->Array:return [v(p.basis.x),v(p.basis.y),v(p.basis.z),v(p.origin)]
func box(p:AABB)->Array:return [v(p.position),v(p.end)]
func tri_count(m:Mesh)->int:return m.get_faces().size()/3
func mesh_record(n:MeshInstance3D)->Dictionary:
 var m=n.mesh
 var materials=[]
 for j in m.get_surface_count():
  var mat=n.get_active_material(j)
  var arr=m.surface_get_arrays(j)
  var info={"index":j,"material":mat.resource_name if mat else "","material_path":mat.resource_path if mat else "","vertex_count":arr[Mesh.ARRAY_VERTEX].size(),"index_count":arr[Mesh.ARRAY_INDEX].size() if arr[Mesh.ARRAY_INDEX]!=null else 0,"uv_count":arr[Mesh.ARRAY_TEX_UV].size() if arr[Mesh.ARRAY_TEX_UV]!=null else 0}
  if mat is BaseMaterial3D:
   info["opaque"]=mat.transparency==BaseMaterial3D.TRANSPARENCY_DISABLED
   info["albedo_texture"]=mat.albedo_texture.resource_path if mat.albedo_texture else ""
   info["normal_texture"]=mat.normal_texture.resource_path if mat.normal_texture else ""
   info["roughness_texture"]=mat.roughness_texture.resource_path if mat.roughness_texture else ""
   info["metal_texture"]=mat.metallic_texture.resource_path if mat.metallic_texture else ""
   info["emission"]=mat.emission_enabled
   info["albedo_size"]=[mat.albedo_texture.get_width(),mat.albedo_texture.get_height()] if mat.albedo_texture else [0,0]
   info["normal_size"]=[mat.normal_texture.get_width(),mat.normal_texture.get_height()] if mat.normal_texture else [0,0]
   info["roughness_size"]=[mat.roughness_texture.get_width(),mat.roughness_texture.get_height()] if mat.roughness_texture else [0,0]
   info["metal_size"]=[mat.metallic_texture.get_width(),mat.metallic_texture.get_height()] if mat.metallic_texture else [0,0]
   info["rgba"]=[mat.albedo_color.r,mat.albedo_color.g,mat.albedo_color.b,mat.albedo_color.a]
   info["roughness"]=mat.roughness
   info["metallic"]=mat.metallic
   info["cull_mode"]=mat.cull_mode
   info["texture_filter"]=mat.texture_filter
  materials.append(info)
 return {"name":String(n.name),"path":m.resource_path,"transform":transform_record(n.global_transform),"bounds":box(n.global_transform*n.get_aabb()),"surfaces":m.get_surface_count(),"triangles":tri_count(m),"materials":materials,"visibility_end":n.visibility_range_end,"shadow":n.cast_shadow}
func run():
 var file="user://r13-envelope-no-live-v17.json";var ledger=Store.new()
 if not Store.atomic_json(file,{"version":17,"profiles":{}}) or not ledger.open(file):quit(2);return
 var h=ledger.create("R13 envelope",0,0)
 if not world.add_player(1,"R13 envelope",0,0):quit(2);return
 world.apply_profile(world.players[1],h.profile)
 world.step()
 g=FixtureGame.new();root.add_child(g);t=FixtureRuntime.new(g);g.trial=t;g.add_child(t)
 t.sim=world;t.wants_realm=true;t.realm_build=3257;t.hosting=true;t.running=true;t.joined=true;t.enter_world();t.distance=10.
 var f=world.snapshot_for(1);f.story=world.players[1].story.duplicate()
 var d=Protocol.decode(Protocol.encode(f,true),true,true)
 for k in ["story","chart","broad","provinces","towns","camp_hearths"]:d[k]=f[k]
 t.hosting=false;t.receive_local(d);t.hosting=true;g.clock+=1./60.;t.render(1./60.);await process_frame
 if not t.zone_outpost or g.cam==null:quit(3);return
 var ground=g.world.find_child("BasinGround",true,false) as MeshInstance3D
 if ground==null or ground.mesh==null or ground.mesh.get_surface_count()!=1:quit(4);return
 var arr=ground.mesh.surface_get_arrays(0)
 var verts:PackedVector3Array=arr[Mesh.ARRAY_VERTEX]
 var colors:PackedColorArray=arr[Mesh.ARRAY_COLOR]
 var normals:PackedVector3Array=arr[Mesh.ARRAY_NORMAL]
 if verts.size()!=colors.size():quit(5);return
 # Extract true native vertex colors and heights in proposed authoring extent.
 # Shader input remains exact; no visual modification, no new geometry.
 var lattice=[]
 for i in verts.size():
  var p:Vector3=ground.global_transform*verts[i]
  if p.x< -32.01 or p.x>248.01 or p.z< -32.01 or p.z>96.01:continue
  var q=Vector3(p.x,0,p.z)
  var c=colors[i]
  var dist=Land.Wild.Trails.nearest(q,12.)
  lattice.append([p.x,p.y,p.z,c.r,c.g,c.b,c.a,dist,Ground.protected(q),v(normals[i])])
 var anchors=[]
 for n in g.world.find_children("TidewatchStream","Node3D",true,false):
  if n.get_script()!=TA:continue
  var entry={"asset":TA.MODELS[n.asset_index],"anchor":transform_record(n.global_transform),"near":[],"far":[]}
  for far in [false,true]:
   # exact loaded resources; scope forced solely for inventory, no changed live scene.
   n.change_model(far)
   if not is_instance_valid(n.model):quit(6);return
   for m in n.model.find_children("*","MeshInstance3D",true,false):
    if m.mesh!=null:entry["far" if far else "near"].append(mesh_record(m))
  anchors.append(entry)
 var tile_info={"count_vertices":verts.size(),"triangles":tri_count(ground.mesh),"bounds":box(ground.global_transform*ground.get_aabb()),"path":str(g.world.get_path_to(ground)),"shader":ground.material_override.shader.resource_path,"lattice":lattice}
 var boxes=[]
 for r in TSite.BOXES:boxes.append([r.position.x+TSite.SITE.x,r.position.y+TSite.SITE.z,r.end.x+TSite.SITE.x,r.end.y+TSite.SITE.z])
 var r={"scope":"exact frozen 3257 resource mount + retained R12 final client WIP; headless inventory, no new renderable assets, no player visibility/performance acceptance","terrain":tile_info,"architecture":anchors,"tidewatch_boxes":boxes,"trail_width":Land.Wild.Trails.WIDTH,"camera_fov":g.cam.fov,"camera_near":g.cam.near}
 var f_out=FileAccess.open(OS.get_environment("QA_SHOTS")+"/inventory.json",FileAccess.WRITE);f_out.store_string(JSON.stringify(r));f_out.close()
 print("R13 native terrain lattice ",lattice.size()," anchor count ",anchors.size()," terrain vertices ",verts.size()," triangles ",tile_info.triangles)
 quit(0)
