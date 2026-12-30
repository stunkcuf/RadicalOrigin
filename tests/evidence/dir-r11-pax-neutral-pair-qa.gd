extends SceneTree
# QA-only source pair. Does not write production resources, invoke live realm,
# replace the bound AnimationPlayer or change accepted action/serial/timing.
const Game=preload("res://game.gd")
const Runtime=preload("res://trial_runtime.gd")
const World=preload("res://realm_world.gd")
const Store=preload("res://realm_store.gd")
const Story=preload("res://realm_story.gd")
const Protocol=preload("res://trial_protocol.gd")
const Sim=preload("res://trial_sim.gd")
const DT=1./60.
const BLEND=.30
class FixtureGame extends Game:
 func _ready():
  rng.seed=1001;volume=0.;ui=CanvasLayer.new();add_child(ui)
 func _process(_dt):pass
class FixtureRuntime extends Runtime:
 func _ready():set_process(false)
 func local_id()->int:return 1

class Pair extends SkeletonModifier3D:
 var idle:Animation
 var slash:Animation
 var actor:Node3D
 var mode="legacy"
 var age=0.
 var weight=0.
 var serial=-1
 var source_serial=-1
 var last_p=Vector3.INF
 var last_yaw=INF
 var last_tick=-1
 var last={}
 var record={}
 var cmd=0
 var tracks=[]
 var receipt={}
 var base_pose={}
 var from_pose={}
 var current_pose={}
 var previous={}
 var faults=[]
 var eligible_receipts=[]
 var fallback_receipts=[]
 var reason="cold"
 var neutral_time=0.
 var seq=0
 var root_before=Vector3.ZERO
 var source_grip=Transform3D.IDENTITY
 func vec(v:Vector3)->Array:return [v.x,v.y,v.z]
 static func angle(a:Quaternion,b:Quaternion)->float:return rad_to_deg(2.*acos(clampf(absf(a.normalized().dot(b.normalized())),0.,1.)))
 func setup(n:Node3D,a:Animation,b:Animation)->bool:
  actor=n;idle=a;slash=b
  if n.race!=0 or n.style!=0 or n.bones.get_bone_count()!=56 or n.equipped.y!=0:return false
  if not is_equal_approx(b.length,.59) or a.get_track_count()!=26 or b.get_track_count()!=26:return false
  for i in range(a.get_track_count()):
   var typ=a.track_get_type(i);var path=a.track_get_path(i);var j=b.find_track(path,typ)
   var ix=n.bones.find_bone(str(path).get_slice(":",1))
   if j<0 or ix<0 or typ not in [Animation.TYPE_ROTATION_3D,Animation.TYPE_POSITION_3D]:return false
   tracks.append([str(path)+":"+str(typ),ix,typ,i,j])
  var state:Dictionary=n.gear.state[n.get_instance_id()]
  source_grip=state.socket.transform
  return true
 func read_pose(s:Skeleton3D)->Dictionary:
  var vals={}
  for t in tracks:
   vals[t[0]]=s.get_bone_pose_rotation(t[1]) if t[2]==Animation.TYPE_ROTATION_3D else s.get_bone_pose_position(t[1])
  return vals
 func sample_at(clip:Animation,t:float)->Dictionary:
  var vals={}
  for x in tracks:
   var i=x[3] if clip==idle else x[4]
   vals[x[0]]=clip.rotation_track_interpolate(i,t) if x[2]==Animation.TYPE_ROTATION_3D else clip.position_track_interpolate(i,t)
  return vals
 func delta(a:Dictionary,b:Dictionary)->Dictionary:
  var deg=0.;var meters=0.;var joint=""
  if a.size()!=26 or b.size()!=26:return {"deg":-1.,"m":-1.,"joint":"missing"}
  for key in a:
   if not b.has(key):return {"deg":-1.,"m":-1.,"joint":"missing"}
   if a[key] is Quaternion:
    var e=angle(a[key],b[key])
    if e>deg:deg=e;joint=key
   else:meters=maxf(meters,a[key].distance_to(b[key]))
  return {"deg":deg,"m":meters,"joint":joint}
 func command(p:Dictionary,tick:int,fresh:bool,dt:float):
  previous=current_pose.duplicate();cmd+=1
  var next_serial=int(p.action_id)
  var contiguous=last_tick<0 or tick==last_tick or tick==last_tick+1
  var stopped=last_p.is_finite() and Vector2(last_p.x,last_p.z).distance_to(Vector2(p.p.x,p.p.z))<.001
  var turned=not is_finite(last_yaw) or absf(angle_difference(last_yaw,float(p.yaw)))>.02
  var motion=actor.motion_receipt
  var normal=fresh and contiguous and p.hp>0 and p.travel_lock<=0. and actor.race==0 and actor.style==0 and actor.equipped.y==0 and actor.gesture<=0. and stopped and not turned and actor.position.distance_to(Vector3(p.p.x,actor.position.y,p.p.z))<.035
  var neutral=normal and motion!=null and motion.valid and motion.family=="idle" and actor.speed<=.10 and actor.pose.elapsed>=actor.pose.duration
  var new_receipt=serial>=0 and next_serial!=serial
  if serial<0:serial=next_serial
  root_before=actor.position
  var seam=delta(current_pose,sample_at(slash,0.))
  if new_receipt:
   var compatible=mode=="ready" and normal and next_serial==serial+1 and p.action==1 and actor.pose.previous_action==next_serial and actor.pose.skill==1 and is_equal_approx(actor.pose.duration,.59) and seam.deg>=0 and seam.deg<=3. and seam.m<=.006
   var event={"tick":tick,"serial":next_serial,"from":mode,"weight":weight,"seam":seam,"action":p.action,"normal":normal,"stock_duration":actor.pose.duration}
   serial=next_serial
   if compatible:
    eligible_receipts.append(event)
    mode="slash";age=0.;weight=1.;source_serial=serial;reason="accepted compatible before action"
   else:
    fallback_receipts.append(event)
    mode="fallback";age=0.;weight=0.;reason="whole immediate legacy fallback"
  elif mode=="slash":
   if not normal or next_serial!=source_serial or actor.pose.previous_action!=source_serial:
    mode="fallback";age=0.;weight=0.;reason="unsafe interruption"
   else:
    age=minf(slash.length,actor.pose.elapsed)
    if age>=slash.length-.00001:
     # Exact authored slash endpoint already matches ready-idle entry.
     # Start a new natural idle state only after full accepted action duration.
     mode="endpoint";weight=1.;age=slash.length
  elif mode=="endpoint":
   if neutral:mode="ready";age=0.;weight=1.;reason="natural idle after complete slash"
   else:mode="fallback";weight=0.;reason="not neutral after slash"
  elif mode=="fallback":
   if neutral:
    mode="legacy";age=0.;weight=0.;reason="full fallback completed"
  elif mode in ["blend","ready"]:
   if not neutral:
    mode="fallback";age=0.;weight=0.;reason="left neutral interval"
   else:
    age=fposmod(age+dt,idle.length)
    if mode=="blend":
     neutral_time+=dt;weight=smoothstep(0.,BLEND,neutral_time)
     if neutral_time>=BLEND:mode="ready";weight=1.
  elif mode=="legacy" and neutral and current_pose.size()==26:
   mode="blend";age=0.;weight=0.;neutral_time=0.;from_pose=current_pose.duplicate();reason="valid neutral capture, no phase seek"
  last_tick=tick;last_p=p.p;last_yaw=p.yaw
  receipt={"action":p.action,"serial":next_serial,"tick":tick,"neutral":neutral,"fresh":fresh,"normal":normal,"duration":actor.pose.duration}
 func _process_modification():
  var s=get_skeleton()
  if s==null or tracks.size()!=26:return
  var stock=read_pose(s)
  var before=stock.duplicate()
  var finger_before={}
  for j in actor.pose.joints:finger_before[int(j.bone)]=s.get_bone_pose_rotation(int(j.bone))
  var clip:Animation=slash if mode in ["slash","endpoint"] else idle
  var target=sample_at(clip,age) if weight>0. or mode=="blend" else stock
  if weight>0.:
   var origin=from_pose if mode=="blend" else stock
   for x in tracks:
    var key=x[0];var ix=x[1]
    if x[2]==Animation.TYPE_ROTATION_3D:s.set_bone_pose_rotation(ix,origin[key].slerp(target[key],weight).normalized())
    else:s.set_bone_pose_position(ix,origin[key].lerp(target[key],weight))
  var displayed=read_pose(s)
  for ix in finger_before:
   if angle(finger_before[ix],s.get_bone_pose_rotation(ix))>.1:faults.append("finger local changed")
  var delta_prev=delta(previous,displayed)
  var stock_delta=delta(before,displayed)
  var grip:Transform3D=actor.gear.state[actor.get_instance_id()].socket.transform
  if grip!=source_grip:faults.append("grip local changed")
  if actor.position!=root_before and cmd>0:faults.append("root changed outside command")
  record={"cmd":cmd,"mode":mode,"weight":weight,"age":age,"reason":reason,"receipt":receipt.duplicate(),"stock_delta":stock_delta,"prior_delta":delta_prev,"seam_to_slash":delta(displayed,sample_at(slash,0.)),"exact_clip_delta":delta(displayed,target),"root":vec(actor.position),"stock_phase":actor.pose.elapsed,"stock_skill":actor.pose.skill,"finger_count":finger_before.size(),"grip_unchanged":grip==source_grip}
  # Record every actual skeleton update, but do not overwrite the matched
  # chronological predecessor if the engine updates again for the same command.
  seq=cmd
  current_pose=displayed

var world=World.new()
var ledger=Store.new()
var hashes={}
var keys_by_id={}
var g:Node3D
var t:Node
var accepted={}
var mods={}
var rows=[]
var events=[]
var out=OS.get_environment("QA_SHOTS")
var respath=OS.get_environment("QA_R2")
var peer_seq=0
var peer_action_seq=0
var failures=[]
var idle:Animation
var slash:Animation
var stage=""
func _initialize():call_deferred("run")
func need(ok:bool,msg:String):
 if not ok:failures.append(msg);push_error(msg)
func tx(id:int,op:String)->Dictionary:return ledger.transact(hashes[id],op) if hashes.has(id) else {}
func v(p:Vector3)->Array:return [p.x,p.y,p.z]
func evt(name:String,data):
 events.append({"tick":world.tick,"stage":stage,"name":name,"data":data});print("EVENT ",JSON.stringify(events.back()))
func snap():
 var f=world.snapshot_for(1);f.story=world.players[1].story.duplicate()
 var d=Protocol.decode(Protocol.encode(f,true),true,true)
 need(not d.is_empty(),"exact compact snapshot")
 for k in ["story","chart","broad","provinces","towns","camp_hearths"]:d[k]=f[k]
 accepted=d.duplicate(true);t.hosting=false;t.receive_local(d);t.hosting=true
func attach(id:int):
 var a=t.player_art[id]
 var m=Pair.new()
 m.name="R11_IsolatedPair"
 if not m.setup(a,idle,slash):m.free();need(false,"exact pair mapped "+str(id));return
 a.bones.add_child(m);mods[id]=m
func step(local:=Vector2.ZERO,peer:=Vector2.ZERO):
 t.send_move(local);peer_seq+=1
 if world.players.has(2):world.movement(2,peer_seq,peer)
 world.step();snap()
 for sub in range(3):
  t.last_snapshot_age=float(sub)*DT;g.clock+=DT;t.render(DT)
  for id in mods.keys():
   if not t.player_art.has(id) or not is_instance_valid(mods[id]):continue
   var a=t.player_art[id];a.set_process(false);a.move_pose(DT)
   mods[id].command(accepted.players[id],world.tick,true,DT)
   a.anim.advance(DT)
  for id in t.player_art:
   if mods.has(id) and is_instance_valid(mods[id]):continue
   var a=t.player_art[id];a.set_process(false);a.move_pose(DT);a.anim.advance(DT)
  await process_frame
  for id in mods:
   if not is_instance_valid(mods[id]) or not t.player_art.has(id):continue
   var m=mods[id]
   if m.record.get("cmd",-1)!=m.cmd:
    # Await the actual skeleton update, no clip seek or simulated pose snapshot.
    await process_frame
   need(m.record.get("cmd",-1)==m.cmd,"native modifier evaluation")
   var row=m.record.duplicate(true)
   row.merge({"stage":stage,"id":id,"tick":world.tick,"sub":sub,"actor_pos":v(t.player_art[id].position),"authority_pos":v(accepted.players[id].p)})
   rows.append(row)
func hold(name:String,n:int):
 stage=name
 for j in range(n):await step()
func foe()->Dictionary:
 for e in world.zones[0].foes.values():
  if e.get("chapter",-1)==0 and e.get("site",-1)==0:return e
 return {}
func basic_both(eid:int):
 var old=[world.players[1].action_id,world.players[2].action_id]
 var before=foe().get("hp",0.)
 t.target_id=eid
 var ev=InputEventKey.new();ev.keycode=KEY_1;ev.physical_keycode=KEY_1;ev.pressed=true;t.input_event(ev)
 ev=InputEventKey.new();ev.keycode=KEY_1;ev.physical_keycode=KEY_1;ev.pressed=false;t.input_event(ev)
 peer_action_seq+=1
 need(world.action(2,peer_action_seq,Sim.Target.encode(1,eid)),"encoded remote basic queued")
 await step()
 var rr=[]
 for id in [1,2]:
  var p=accepted.players[id];var a=t.player_art[id]
  rr.append({"id":id,"serial":p.action_id,"prior":old[id-1],"action":p.action,"basic_cd":p.basic,"pose_serial":a.pose.previous_action,"pair_mode":mods[id].mode})
  need(p.action==1 and p.action_id==old[id-1]+1 and a.pose.previous_action==p.action_id,"immediate accepted stock receipt "+str(id))
 var hp=foe().get("hp",0.)
 need(hp<before,"actual target HP decreases")
 evt("actual simultaneous local key and encoded remote basic",{"receipts":rr,"hp_before":before,"hp_after":hp})
func run():
 if FileAccess.get_sha256(respath)!="7d4dc86a2bbfe0dc18cb7d57867dba39f65ad12354315b665381f05bcaf608e8":quit(2);return
 var lib=ResourceLoader.load(respath,"AnimationLibrary",ResourceLoader.CACHE_MODE_IGNORE)
 if lib==null:quit(3);return
 idle=lib.get_animation("PAX_Ready_Idle_R2");slash=lib.get_animation("PAX_Basic_Vanguard_Slash_R2")
 var file="user://r11-pair-v17.json"
 if not Store.atomic_json(file,{"version":17,"profiles":{}}) or not ledger.open(file):quit(2);return
 for id in [1,2]:
  var h=ledger.create("R11 QA "+str(id),0,0);hashes[id]=h.hash;keys_by_id[id]=h.key
  need(world.add_player(id,"R11 QA "+str(id),0,0),"PAX admitted");world.apply_profile(world.players[id],h.profile);world.players[id].regional_quests=true
 world.realm_transact=tx
 var home=Story.home(0,0)
 for id in [1,2]:world.players[id].p=home+Vector3(-6.8,0.,float(id-1)*2.)
 for j in range(4):world.step()
 var e=foe();need(not e.is_empty(),"actual home foe")
 if e.is_empty():quit(4);return
 var eid:int=e.id
 for id in [1,2]:world.players[id].p=e.p+Vector3(-1.8,0.,float(id-1)*1.4)
 g=FixtureGame.new();root.add_child(g);t=FixtureRuntime.new(g);g.trial=t;g.add_child(t)
 t.sim=world;t.wants_realm=true;t.realm_build=3257;t.hosting=true;t.running=true;t.joined=true;t.enter_world();t.yaw=-PI/2.;t.distance=10.
 await hold("initial real legacy neutral",12)
 for id in [1,2]:attach(id)
 await hold("neutral blend early",5)
 evt("early actual pre-receipt",mods.values().map(func(m):return m.record))
 stage="early actual attack during transition"
 await basic_both(eid)
 await hold("full legacy fallback and natural neutral",17)
 # Deliberate QA action following a natural neutral interval. No source seek,
 # no request delayed by presentation. Observe actual natural ready phase.
 stage="natural ready window"
 for j in range(52):
  await step()
  if j>=4 and mods.values().all(func(m):return m.mode=="ready" and m.record.seam_to_slash.deg<=3. and m.record.seam_to_slash.m<=.006):break
 evt("later pre-receipt actual neutral",mods.values().map(func(m):return m.record))
 stage="later actual accepted pair"
 await basic_both(eid)
 await hold("full .59 slash and recovery",20)
 # Existing remote actor removal and cold rejoin: no old pose state reuse.
 var old=mods[2];var old_serial=accepted.players[2].action_id
 world.remove_player(2);mods.erase(2);await step()
 var h=ledger.resume(keys_by_id[2])
 need(world.add_player(2,"R11 QA 2",0,0),"remote rejoin")
 if h is Dictionary and h.has("profile"):world.apply_profile(world.players[2],h.profile)
 world.players[2].regional_quests=true;world.players[2].p=world.players[1].p+Vector3(0,0,1.5)
 await step();attach(2)
 evt("cold remote pose state",{"old_serial":old_serial,"new_serial":accepted.players[2].action_id,"mode":mods[2].mode,"age":mods[2].age,"same_node":is_instance_valid(old) and mods[2]==old})
 await hold("rejoin neutral no replay",3)
 var report={"scope":"isolated actual bound skeleton native software/headless 20Hz authority and 60Hz scripted diagnostic, R2 applied solely as final isolated modifier; no gameplay footage or production mount","r2_sha":FileAccess.get_sha256(respath),"rows":rows,"events":events,"failures":failures,"actors":mods.values().map(func(m):return {"eligible":m.eligible_receipts,"fallback":m.fallback_receipts,"faults":m.faults})}
 var f=FileAccess.open(out+"/pair.json",FileAccess.WRITE);f.store_string(JSON.stringify(report,"  "));f.close()
 print("R11 PAIR ",JSON.stringify({"events":events,"failure":failures}))
 t.running=false;quit(0 if failures.is_empty() else 6)
