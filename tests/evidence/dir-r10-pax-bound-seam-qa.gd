extends SceneTree
const Game=preload("res://game.gd")
const Runtime=preload("res://trial_runtime.gd")
const World=preload("res://realm_world.gd")
const Store=preload("res://realm_store.gd")
const Story=preload("res://realm_story.gd")
const Protocol=preload("res://trial_protocol.gd")
const Sim=preload("res://trial_sim.gd")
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
var accepted={}
var prior={}
var latest_modified={}
var out=OS.get_environment("QA_SHOTS")
var respath=OS.get_environment("QA_R2")
var peer_seq=0
var failures=[]
var idle:Animation
var slash:Animation
func _initialize():call_deferred("run")
func need(ok:bool,msg:String):
 if not ok:failures.append(msg);push_error(msg)
func tx(id:int,op:String)->Dictionary:return ledger.transact(hashes[id],op) if hashes.has(id) else {}
func v(p:Vector3)->Array:return [p.x,p.y,p.z]
func angle(a:Quaternion,b:Quaternion)->float:return rad_to_deg(2.*acos(clampf(absf(a.normalized().dot(b.normalized())),0.,1.)))
func compare(a,clip:Animation,age:float)->Dictionary:
 var b:Skeleton3D=a.bones
 var rotations={}
 var pos={}
 var missing=[]
 for i in range(clip.get_track_count()):
  var name=str(clip.track_get_path(i)).get_slice(":",1)
  var ix=b.find_bone(name)
  if ix<0:missing.append(name);continue
  if clip.track_get_type(i)==Animation.TYPE_ROTATION_3D:
   rotations[name]=angle(b.get_bone_pose_rotation(ix),clip.rotation_track_interpolate(i,age))
  elif clip.track_get_type(i)==Animation.TYPE_POSITION_3D:
   pos[name]=b.get_bone_pose_position(ix).distance_to(clip.position_track_interpolate(i,age))
 return {"bone_count":b.get_bone_count(),"rotations":rotations,"position_m":pos,"max_degrees":rotations.values().max() if not rotations.is_empty() else -1,"missing":missing}
func sample(id:int)->Dictionary:
 var a=t.player_art[id]
 return {"tick":world.tick,"id":id,"serial":accepted.players[id].action_id,"stock":a.anim.current_animation,"stock_age":a.anim.current_animation_position,"style":a.style,"race":a.race,"equipped":str(a.equipped),"pose_elapsed":a.pose.elapsed,"pose_duration":a.pose.duration,"idle":compare(a,idle,0.),"slash_start":compare(a,slash,0.),"slash_end":compare(a,slash,slash.length)}
func modify_sample(id:int):
 if t.player_art.has(id) and not accepted.is_empty():latest_modified[id]=sample(id)
func snap():
 var f=world.snapshot_for(1);f.story=world.players[1].story.duplicate()
 var d=Protocol.decode(Protocol.encode(f,true),true,true)
 need(not d.is_empty(),"exact compact snapshot")
 for k in ["story","chart","broad","provinces","towns","camp_hearths"]:d[k]=f[k]
 accepted=d.duplicate(true);t.hosting=false;t.receive_local(d);t.hosting=true
func step():
 t.send_move(Vector2.ZERO);peer_seq+=1;world.movement(2,peer_seq,Vector2.ZERO)
 world.step();snap()
 for sub in range(3):
  t.last_snapshot_age=float(sub)/60.;g.clock+=1./60.;t.render(1./60.)
  for id in [1,2]:
   if not t.player_art.has(id):continue
   var a=t.player_art[id];a.set_process(false);a.move_pose(1./60.);a.anim.advance(1./60.)
func at_home_foe()->Dictionary:
 for e in world.zones[0].foes.values():
  if e.get("chapter",-1)==0 and e.get("site",-1)==0:return e
 return {}
func run():
 if FileAccess.get_sha256(respath)!="7d4dc86a2bbfe0dc18cb7d57867dba39f65ad12354315b665381f05bcaf608e8":quit(2);return
 # Standalone reference resource only, never added to bound AnimationPlayers.
 var lib=ResourceLoader.load(respath,"AnimationLibrary",ResourceLoader.CACHE_MODE_IGNORE)
 if lib==null:quit(3);return
 idle=lib.get_animation("PAX_Ready_Idle_R2");slash=lib.get_animation("PAX_Basic_Vanguard_Slash_R2")
 var file="user://r10-seam-v17.json"
 if not Store.atomic_json(file,{"version":17,"profiles":{}}) or not ledger.open(file):quit(2);return
 for id in [1,2]:
  var h=ledger.create("R10 QA "+str(id),0,0);hashes[id]=h.hash
  need(world.add_player(id,"R10 QA "+str(id),0,0),"PAX admitted")
  world.apply_profile(world.players[id],h.profile);world.players[id].regional_quests=true
 world.realm_transact=tx
 var home=Story.home(0,0)
 for id in [1,2]:world.players[id].p=home+Vector3(-6.8,0.,float(id-1)*2.)
 for j in range(4):world.step()
 var foe=at_home_foe();need(not foe.is_empty(),"actual home foe")
 if foe.is_empty():quit(4);return
 var eid:int=foe.id
 for id in [1,2]:
  world.players[id].p=foe.p+Vector3(-1.8,0.,float(id-1)*1.4)
 g=FixtureGame.new();root.add_child(g);t=FixtureRuntime.new(g);g.trial=t;g.add_child(t)
 t.sim=world;t.wants_realm=true;t.realm_build=3257;t.hosting=true;t.running=true;t.joined=true;t.enter_world();t.yaw=-PI/2.;t.distance=10.
 step()
 for id in [1,2]:
  var a=t.player_art[id]
  a.bones.skeleton_updated.connect(modify_sample.bind(id))
 # Natural stock playback, no phase seek / force / R2 application.
 for j in range(10):
  step();await process_frame
 for id in [1,2]:
  prior[id]={"base":sample(id),"modified_signal":latest_modified.get(id,{})}
  need(prior[id].base.stock=="Idle" and prior[id].base.slash_start.missing.is_empty() and prior[id].base.slash_start.rotations.size()==25,"bound stock idle mapped 25 rotations "+str(id))
 var before=at_home_foe().duplicate(true)
 var old=[world.players[1].action_id,world.players[2].action_id]
 # Actual ordinary local key and remote encoded authority request.
 t.target_id=eid
 var ev=InputEventKey.new();ev.keycode=KEY_1;ev.physical_keycode=KEY_1;ev.pressed=true;t.input_event(ev)
 ev=InputEventKey.new();ev.keycode=KEY_1;ev.physical_keycode=KEY_1;ev.pressed=false;t.input_event(ev)
 var queued=world.action(2,1,Sim.Target.encode(1,eid))
 step()
 var receipts=[]
 for id in [1,2]:
  var p=accepted.players[id]
  var a=t.player_art[id]
  receipts.append({"id":id,"action":p.action,"serial_before":old[id-1],"serial":p.action_id,"basic":p.basic,"fx":v(p.fx),"bound_skill":a.pose.skill,"bound_action":a.pose.previous_action,"tick":world.tick})
  need(p.action==1 and p.action_id==old[id-1]+1 and a.pose.skill==1 and a.pose.previous_action==p.action_id,"accepted bound basic "+str(id))
 var after=world.zones[0].foes.get(eid,{})
 var post_hp=after.get("hp",0.)
 need(queued and post_hp<before.hp,"authority target damage and remote queued")
 # Existing stock action through natural recovery, unchanged.
 for j in range(28):step()
 var recovery=[]
 for id in [1,2]:
  var a=t.player_art[id]
  recovery.append(sample(id))
  need(a.pose.elapsed>=a.pose.duration and a.anim.current_animation=="Idle","stock full recovery "+str(id))
 var report={"scope":"isolated scripted headless fixed-step actual bound stock PAX; no R2 applied, no render or release","r2_sha":FileAccess.get_sha256(respath),"target":eid,"hp_before":before.hp,"hp_after":post_hp,"prior":prior,"accepted":receipts,"fallback_recovery":recovery,"failures":failures}
 var f=FileAccess.open(out+"/seam.json",FileAccess.WRITE);f.store_string(JSON.stringify(report,"  "));f.close()
 print("R10 SEAM ",JSON.stringify({"receipt":receipts,"hp":[before.hp,post_hp],"prior":prior.values().map(func(e):return {"base_max":e.base.slash_start.max_degrees,"base_pelvis":e.base.slash_start.position_m,"modified_max":e.modified_signal.get("slash_start",{}).get("max_degrees",-1),"modified_tick":e.modified_signal.get("tick",-1)}),"failures":failures}))
 t.running=false;quit(0 if failures.is_empty() else 6)
