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
var scenario=OS.get_environment("QA_CASE")
var foe_id=-1
var rig_meta={}
var before_entry={}
var soles={}
var input_local=Vector2.ZERO
var input_peer=Vector2.ZERO
var stock=OS.get_environment("QA_BASELINE")=="1"
var rows=[]
var events=[]
var failures=[]
var stage=""
var peer_seq=0
var peer_action_seq=0
var phase_index=0
var peer_active=true
var last_hp={}
var last_action={}
var accepted={}
var gate_rows=[]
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
 t.receive_local(d)
func pose_rows(a:Node3D,full:=false)->Dictionary:
 var r={}
 var b:Skeleton3D=a.bones
 for i in range(b.get_bone_count()):
  var name=b.get_bone_name(i)
  if not full and not (name.contains("Foot") or name.contains("Toe") or name.contains("Hand") or name.contains("Hips") or name.contains("Chest") or name.contains("Pelvis") or name.contains("Thigh") or name.contains("Shin")):continue
  var tr=b.get_bone_global_pose(i)
  var wp=b.to_global(tr.origin)
  var lp=b.get_bone_pose(i)
  var q=lp.basis.get_rotation_quaternion()
  r[name]={"world":v(wp),"ground_y":t.realm_height(wp),"joint_minus_terrain":wp.y-t.realm_height(wp),"local_pos":v(lp.origin),"local_q":[q.x,q.y,q.z,q.w]}
 return r
# Actual loaded original LOD0 body, bottom 20mm source vertices only.
# Evaluate the exact skin inverse binds and post-stock-modifier pose. No mesh,
# animation, player root, or authority changes; no renderer/contact solver claim.
func cache_soles(a:Node3D)->Dictionary:
 var mesh:MeshInstance3D
 for m in a.meshes:
  if str(m.name)=="PAX_Body_R2":mesh=m;break
 if not is_instance_valid(mesh) or mesh.skin==null:return {}
 var b:Skeleton3D=a.bones
 var skin=mesh.skin
 var binds=[]
 var indices=[]
 var names=[]
 for i in range(skin.get_bind_count()):
  var bn=skin.get_bind_name(i)
  var bi=b.find_bone(bn) if not bn.is_empty() else skin.get_bind_bone(i)
  if bi<0:return {}
  binds.append(skin.get_bind_pose(i));indices.append(bi);names.append(b.get_bone_name(bi))
 var ar=mesh.mesh.surface_get_arrays(0)
 var vs=ar[Mesh.ARRAY_VERTEX];var ws=ar[Mesh.ARRAY_WEIGHTS];var bs=ar[Mesh.ARRAY_BONES]
 if vs.is_empty() or ws.size()!=bs.size() or ws.size()%vs.size()!=0:return {}
 var n=int(ws.size()/vs.size())
 var verts=[]
 var counts=[0,0]
 for i in range(vs.size()):
  var point:Vector3=vs[i]
  if point.y>.020001:continue
  var inner=[]
  var lr=[0.,0.]
  var total=0.
  for j in range(n):
   var w:float=ws[i*n+j]
   if w<=0.:continue
   var bind:int=bs[i*n+j]
   var nm:String=names[bind]
   if nm.ends_with(".L"):lr[0]+=w
   if nm.ends_with(".R"):lr[1]+=w
   total+=w
   inner.append([bind,binds[bind]*point,w])
  if absf(total-1.)>.001 or maxf(lr[0],lr[1])<.5:return {}
  var side=0 if lr[0]>lr[1] else 1
  counts[side]+=1
  verts.append([i,side,inner])
 var rel=b.global_transform.affine_inverse()*mesh.global_transform
 if rel.origin.length()>.0001 or (rel.basis.x-Vector3.RIGHT).length()>.0001 or (rel.basis.y-Vector3.UP).length()>.0001 or (rel.basis.z-Vector3.BACK).length()>.0001:return {}
 return {"mesh":str(mesh.name),"mesh_resource":mesh.mesh.resource_path,"source_vertices":vs.size(),"candidate_counts":counts,"indices":indices,"verts":verts,"influences":n}
func actual_soles(a:Node3D,id:int)->Dictionary:
 if not soles.has(id):
  soles[id]=cache_soles(a)
  need(not soles[id].is_empty(),"actual original boot sole skin mapping "+str(id))
 if soles[id].is_empty():return {}
 var data:Dictionary=soles[id]
 var b:Skeleton3D=a.bones
 var matrices=[]
 for i in data.indices:matrices.append(b.global_transform*b.get_bone_global_pose(i))
 var mins=[INF,INF];var maxs=[-INF,-INF];var near=[0,0];var under=[0,0];var ground_min=INF;var ground_max=-INF
 var low=[[],[]];var lowidx=[-1,-1]
 for row in data.verts:
  var wpos=Vector3.ZERO
  for inf in row[2]:wpos+=(matrices[inf[0]]*inf[1])*float(inf[2])
  var ground=t.realm_height(wpos)
  ground_min=minf(ground_min,ground);ground_max=maxf(ground_max,ground)
  var gap=wpos.y-ground
  var side:int=row[1]
  if gap<mins[side]:mins[side]=gap;low[side]=v(wpos);lowidx[side]=int(row[0])
  maxs[side]=maxf(maxs[side],gap)
  if absf(gap)<=.02:near[side]+=1
  if gap<-.02:under[side]+=1
 return {"mesh":data.mesh,"mesh_resource":data.mesh_resource,"source_vertices":data.source_vertices,"candidate_counts_LR":data.candidate_counts,"min_gap_LR":mins,"max_gap_LR":maxs,"lowest_world_LR":low,"lowest_vertex_index_LR":lowidx,"within_2cm_LR":near,"below_minus_2cm_LR":under,"ground_range":[ground_min,ground_max]}
func metadata(a:Node3D)->Dictionary:
 var k=a.gear.state[a.get_instance_id()]
 var weapon:Node3D=k.weapon
 var mesh=[]
 for n in weapon.find_children("*","MeshInstance3D",true,false):
  mesh.append({"name":str(n.name),"resource":n.mesh.resource_path})
 if weapon is MeshInstance3D:mesh.append({"name":str(weapon.name),"resource":weapon.mesh.resource_path})
 var bn=[]
 for i in range(a.bones.get_bone_count()):bn.append(a.bones.get_bone_name(i))
 return {"rig":a.body.scene_file_path,"review":a.get_meta("review_key"),"race":a.race,"style":a.style,"equipped":[a.equipped.x,a.equipped.y,a.equipped.z],"weapon_node":str(weapon.name),"weapon_path":weapon.scene_file_path,"weapon_meshes":mesh,"bones":bn,"skin_meshes":a.meshes.size(),"pose_script":a.pose.get_script().resource_path,"clips":Array(a.anim.get_animation_list())}
var guardian_rows=[]
var guardian_geometry={}
func transform_row(tr:Transform3D)->Array:
 return [v(tr.basis.x),v(tr.basis.y),v(tr.basis.z),v(tr.origin)]
func guardian_sample(sub:int):
 var n:Node3D=t.foe_art.get(foe_id)
 if not is_instance_valid(n):return
 var e=accepted.foes.get(foe_id,{})
 var rig=n.get_node_or_null("EncounterRig")
 if rig==null:need(false,"guardian EncounterRig missing");return
 var parts={}
 for m in rig.find_children("*","MeshInstance3D",true,false):
  if not m.is_visible_in_tree() or m.mesh==null:continue
  var key=String(n.get_path_to(m))
  if not guardian_geometry.has(key):
   var surf=m.mesh.get_faces()
   var faces=[]
   for p in surf:faces.append(v(p))
   guardian_geometry[key]={"resource":m.mesh.resource_path,"triangles":int(faces.size()/3),"skin":m.skin!=null,"faces":faces}
  parts[key]=transform_row(m.global_transform)
 var cast=e.get("cast",{})
 guardian_rows.append({"tick":accepted.tick,"sub":sub,"stage":stage,"target_id":foe_id,"p":v(e.p),"yaw":e.yaw,"hp":e.hp,"display":v(n.global_position),"display_yaw":n.rotation.y,"root":transform_row(n.global_transform),"rig":transform_row(rig.global_transform),"parts":parts,"cast_kind":cast.get("kind",""),"cast_duration":cast.get("duration",0),"wind":e.get("wind",0),"sequence":e.get("sequence",-1),"release":e.get("motion_release",{}),"rake_driver":n.has_meta("shore_rake_driver"),"clock":g.clock,"camera":transform_row(g.cam.global_transform),"camera_fov":g.cam.fov,"viewport":[g.cam.get_viewport().get_visible_rect().size.x,g.cam.get_viewport().get_visible_rect().size.y]})
func render_tick():
 # Real bound avatar runtime at deterministic 20Hz receipt / 60Hz source time.
 # Headless only; no assertion about real frame rate or playback.
 for sub in range(3):
  t.last_snapshot_age=float(sub)*RENDER_DT
  g.clock+=RENDER_DT;t.render(RENDER_DT)
  guardian_sample(sub)
  for id in [1,2]:
   if not t.player_art.has(id):continue
   var a=t.player_art[id]
   a.set_process(false)
   a.move_pose(RENDER_DT);a.anim.advance(RENDER_DT);a.bones.force_update_all_bone_transforms()
   var p=accepted.players[id]
   if not rig_meta.has(id):rig_meta[id]=metadata(a)
   var base_pose=pose_rows(a)
   var pre=is_instance_valid(a.pose) and a.pose.has_method("_process_modification")
   var applied={}
   var contacts={}
   if pre:
    var stored=[]
    for i in range(a.bones.get_bone_count()):stored.append(a.bones.get_bone_pose(i))
    # Evaluate exact stock modifier at the same source sample. Restore the
    # unmodified animation pose immediately, as the skeleton modifier pipeline does.
    a.pose.call("_process_modification")
    a.bones.force_update_all_bone_transforms()
    applied=pose_rows(a)
    contacts=actual_soles(a,id)
    for i in range(stored.size()):a.bones.set_bone_pose(i,stored[i])
    a.bones.force_update_all_bone_transforms()
   var e=accepted.foes.get(foe_id,{})
   var target_display=t.foe_art.get(foe_id)
   var world_ground=t.realm_height(a.position)
   var full=pose_rows(a,true) if stage=="predecessor" and phase_index==0 and sub==2 else {}

   var m={"valid":false,"family":"stock","reason":"legacy","speed":0.,"velocity":Vector3.ZERO,"relative":Vector3.ZERO,"alignment":0.}
   var using=false
   if not stock and a.motion_receipt!=null:
    m=a.motion_receipt.diagnostic();using=a.using_accepted_motion
   var measured=0.
   if previous_display.has(id):
    var delta:Vector3=a.position-previous_display[id]
    measured=Vector2(delta.x,delta.z).length()/RENDER_DT
   previous_display[id]=a.position
   var d=a.get_meta("dodge_display").diagnostic()
   rows.append({"stage":stage,"index":phase_index,"tick":accepted.tick,"sub":sub,"id":id,"local":id==1,"p":v(p.p),"yaw":p.yaw,"hp":p.hp,"action":p.action,"serial":p.action_id,"basic":p.basic,"power":p.power,"atlas":p.atlas,"display":v(a.position),"display_yaw":a.rotation.y,"display_step_speed":measured,"speed":a.speed,"clip":a.anim.current_animation,"rate":a.anim.speed_scale,"pose_skill":a.pose.skill,"pose_elapsed":a.pose.elapsed,"pose_duration":a.pose.duration,"valid":m.valid,"family":m.family,"reason":m.reason,"accepted_speed":m.speed,"velocity":v(m.velocity),"relative":v(m.relative),"alignment":m.alignment,"using_receipt":using,"dodge_active":d.active_serial,"dodge_reason":d.reason,"rig_bones":a.bones.get_bone_count(),"rig_meshes":a.meshes.size(),"clip_phase":a.anim.current_animation_position if not a.anim.current_animation.is_empty() else -1.,"clip_length":a.anim.current_animation_length if not a.anim.current_animation.is_empty() else -1.,"pose_serial":a.pose.previous_action,"target_id":foe_id,"target_hp":e.get("hp",-1),"target_p":v(e.p) if not e.is_empty() else [],"target_distance_authority":p.p.distance_to(e.p) if not e.is_empty() else -1.,"target_display":v(target_display.global_position) if is_instance_valid(target_display) else [],"target_distance_display":a.global_position.distance_to(target_display.global_position) if is_instance_valid(target_display) else -1.,"display_ground_y":world_ground,"display_root_minus_terrain":a.position.y-world_ground,"base_joint_proxies":base_pose,"evaluated_stock_modifier_joint_proxies":applied,"actual_bottom20mm_skin_vertices":contacts,"predecessor_full_local_pose":full,"input":[input_local.x,input_local.y] if id==1 else [input_peer.x,input_peer.y],"input_peer":id==2,"pose_moving":a.pose.moving,"authority_dodge":world.players[id].dodge,"authority_move":v(Vector3(world.players[id].move.x,0,world.players[id].move.y))})
func step(dir2:=Vector2.INF):
 var dir=t.player_move()
 input_local=dir
 t.send_move(dir)
 peer_seq+=1
 var remote=dir if peer_active else Vector2.ZERO
 if dir2.is_finite():remote=dir2
 input_peer=remote
 need(world.movement(2,peer_seq,remote),"peer input accepted")
 # Existing 20Hz authority executes queued attacks after player movement,
 # before foe update. No command or altered simulation added: retain the
 # prior foe snapshot and read actual pre/post step geometry using existing
 # predicate. Post-player/prior-foe is a reconstructed read-only bound,
 # not instrumentation of the action's internal execution or legal hit.
 var prior_foe=at_home_foe().duplicate(true) if foe_id>0 else {}
 var prior_by={}
 if not prior_foe.is_empty():
  for id in [1,2]:prior_by[id]=world.players[id].p
 world.step()
 if not prior_foe.is_empty():
  var zone=world.zones[0]
  var next_foe=at_home_foe()
  need(not next_foe.is_empty() and int(next_foe.id)==foe_id,"same original foe")
  if not next_foe.is_empty():
   for id in [1,2]:
    var actor=world.players[id]
    var reach=Sim.Target.reach(actor.style,1)
    var line_prior=zone.combat_line_clear(prior_by[id],prior_foe.p)
    var line_reconstructed=zone.combat_line_clear(actor.p,prior_foe.p)
    var line_after=zone.combat_line_clear(actor.p,next_foe.p)
    gate_rows.append({"tick":world.tick,"stage":stage,"id":id,
     "player_before":v(prior_by[id]),"player_after":v(actor.p),
     "foe_before":v(prior_foe.p),"foe_after":v(next_foe.p),
     "foe_id":foe_id,"foe_hp_before":prior_foe.hp,"foe_hp_after":next_foe.hp,
     "actor_hp":actor.hp,"actor_serial":actor.action_id,"actor_action":actor.action,
     "actor_basic_cd":actor.basic,"actor_dodge_cd":actor.dodge,"actor_invuln":actor.invuln,
     "range_m":reach,"distance_before":prior_by[id].distance_to(prior_foe.p),
     "distance_reconstructed":actor.p.distance_to(prior_foe.p),"distance_after":actor.p.distance_to(next_foe.p),
     "line_before":line_prior,"line_reconstructed":line_reconstructed,"line_after":line_after,
     "foe_reachable_reconstructed":zone.foe_reachable(actor.p,prior_foe,reach),
     "foe_reachable_after":zone.foe_reachable(actor.p,next_foe,reach),
     "hub_fault":world.hub_fault,"travel_lock":actor.travel_lock,
     "zone":world.zone_of(id),"input_local":v(Vector3(input_local.x,0,input_local.y)),
     "input_peer":v(Vector3(input_peer.x,0,input_peer.y))})
    need(is_equal_approx(float(next_foe.hp),222.),"no player Basic damage")
 snap();render_tick()
 phase_index+=1
 for id in [1,2]:
  var p=world.players[id]
  if last_hp.get(id,-1.)!=p.hp:
   last_hp[id]=p.hp;event("hero hp",{"id":id,"hp":p.hp})
  if last_action.get(id,-1)!=p.action_id:
   last_action[id]=p.action_id;event("action receipt",{"id":id,"serial":p.action_id,"action":p.action,"p":v(p.p),"yaw":p.yaw,"fx":v(p.fx),"basic":p.basic})
func mark(name:String):
 stage=name;phase_index=0
 event("stage",{"p1":v(world.players[1].p),"p2":v(world.players[2].p),"yaw":t.yaw})
func hold(name:String,codes:Array,ticks:int,dir2:=Vector2.INF):
 mark(name);keys(codes)
 for j in range(ticks):step(dir2)

func at_home_foe()->Dictionary:
 for e in world.zones[0].foes.values():
  if e.get("chapter",-1)==0 and e.get("site",-1)==0:return e
 return {}
func foe_hp()->float:return float(at_home_foe().get("hp",0.))
func pick(e:Dictionary)->int:
 if e.is_empty() or not t.foe_art.has(e.id):return 0
 var node:Node3D=t.foe_art[e.id]
 var a=g.cam.unproject_position(node.global_position+Vector3.UP*.2)
 var b=g.cam.unproject_position(node.to_global(Vector3.UP*float(t.frame.foes[e.id].profile.plate)))
 return t.click_target((a+b)*.5)
func run():
 var path="user://r83-preimpact-"+scenario+"-v17.json"
 if not Store.atomic_json(path,{"version":17,"profiles":{}}) or not ledger.open(path):quit(2);return
 for id in [1,2]:
  var h=ledger.create("Motion QA "+str(id),0,0)
  hashes[id]=h.hash
  if not world.add_player(id,"Motion QA "+str(id),0,0):quit(3);return
  world.apply_profile(world.players[id],h.profile);world.players[id].regional_quests=true
 world.realm_transact=tx
 var home=Story.home(0,0)
 # Explicit fixture placement once; both approach under unmodified actual input.
 world.players[1].p=home+Vector3(-8.5,0,-1.1)
 world.players[2].p=home+Vector3(-8.5,0,1.1)
 g=FixtureGame.new();root.add_child(g)
 t=FixtureRuntime.new(g);g.trial=t;g.add_child(t)
 t.sim=world;t.wants_realm=true;t.realm_build=3257;t.hosting=true;t.running=true;t.joined=true
 t.enter_world();t.distance=10.;t.yaw=-PI/2.
 hold("seeded_idle",[],15,Vector2.ZERO)
 var e=at_home_foe()
 need(not e.is_empty(),"real first enemy exists")
 if e.is_empty():quit(4);return
 foe_id=int(e.id)
 event("first enemy",{"id":foe_id,"p":v(e.p),"hp":e.hp,"home":v(home)})
 mark("approach")
 for j in range(100):
  e=at_home_foe()
  if e.is_empty():break
  var d:Vector3=e.p-world.players[1].p
  var dr:Vector3=e.p-world.players[2].p
  if d.length()<2.65 and dr.length()<2.75:break
  t.yaw=atan2(-d.x,-d.z);keys([KEY_W] if d.length()>2.15 else [])
  var peer_dir:=Vector2(dr.x,dr.z).normalized() if dr.length()>2.15 else Vector2.ZERO
  step(peer_dir)
 e=at_home_foe()
 if e.is_empty():quit(5);return
 # Actual target selection on local player. Peer uses its own targeted intent.
 var got=pick(e)
 event("target selection",{"expected":foe_id,"selected":got})
 need(got==foe_id,"actual projected click selects first enemy")
 # Preserve moving predecessor before yaw changes: one fresh direction-facing input
 # toward each target, then lateral travel on action tick.
 mark("predecessor")
 var d:Vector3=e.p-world.players[1].p
 var dr:Vector3=e.p-world.players[2].p
 t.yaw=atan2(-d.x,-d.z)
 keys([KEY_W]);step(Vector2(dr.x,dr.z).normalized())
 var prev1=int(world.players[1].action_id)
 var prev2=int(world.players[2].action_id)
 var hp0=foe_hp()
 var dr2:Vector3=e.p-world.players[2].p
 var peer_lateral=Vector2(-dr2.z,dr2.x).normalized()
 keys([KEY_A]);mark("basic")
 # Withhold both Basic intents, not damage or receipt handling. Preserve
 # same actual movement and selection. No predicted or phased action.
 event("both Basic intents withheld",{"local_before":prev1,"peer_before":prev2,"enemy_hp_before":hp0})
 step(peer_lateral)
 event("no Basic receipt",{"local_before":prev1,"local_after":world.players[1].action_id,"peer_before":prev2,"peer_after":world.players[2].action_id,"enemy_hp_before":hp0,"enemy_hp_after":foe_hp()})
 need(world.players[1].action_id==prev1 and world.players[2].action_id==prev2 and foe_hp()==hp0,"no Basic accepted or damage")
 step(peer_lateral)
 if scenario=="continuation":
  mark("continuous_moving_basic")
  for j in range(18):step(peer_lateral)
 elif scenario=="stop":
  mark("natural_stop");keys([])
  for j in range(22):step(Vector2.ZERO)
 elif scenario=="interrupt":
  mark("intentional_dodge_interrupt")
  keys([KEY_S]);tap(KEY_SHIFT);keys([])
  peer_action_seq+=1
  need(world.action(2,peer_action_seq,Sim.CombatInput.dodge_code(-peer_lateral)),"peer intentional dodge queued")
  for j in range(22):step(Vector2.ZERO)
  need(world.players[1].action_id==prev1+1 and world.players[1].action==4,"local intentional dodge interrupted")
  need(world.players[2].action_id==prev2+1 and world.players[2].action==4,"peer intentional dodge interrupted")
 else:need(false,"unknown scenario")
 hold("release_to_idle",[],30,Vector2.ZERO)
 for id in [1,2]:
  var a=t.player_art[id]
  event("recovery",{"id":id,"serial":world.players[id].action_id,"pose_skill":a.pose.skill,"pose_elapsed":a.pose.elapsed,"pose_duration":a.pose.duration,"clip":a.anim.current_animation,"speed":a.speed})
  need(a.pose.elapsed>=a.pose.duration and a.anim.current_animation=="Idle","complete recovery idle "+str(id))
 var cold=Store.new()
 var durable=cold.open(path) and cold.profiles==ledger.profiles
 need(durable,"cold v17 ledger identity")
 var f=FileAccess.open(out+"/report-"+scenario+".json",FileAccess.WRITE)
 f.store_string(JSON.stringify({"scope":"isolated same R14 seed; both Basic intents withheld; actual stock no-hit authority + R13 rendered source-time trajectory; 20Hz/60Hz headless, encoded peer not WAN; no phased attack","scenario":scenario,"runtime_sha":FileAccess.get_sha256(OS.get_environment("RO_RECOVERY")+"/source-wip/trial_runtime.gd"),"avatar_sha":FileAccess.get_sha256(OS.get_environment("RO_RECOVERY")+"/source-wip/realm_avatar.gd"),"rig":rig_meta,"cold_v17":durable,"failures":failures,"events":events,"rows":rows,"prepost_gate_rows":gate_rows}))
 f.close()
 print("TRAJECTORY ",scenario," rows=",rows.size()," failures=",failures)
 var gf=FileAccess.open(out+"/guardian-"+scenario+".json",FileAccess.WRITE)
 gf.store_string(JSON.stringify({"rows":guardian_rows,"geometry":guardian_geometry}));gf.close()
 t.running=false;quit(0 if failures.is_empty() else 6)
