extends SceneTree
const Game=preload("res://game.gd")
const Runtime=preload("res://trial_runtime.gd")
const World=preload("res://realm_world.gd")
const Store=preload("res://realm_store.gd")
const Sim=preload("res://trial_sim.gd")
const Protocol=preload("res://trial_protocol.gd")
const Wayfinder=preload("res://realm_wayfinder.gd")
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
var groups=[]
var ignored=[]
var mesh_count=0
var mm_count=0
func _initialize():call_deferred("run")
func v(p:Vector3)->Array:return [p.x,p.y,p.z]
func arr(p:Array)->Vector3:return Vector3(float(p[0]),float(p[1]),float(p[2]))
func box(a:AABB)->Array:return [v(a.position),v(a.end)]
func aabb(a:Array)->AABB:return AABB(arr(a[0]),arr(a[1])-arr(a[0]))
func xz(a:AABB,b:AABB)->bool:
 return a.position.x<=b.end.x and a.end.x>=b.position.x and a.position.z<=b.end.z and a.end.z>=b.position.z
func add_stock(a:AABB,key:String,kind:String):
 if not xz(a,AABB(Vector3(133,-100,25),Vector3(91,200,95))):return
 if a.size.x>70. or a.size.z>70.:
  if ignored.size()<100:ignored.append({"key":key,"bounds":box(a)})
  return
 if a.size.y<.65:return
 for group in groups:
  if not xz(a,group.aabb):continue
  var hits=[]
  for i in range(group.parts.size()):
   var p=group.parts[i]
   if a.intersects(p.box):hits.append(p.name)
  if not hits.is_empty():
   group.overlap.append({"key":key,"kind":kind,"bounds":box(a),"parts":hits})
func run():
 var plan_file=OS.get_environment("QA_PLAN")
 if FileAccess.get_sha256(plan_file)!="41601898d3b572998c87a46ee4d6b2a802f68659e45537f443a41849a0b21b65":quit(2);return
 var plan=JSON.parse_string(FileAccess.get_file_as_string(plan_file))
 var scope_file=OS.get_environment("QA_ROUTE")
 if FileAccess.get_sha256(scope_file)!="bd0b975f53198f6fb9d33799a50fbca2b369fc08b5ca1be78bd7750bc0592b3d":quit(2);return
 var scope=JSON.parse_string(FileAccess.get_file_as_string(scope_file))
 var route=scope.route
 var wparts=[]
 for p in plan.furniture.props:wparts.append({"name":p.name,"box":aabb(p.world_aabb)})
 groups.append({"id":"W01","aabb":aabb(plan.furniture.bounds),"parts":wparts,"overlap":[]})
 for r in plan.trees:
  var parts=[]
  for p in r.parts:parts.append({"name":str(p.source_instance_id),"box":aabb(p.bounds)})
  groups.append({"id":r.id,"aabb":aabb(r.world_bounds),"parts":parts,"overlap":[],"root":arr(r.proposed_root_xyz)})
 # Actual exact isolated scene, not proposed objects / no new authority.
 var file="user://r11-proposal-v17.json";var ledger=Store.new()
 if not Store.atomic_json(file,{"version":17,"profiles":{}}) or not ledger.open(file):quit(2);return
 var h=ledger.create("R11 envelope",0,0)
 if not world.add_player(1,"R11 envelope",0,0):quit(2);return
 world.apply_profile(world.players[1],h.profile)
 world.players[1].p=Vector3(182.136947631836,0,58.1231384277344)
 world.step()
 g=FixtureGame.new();root.add_child(g);t=FixtureRuntime.new(g);g.trial=t;g.add_child(t)
 t.sim=world;t.wants_realm=true;t.realm_build=3257;t.hosting=true;t.running=true;t.joined=true;t.enter_world();t.distance=10.
 var f=world.snapshot_for(1);f.story=world.players[1].story.duplicate()
 var d=Protocol.decode(Protocol.encode(f,true),true,true)
 for k in ["story","chart","broad","provinces","towns","camp_hearths"]:d[k]=f[k]
 t.hosting=false;t.receive_local(d);t.hosting=true;g.clock+=1./60.;t.render(1./60.);await process_frame
 if not t.zone_outpost or g.cam==null:quit(3);return
 var bounds=Wayfinder.extent(Wayfinder.zone(t.frame.phase))
 var scene_root=g.world
 for node in scene_root.find_children("*","MeshInstance3D",true,false):
  if node.mesh==null:continue
  mesh_count+=1
  add_stock(node.global_transform*node.get_aabb(),str(node.get_path()),"mesh")
 for node in scene_root.find_children("*","MultiMeshInstance3D",true,false):
  if node.multimesh==null or node.multimesh.mesh==null or node.multimesh.transform_format!=MultiMesh.TRANSFORM_3D:continue
  var m=node.multimesh;var a=m.mesh.get_aabb()
  for idx in range(m.instance_count):
   mm_count+=1
   add_stock(node.global_transform*m.get_instance_transform(idx)*a,str(node.get_path())+"#"+str(idx),"multimesh")
 var group_report=[]
 for gr in groups:
  var a:AABB=gr.aabb;var samples=[]
  var nx=maxi(1,ceili(a.size.x/.5));var nz=maxi(1,ceili(a.size.z/.5))
  for ix in range(nx+1):
   for iz in range(nz+1):
    var p=Vector3(a.position.x+a.size.x*ix/nx,0,a.position.z+a.size.z*iz/nz)
    var y=t.realm_height(p)
    # Check present authority's horizontal ground advance, not a new
    # collider, free exploration proof or an actual human navigation run.
    var delta=Vector3(.15,0,0)
    var got=Sim.static_walk(p,delta,"outpost",.55)
    samples.append({"p":[p.x,y,p.z],"positive_x_step_blocked":Vector2(got.x-p.x-.15,got.z-p.z).length()>.01})
  var rr={"id":gr.id,"bounds":box(a),"stock_part_bound_overlaps":gr.overlap,"height_samples":samples}
  if gr.has("root"):rr.root=v(gr.root);rr.root_native_y=t.realm_height(gr.root)
  group_report.append(rr)
 # Sample the earlier actual chord chain at <=1m. Include all actual E endpoints.
 # Replay orbit target/focus from current exact source; no state/input/presentation
 # claims: these are discrete static possible camera poses, not gameplay.
 var points=[]
 for i in range(1,route.size()):
  var a=arr(route[i-1].p);var b=arr(route[i].p)
  var n=maxi(1,ceili(a.distance_to(b)))
  var move=b-a
  var heading=atan2(-move.x,-move.z)
  for j in range(n):
   var p=a.lerp(b,float(j)/n);points.append({"p":v(p),"heading":heading,"tick":lerpf(route[i-1].tick,route[i].tick,float(j)/n),"stage":route[i-1].stage if j==0 else ""})
 points.append({"p":route[-1].p,"heading":points[-1].heading,"tick":route[-1].tick,"stage":route[-1].stage})
 var cameras=[]
 for i in range(points.size()):
  var r=points[i];var p=arr(r.p)
  for yaw_idx in range(25):
   var angle=float(yaw_idx)*TAU/24. if yaw_idx<24 else float(r.heading)
   for zoom in [5.,10.,15.]:
    for pitch in [1.35,3.,5.2,11.]:
     # Stock ordinary orbit (no first-fight shoulder away from actual selected Shade).
     var target:Vector3=t.orbit_limit(p+Vector3(1.,pitch,zoom).rotated(Vector3.UP,angle),bounds)
     var arm=Vector2(target.x-p.x,target.z-p.z).length()
     if arm<zoom:target.y=p.y+maxf(3.,pitch*arm/zoom)
     target=t.orbit_limit(target,bounds)
     var focus=p+Vector3(0,1.5,-.5).rotated(Vector3.UP,angle)
     cameras.append([i,yaw_idx,angle,zoom,pitch,v(target),v(focus)])
 var report={"scope":"Exact 3257 headless native stock structure and discrete camera equation samples (not runtime mount, rendered footage, continuous orbit, or target GPU performance)","plan_sha":FileAccess.get_sha256(plan_file),"route_scope_sha":FileAccess.get_sha256(scope_file),"mesh_records_checked":mesh_count,"multimesh_instance_records_checked":mm_count,"ignored_large_mesh_bounds_in_region":ignored,"group_report":group_report,"route_points":points,"camera_records":cameras,"camera_fov":g.cam.fov,"camera_near":g.cam.near}
 var fileout=FileAccess.open(out+"/native.json",FileAccess.WRITE);fileout.store_string(JSON.stringify(report));fileout.close()
 print("R11 NATIVE SCOPE ",JSON.stringify({"groups":group_report.map(func(a):return [a.id,a.stock_part_bound_overlaps.size(),a.height_samples.size()]),"meshes":mesh_count,"multimesh":mm_count,"camera_records":cameras.size(),"route_points":points.size(),"fov":g.cam.fov}))
 t.running=false;quit(0)
