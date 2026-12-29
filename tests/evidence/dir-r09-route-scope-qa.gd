extends SceneTree
const Game=preload("res://game.gd")
const Runtime=preload("res://trial_runtime.gd")
const World=preload("res://realm_world.gd")
const Store=preload("res://realm_store.gd")
const Story=preload("res://realm_story.gd")
const Protocol=preload("res://trial_protocol.gd")
const Sim=preload("res://trial_sim.gd")
const Atlas=preload("res://realm_atlas.gd")
const Receipt=preload("res://realm_locomotion_receipt.gd")
class FixtureGame extends Game:
 func _ready():
  rng.seed=1001;volume=0.;ui=CanvasLayer.new();add_child(ui)
 func _process(_dt):pass
class FixtureRuntime extends Runtime:
 func _ready():set_process(false)
 func local_id()->int:return 1
var world=World.new()
var ledger=Store.new()
var hashes={}
var g:Node3D
var t:Node
var out=OS.get_environment("QA_SHOTS")
var stock=false
var rows=[]
var events=[]
var failures=[]
var stage=""
var peer_seq=0
var peer_action_seq=0
var phase_index=0
var result={}
var keys_by_id={}
var ids={}
var peer_active=true
var last_hp={}
var last_action={}
var accepted={}
var previous_display={}
var mover_id=1
const SIM_DT=.05
const RENDER_DT=1./60.
const INPUT_KEYS=[KEY_W,KEY_A,KEY_S,KEY_D]
const DIRS=[["W",[KEY_W],Vector2(0,-1)],["S",[KEY_S],Vector2(0,1)],["A",[KEY_A],Vector2(-1,0)],["D",[KEY_D],Vector2(1,0)],["WA",[KEY_W,KEY_A],Vector2(-1,-1)],["SD",[KEY_S,KEY_D],Vector2(1,1)],["WD",[KEY_W,KEY_D],Vector2(1,-1)],["SA",[KEY_S,KEY_A],Vector2(-1,1)]]
func _initialize():call_deferred("run")
func v(p:Vector3)->Array:return [p.x,p.y,p.z]
func need(ok:bool,msg:String):
 if not ok:failures.append(msg);push_error(msg)
func event(kind:String,detail):
 events.append({"tick":world.tick,"stage":stage,"kind":kind,"detail":detail});print("EVENT ",JSON.stringify(events.back()))
func tx(id:int,op:String)->Dictionary:return ledger.transact(hashes[id],op) if hashes.has(id) else {}
func key(code:int,down:bool):
 var e=InputEventKey.new();e.keycode=code;e.physical_keycode=code;e.pressed=down
 if code in INPUT_KEYS:Input.parse_input_event(e);Input.flush_buffered_events()
 else:t.input_event(e)
func tap(code:int):key(code,true);key(code,false)
func keys(codes:Array):
 for k in INPUT_KEYS:key(k,k in codes)

# Same accepted packet used for the bound local PAX and the remote PAX.
# The peer is an isolated authority actor, not an actual second Windows home.
func snap():
 var f=world.snapshot_for(1)
 f.story=world.players[1].story.duplicate()
 var d=Protocol.decode(Protocol.encode(f,true),true,true)
 need(not d.is_empty(),"exact compact recipient decode")
 if d.is_empty():return
 for k in ["story","chart","broad","provinces","towns","camp_hearths"]:d[k]=f[k]
 accepted=d.duplicate(true)
 t.hosting=false;t.receive_local(d);t.hosting=true

func render_one(sub:int):
 t.last_snapshot_age=float(sub)*RENDER_DT
 g.clock+=RENDER_DT;t.render(RENDER_DT)
 for id in [1,2]:
  if not t.player_art.has(id):continue
  var a=t.player_art[id]
  a.set_process(false);a.move_pose(RENDER_DT);a.anim.advance(RENDER_DT)
  var p=accepted.players[id]
  var d=a.get_meta("dodge_display").diagnostic()
  rows.append({"stage":stage,"tick":world.tick,"sub":sub,"id":id,"p":v(p.p),"fx":v(p.fx),"action":p.action,"serial":p.action_id,"dodge_cd":p.dodge,"display":v(a.position),"driver":d,"pose_skill":a.pose.skill,"pose_elapsed":a.pose.elapsed,"pose_duration":a.pose.duration,"clip":a.anim.current_animation,"rate":a.anim.speed_scale})
func step(do_render:=true, subs:=3):
 t.send_move(t.player_move())
 if world.players.has(2):
  peer_seq+=1
  need(world.movement(2,peer_seq,Vector2.ZERO),"remote input accepted")
 world.step()
 if not do_render:return
 snap()
 for sub in range(subs):render_one(sub)
func hold(name:String,n:int):
 stage=name
 for i in range(n):step()
func get_driver(id:int):return t.player_art[id].get_meta("dodge_display")
func send_both():
 keys([KEY_D]);tap(KEY_SHIFT);keys([])
 if world.players.has(2):
  peer_action_seq+=1
  need(world.action(2,peer_action_seq,Sim.CombatInput.dodge_code(Vector2(-1,0))),"remote directional dodge action queued")
func pos_xz(p:Vector3)->Vector2:return Vector2(p.x,p.z)
func settled(id:int):
 var a=t.player_art[id]
 var d=get_driver(id)
 need(d.active_serial==-1 and a.pose.elapsed>=a.pose.duration and a.anim.current_animation=="Idle","hero %d full recovery and idle"%id)
 need(pos_xz(a.position).distance_to(pos_xz(world.players[id].p))<.035,"hero %d settles to authority"%id)
func describe(n:Node3D,depth:int)->Dictionary:
 var d={"name":str(n.name),"class":n.get_class(),"local":v(n.position),"world":v(n.global_position)}
 if n is MeshInstance3D and n.mesh!=null:
  var box=n.get_aabb()
  d["aabb"]=[v(box.position),v(box.size)];d["surfaces"]=n.mesh.get_surface_count()
 if n is Label3D:d["label"]=n.text
 if depth>0:
  d["children"]=[]
  for c in n.get_children():
   if c is Node3D:d.children.append(describe(c,depth-1))
 return d
func scene_contract():
 var a=t.outpost_art
 event("outpost map keys",a.keys())
 var candidates=[]
 for k in a:
  var n=a[k]
  if n is Node3D and (n.global_position.distance_to(Sim.WORKSHOP)<9. or n.global_position.distance_to(Vector3(-8,0,11))<3. or n.global_position.distance_to(Vector3(184,0,58))<5.):
   candidates.append({"key":k,"scene":describe(n,3)})
 # Exact live-mounted stage roots; scan labels and meshes near actual workshop.
 var roots=[]
 var queue:Array=[g]
 while not queue.is_empty():
  var node=queue.pop_back()
  for c in node.get_children():queue.append(c)
  if not node is Node3D:continue
  var p:Vector3=node.global_position
  if node is Label3D and (p.distance_to(Sim.WORKSHOP)<9. or p.distance_to(Vector3(184,0,58))<8.):roots.append(describe(node,0))
  elif node is MeshInstance3D and p.distance_to(Sim.WORKSHOP)<3.5:roots.append(describe(node,0))
 result["scene_contract"]={"workshop":v(Sim.WORKSHOP),"use_reach":Sim.USE_REACH,"entries":candidates,"nearby_mesh_and_labels":roots}
 event("forge probe",{"workshop":v(Sim.WORKSHOP),"reach":Sim.USE_REACH,"entries":candidates.size(),"nearby":roots.size()})
func start_session():
 t.sim=world;t.wants_realm=true;t.realm_build=3257;t.hosting=true;t.running=true;t.joined=true;t.enter_world();t.yaw=0.;t.distance=10.
func admit(id:int,profile:Dictionary):
 need(world.add_player(id,"R09 QA "+str(id),0,0),"hero admitted "+str(id))
 world.apply_profile(world.players[id],profile)
 world.players[id].regional_quests=true
 # pad used only to isolate the motion regression from route combat.
 world.players[id].p=Vector3(80,0,28+float(id-1)*4.5)

func mesh_stats(m:MeshInstance3D)->Dictionary:
 var d=describe(m,0)
 d["parent"]=str(m.get_parent().name)
 d["basis"]=[v(m.global_basis.x),v(m.global_basis.y),v(m.global_basis.z)]
 var box=m.global_transform*m.get_aabb()
 d["world_bounds"]=[v(box.position),v(box.end)]
 d["triangles"]=m.mesh.get_faces().size()/3
 d["materials"]=[]
 for i in range(m.mesh.get_surface_count()):
  var mat=m.get_active_material(i)
  var r={"class":mat.get_class() if mat!=null else "null","name":mat.resource_name if mat!=null else ""}
  if mat is BaseMaterial3D:
   r.merge({"color":mat.albedo_color.to_html(),"metallic":mat.metallic,"roughness":mat.roughness,"albedo_texture":mat.albedo_texture!=null,"normal_texture":mat.normal_texture!=null,"orm_texture":mat.roughness_texture!=null})
  d.materials.append(r)
 return d
func trace(line:Array)->Dictionary:
 var total=0.;var min_step=1.;var failures_at=[]
 for i in range(1,line.size()):
  var a:Vector3=line[i-1];var b:Vector3=line[i]
  var n=maxi(1,ceili(a.distance_to(b)/.15))
  var old=a
  for j in range(1,n+1):
   var p=a.lerp(b,float(j)/n)
   var next=Sim.static_walk(old,p-old,"outpost",.55)
   var error=pos_xz(next).distance_to(pos_xz(p))
   if error>.01:
    if failures_at.size()<8:failures_at.append({"point":v(p),"error":error})
    min_step=minf(min_step,1.-error)
   total+=old.distance_to(p);old=p
 return {"distance":total,"clear":failures_at.is_empty(),"first_obstructions":failures_at}
func run():
 var path="user://r09-stock-probe-v17.json"
 if not Store.atomic_json(path,{"version":17,"profiles":{}}) or not ledger.open(path):quit(2);return
 var h=ledger.create("R09 scope",0,0);hashes[1]=h.hash
 admit(1,h.profile);world.realm_transact=tx
 g=FixtureGame.new();root.add_child(g);t=FixtureRuntime.new(g);g.trial=t;g.add_child(t)
 start_session();hold("isolated scope scene at retained pad",12)
 var all_mesh=[]
 var labels=[]
 var queue:Array=[g]
 var forge:Label3D
 var guide:Label3D
 while not queue.is_empty():
  var n=queue.pop_back()
  for c in n.get_children():queue.append(c)
  if n is MeshInstance3D and n.mesh!=null and n.is_visible_in_tree():all_mesh.append(n)
  if n is Label3D:
   if n.text.contains("Conduit forge"):forge=n
   elif n.text.contains("Lost Wayfarer"):guide=n
   if n.global_position.distance_to(Vector3(14,0,24))<15.:labels.append(describe(n,0))
 need(forge!=null and guide!=null,"actual native label roots")
 if forge==null or guide==null:quit(6);return
 var core=[]
 var props=[]
 var station_root=forge.get_parent()
 var guide_root=guide.get_parent()
 for m in all_mesh:
  var p=m.global_position
  if p.x==8. and p.z==11. and p.y>.2 and p.y<2.65:core.append(mesh_stats(m))
  elif p.distance_to(Vector3(8,0,11))<3. and p.y>0. and p.y<4.:props.append(mesh_stats(m))
 var guide_mesh=[]
 for m in guide_root.find_children("*","MeshInstance3D",true,false):
  if m.mesh!=null:guide_mesh.append(mesh_stats(m))
 var route_points=[
 ["arrival_to_accept",[Vector3(-4.5,0,13),Vector3(-5.715541,0,12.305406)]],
 ["accept_to_gather1",[Vector3(-5.715541,0,12.305406),Vector3(-6.685211,0,4.525601)]],
 ["gather1_to_gather2",[Vector3(-6.685211,0,4.525601),Vector3(-5.401501,0,-3.492283)]],
 ["gather2_to_gather3",[Vector3(-5.401501,0,-3.492283),Vector3(2.492324,0,-5.395420)]],
 ["gather3_to_forge",[Vector3(2.492324,0,-5.395420),Vector3(7.217979,0,8.672054)]],
 ["forge_to_deliver",[Vector3(7.217979,0,8.672054),Vector3(-5.513914,0,10.619697)]],
 ["delivery_to_first_exit_turn",[Vector3(-5.513914,0,10.619697),Vector3(14,0,24)]]
 ]
 var clearance=[]
 for p in route_points:clearance.append({"name":p[0],"endpoints":[v(p[1][0]),v(p[1][1])],"clearance":trace(p[1])})
 # Conservative native mesh-world AABB rays, NOT rendering/visibility acceptance.
 # Ignore very thin ground/surface boxes and the named subject's own root.
 var rays=[]
 for spec in [
  ["arrival facing Ilyra",Vector3(-4.5,0,13),Vector3(-8,1.55,11),t.outpost_art.steward],
  ["third deposit facing forge",Vector3(2.492324,0,-5.395420),Vector3(8,1.35,11),station_root],
  ["craft approach facing forge",Vector3(7.217979,0,8.672054),Vector3(8,1.35,11),station_root],
  ["after delivery toward exit turn",Vector3(-5.513914,0,10.619697),Vector3(14,1.5,24),null],
  ["guide approach facing guide",Vector3(182.136948,0,58.123138),Vector3(184,1.55,58),guide_root]
 ]:
  var pos:Vector3=spec[1];var goal:Vector3=spec[2]
  var heading=pos_xz(goal-pos).normalized()
  var eye=pos-Vector3(heading.x,0,heading.y)*10.+Vector3.UP*5.2
  var hits=[]
  for m in all_mesh:
   if spec[3]!=null and (spec[3]==m or spec[3].is_ancestor_of(m)):continue
   var b=m.global_transform*m.get_aabb()
   if b.size.y<.25:continue
   if b.intersects_segment(eye,goal)!=null:
    if hits.size()<20:hits.append({"name":str(m.name),"center":v(b.get_center()),"bounds":[v(b.position),v(b.end)]})
  rays.append({"name":spec[0],"camera":v(eye),"target":v(goal),"hit_sample":hits,"not_rendered":true})
 var total_tri=0;var total_surface=0
 for m in core:total_tri+=m.triangles;total_surface+=m.surfaces
 need(core.size()==5 and total_tri==296 and total_surface==5,"exact five stock core mesh/triangle/surface budget")
 result={"scope":"actual mounted native stock source structural only; conservative clearance and AABB, no rendered image or motion acceptance","forge":{"label":describe(forge,0),"parent":describe(station_root,0),"core":core,"triangles":total_tri,"surfaces":total_surface,"other_protected":props},"guide":{"label":describe(guide,0),"parent":describe(guide_root,0),"meshes":guide_mesh,"skeletons":guide_root.find_children("*","Skeleton3D",true,false).size(),"animations":guide_root.find_children("*","AnimationPlayer",true,false).size()},"clearance":clearance,"camera_rays":rays,"exit_labels":labels,"failures":failures}
 var f=FileAccess.open(out+"/scope.json",FileAccess.WRITE);f.store_string(JSON.stringify(result,"  "));f.close()
 print("R09 ROUTE SCOPE ",JSON.stringify({"core":core.size(),"tri":total_tri,"surfaces":total_surface,"guide_mesh":guide_mesh.size(),"clearance":clearance,"rays":rays.map(func(x):return {"name":x.name,"hit_count":x.hit_sample.size()})}))
 t.running=false;quit(0 if failures.is_empty() else 6)
