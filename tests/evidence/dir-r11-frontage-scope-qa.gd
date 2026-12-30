extends SceneTree
const Game=preload("res://game.gd")
const Runtime=preload("res://trial_runtime.gd")
const World=preload("res://realm_world.gd")
const Store=preload("res://realm_store.gd")
const Sim=preload("res://trial_sim.gd")
const Sites=preload("res://settlement_sites.gd")
const Tide=preload("res://tidewatch_sites.gd")
const Protocol=preload("res://trial_protocol.gd")
class FixtureGame extends Game:
 func _ready():rng.seed=1001;volume=0.;ui=CanvasLayer.new();add_child(ui)
 func _process(_dt):pass
class FixtureRuntime extends Runtime:
 func _ready():set_process(false)
 func local_id()->int:return 1
var g:Node3D
var t:Node
var world=World.new()
var out=OS.get_environment("QA_SHOTS")
var failures=[]
var rows=[]
func _initialize():call_deferred("run")
func v(p:Vector3)->Array:return [p.x,p.y,p.z]
func arr(p:Array)->Vector3:return Vector3(float(p[0]),float(p[1]),float(p[2]))
func xf(a:Transform3D)->Array:return [v(a.origin),v(a.basis.x),v(a.basis.y),v(a.basis.z)]
func xy(a:Vector3)->Vector2:return Vector2(a.x,a.z)
func need(ok:bool,n:String):
 if not ok:failures.append(n);push_error(n)
func box(a:AABB)->Array:return [v(a.position),v(a.end)]
func bounds_for(model:Node3D)->Dictionary:
 var count=0;var tris=0;var surfaces=0;var textures={};var mats={};var world_box=AABB();var initialized=false
 for m in model.find_children("*","MeshInstance3D",true,false):
  if m.mesh==null:continue
  count+=1
  var shape=m.global_transform*m.get_aabb()
  world_box=world_box.merge(shape) if initialized else shape
  initialized=true
  for i in range(m.mesh.get_surface_count()):
   var mat=m.get_active_material(i);surfaces+=1
   tris+=(m.mesh.surface_get_array_index_len(i) if m.mesh.surface_get_array_index_len(i)>0 else m.mesh.surface_get_array_len(i))/3
   if mat is BaseMaterial3D:
    mats[str(mat.get_instance_id())]=mat.resource_path
    for tex in [mat.albedo_texture,mat.normal_texture,mat.roughness_texture,mat.metallic_texture,mat.ao_texture,mat.emission_texture]:
     if tex!=null:
      var key=tex.resource_path if not tex.resource_path.is_empty() else str(tex.get_instance_id())
      textures[key]=[tex.get_width(),tex.get_height()]
 return {"bounds":box(world_box),"meshes":count,"triangles":tris,"surfaces":surfaces,"material_count":mats.size(),"textures":textures}
func point_clearance(a:Vector2,route:Array)->float:
 var d=INF
 for i in range(1,route.size()):d=minf(d,a.distance_to(Geometry2D.get_closest_point_to_segment(a,route[i-1],route[i])))
 return d
func run():
 var input=OS.get_environment("QA_ROUTE")
 if FileAccess.get_sha256(input)!="a2ae537c536cd484ef277bb3f0234caa95d096c4069ef3995d975c0a7d54e822":quit(2);return
 var prior=JSON.parse_string(FileAccess.get_file_as_string(input))
 var route=[]
 # Reuse actual previously earned accepted R64 route, NOT a synthetic
 # new journey or claimed continuous player camera. Recorded every 20 ticks.
 for r in prior.rows:
  if r.tick>=620 and r.tick<=1080:route.append({"tick":r.tick,"p":r.p,"stage":"accepted R64 sample"})
 for e in prior.events:
  if e.kind=="story E" and e.data.has("p"):route.append({"tick":e.tick,"p":e.data.p,"stage":e.data.route})
 route.sort_custom(func(a,b):return a.tick<b.tick)
 var pts=[]
 for r in route:pts.append(xy(arr(r.p)))
 var sweep=[];var length=0.
 for i in range(1,route.size()):
  var a=arr(route[i-1].p);var b=arr(route[i].p);var n=maxi(1,ceili(a.distance_to(b)/.15));var blocks=0;var first=[]
  var old=a
  for j in range(1,n+1):
   var p=a.lerp(b,float(j)/n);var got=Sim.static_walk(old,p-old,"outpost",.55)
   if xy(got).distance_to(xy(p))>.01:
    blocks+=1
    if first.size()<4:first.append(v(p))
   old=p
  length+=a.distance_to(b)
  sweep.append({"from":route[i-1].tick,"to":route[i].tick,"length":a.distance_to(b),"blocked":blocks,"first":first})
 # Instantiate actual world scene from exact packs at retained site; no
 # new geometry, no player quest grant, no gameplay replay.
 var file="user://r11-scope-v17.json";var ledger=Store.new()
 if not Store.atomic_json(file,{"version":17,"profiles":{}}) or not ledger.open(file):quit(2);return
 var h=ledger.create("R11 scope",0,0)
 need(world.add_player(1,"R11 scope",0,0),"actual actor")
 world.apply_profile(world.players[1],h.profile)
 world.players[1].p=Vector3(182.136947631836,0,58.1231384277344)
 world.step()
 g=FixtureGame.new();root.add_child(g);t=FixtureRuntime.new(g);g.trial=t;g.add_child(t)
 t.sim=world;t.wants_realm=true;t.realm_build=3257;t.hosting=true;t.running=true;t.joined=true;t.enter_world();t.distance=10.
 var f=world.snapshot_for(1);f.story=world.players[1].story.duplicate()
 var d=Protocol.decode(Protocol.encode(f,true),true,true)
 for k in ["story","chart","broad","provinces","towns","camp_hearths"]:d[k]=f[k]
 t.hosting=false;t.receive_local(d);t.hosting=true;g.clock+=1./60.;t.render(1./60.);await process_frame
 var anchors=[]
 for n in g.find_children("TidewatchStream","Node3D",true,false):
  if n.global_position.x<140. or n.global_position.x>240. or n.global_position.z<30. or n.global_position.z>100.:continue
  var z={"index":n.asset_index,"root_name":n.name,"world":xf(n.global_transform),"parent_world":xf(n.get_parent().global_transform),"old_dist":n.distant,"old_loaded":is_instance_valid(n.model)}
  n.change_model(false)
  if not is_instance_valid(n.model):need(false,"near exact model");continue
  z.near=bounds_for(n.model)
  n.change_model(true)
  if not is_instance_valid(n.model):need(false,"far exact model");continue
  z.far=bounds_for(n.model)
  if z.old_loaded:n.change_model(z.old_dist)
  else:n.unload_model()
  anchors.append(z)
 need(anchors.size()==11,"ten stock frontage roots and one stock signal tower")
 var labels=[]
 for n in g.find_children("*","Label3D",true,false):
  var p=n.global_position
  if p.x>=140. and p.x<=240. and p.z>=20. and p.z<=100.:labels.append({"label":n.text,"world":v(p),"parent":str(n.get_parent().name)})
 var circles=[]
 for c in Sites.tidewatch_obstacles():circles.append({"center":[Tide.SITE.x+c.x,Tide.SITE.z+c.z],"radius":c.y})
 var rects=[]
 for r in Tide.BOXES:rects.append([[Tide.SITE.x+r.position.x,Tide.SITE.z+r.position.y],[Tide.SITE.x+r.end.x,Tide.SITE.z+r.end.y]])
 # 16.1m horizontal margin encloses all nominal 5-15m orbits, even the
 # optional +3m shoulder, plus conservative .55m actor/eye margin.
 # This is a proposed EXTRA-VISUAL exclusion, not a new collision rule.
 var patch_candidates=[]
 for p in [Vector2(124,15),Vector2(136,18),Vector2(148,18),Vector2(160,12),Vector2(195,31),Vector2(224,36),Vector2(232,54),Vector2(236,72),Vector2(222,92),Vector2(204,95),Vector2(184,98),Vector2(162,86),Vector2(143,78)]:
  var dmin=point_clearance(p,pts);var heights=[]
  for off in [Vector2(-3,-3),Vector2(-3,3),Vector2(3,-3),Vector2(3,3),Vector2.ZERO]:heights.append(t.realm_height(Vector3(p.x+off.x,0,p.y+off.y)))
  patch_candidates.append({"center":[p.x,p.y],"route_centerline_distance":dmin,"6m_square_min_margin_bound":dmin-sqrt(18.),"outside_all_yaw_camera_exclusion":dmin-sqrt(18.)>16.1,"terrain_height_corner_center":heights,"status":"proposal sample only, other free exploration actions/terrain/collision not validated"})
 var sums={}
 for kind in ["near","far"]:
  var tris=0;var surfaces=0;var mesh=0;var textures={}
  for z in anchors:
   tris+=z[kind].triangles;surfaces+=z[kind].surfaces;mesh+=z[kind].meshes
   textures.merge(z[kind].textures)
  var pixels=0
  for size in textures.values():pixels+=size[0]*size[1]
  sums[kind]={"triangles":tris,"surfaces":surfaces,"meshes":mesh,"unique_texture_keys":textures.size(),"rgba8_mip_est_mib":float(pixels)*4.*4./3./1048576.,"scope":"all eleven stock roots, not frustum submission/FPS; per family reuse textures"}
 var report={"scope":"stock exact 3257 native mounted structural assessment of later actual accepted journey samples, provisional connected scope only; no gameplay or new placements","old_route_sha256":FileAccess.get_sha256(input),"route":route,"sampled_chord_length":length,"authority_sweep":sweep,"camera_exclusion_margin_m":16.1,"camera_zoom":[5,15],"pitch_range":[1.35,11],"body_radius":.55,"actual_labels":labels,"stock_collision_circles":circles,"stock_collision_rects":rects,"root_models":anchors,"stock_budget":sums,"proposal_sample_centers":patch_candidates,"failures":failures}
 var fileout=FileAccess.open(out+"/frontage.json",FileAccess.WRITE);fileout.store_string(JSON.stringify(report,"  "));fileout.close()
 print("R11 FRONTAGE ",JSON.stringify({"root_count":anchors.size(),"length":length,"sweep_blocked":sweep.filter(func(x):return x.blocked>0),"budget":sums,"failures":failures}))
 t.running=false;quit(0 if failures.is_empty() else 6)
