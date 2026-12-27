extends SceneTree
## Isolated diagnostic. Exact combined Avatar.move_pose/on_action, real
## installed PAX gear and LOD; real authority action/compact receipt.
## Replays ONLY runtime position/yaw interpolation + changed-action dispatch,
## not the full TrialRuntime world. Never mounts Art WIP on live game.
const Avatar=preload("res://realm_avatar.gd")
const Continuity=preload("res://pax_equipped_continuity_r2.gd")
const Motion=preload("res://pax_receipt_locomotion_trial.gd")
const Solver=preload("res://pax_causal_contact_r2.gd")
const Sim=preload("res://trial_sim.gd")
const Protocol=preload("res://trial_protocol.gd")
const InputCode=preload("res://combat_input.gd")
class Fixture extends Node3D:
 var world:Node3D
var scope:Fixture
var a:Array[Node3D]=[]
var sockets:Array[Node3D]=[]
var solver=Solver.new()
var counts:=[0,0]
var updates:=[0,0]
var pre:Array=[[],[]]
var post:Array=[[],[]]
var final:Array=[[],[]]
var checks:=0
var failures:Array[String]=[]
var rows:Array=[]
var traces:Dictionary={}
var native_samples:=0
var caps:=0
var guard_results:Dictionary={}
var motion=Motion.new()
var last_candidate_sample:Dictionary={}
var accepted_observations:=0
var candidate_caps:=0
var base_caps:=0
var direction_observations:=0
var candidate_first_clips:Dictionary={}
var base_first_clips:Dictionary={}
const LOWER=["Root","Pelvis","Thigh.L","Thigh.R","Shin.L","Shin.R","Foot.L","Foot.R","Toe.L","Toe.R"]
func _initialize():run.call_deferred()
func ck(ok:bool,msg:String):
 checks+=1
 if not ok:
  if failures.size()<60:printerr(msg)
  failures.append(msg)
func vec(v:Vector3)->Array:return [v.x,v.y,v.z]
func q4(q:Quaternion)->Array:return [q.x,q.y,q.z,q.w]
func enc(t:Transform3D)->Array:return [vec(t.origin),q4(solver.rot(t)),vec(t.basis.get_scale())]
func enc_pose(p:Array)->Array:
 var out:Array=[]
 for t:Transform3D in p:out.append(enc(t))
 return out
func angle(x:Transform3D,y:Transform3D)->float:return solver.rot(x).angle_to(solver.rot(y))
func max_angle(x:Array,y:Array)->float:
 if x.size()!=56 or y.size()!=56:return INF
 var m:=0.
 for i in 56:m=maxf(m,angle(x[i],y[i]))
 return m
func max_pos(x:Array,y:Array)->float:
 if x.size()!=56 or y.size()!=56:return INF
 var m:=0.
 for i in 56:m=maxf(m,x[i].origin.distance_to(y[i].origin))
 return m
func socket_global(p:Array,index:int)->Transform3D:
 return solver.fk(p)[solver.idx["Hand.R"]]*sockets[index].transform
func on_mod(index:int):
 counts[index]+=1
 post[index]=solver.capture(a[index].bones)
func on_updated(index:int):
 updates[index]+=1
 final[index]=solver.capture(a[index].bones)
func install():
 scope=Fixture.new();root.add_child(scope);scope.world=Node3D.new();scope.add_child(scope.world)
 for i in 2:
  var avatar:=Avatar.new();scope.world.add_child(avatar);avatar.set_process(false)
  ck(avatar.install(scope,0,0,true),"actual full PAX install")
  avatar.set_process(false)
  avatar.anim.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
  avatar.bones.modifier_callback_mode_process=Skeleton3D.MODIFIER_CALLBACK_MODE_PROCESS_MANUAL
  var socket:Node3D=avatar.gear.state[avatar.get_instance_id()].socket
  if i==1:
   avatar.pose.free()
   avatar.pose=Continuity.new()
   avatar.pose.name="GripAndCombat"
   avatar.bones.add_child(avatar.pose)
   avatar.pose.configure(avatar.bones,0,socket.transform)
  a.append(avatar);sockets.append(socket)
 ck(solver.setup(a[0].bones),"actual native original 56 bones")
 await process_frame;await process_frame
 for i in 2:
  a[i].pose.modification_processed.connect(on_mod.bind(i))
  a[i].bones.skeleton_updated.connect(on_updated.bind(i))
  ck(a[i].bones.get_children().filter(func(x):return x is SkeletonModifier3D).size()==1,"one active modifier on each skeleton")
func reset(style:int,choice:int,p:Dictionary):
 motion.clear();last_candidate_sample={}
 for i in 2:
  var av:=a[i]
  av.position=p.p;av.rotation.y=p.yaw;av.rotation.z=0.
  av.prior=av.position;av.down=false;av.gesture=0.;av.speed=0.;av.directional_index=-1
  av.style=style;av.equipped=Vector3i(1,choice,choice);av.refit()
  av.pose.action_style=style;av.pose.weapon_choice=choice;av.pose.previous_action=-1
  av.pose.duration=0.;av.pose.elapsed=0.;av.pose.skill=0;av.pose.armed=true;av.pose.moving=false
  if i==1:av.pose.clear_continuity()
  av.anim.stop(true);av.anim.play("Idle");av.anim.speed_scale=1.;av.anim.advance(0.)
  av.set_meta("action_id",p.action_id)
 await process_frame;await process_frame
func decode(sim)->Dictionary:
 var packet:Dictionary=Protocol.decode(bytes_to_var(var_to_bytes(Protocol.encode(sim.snapshot(),true))),false,true)
 var row:Dictionary=packet.players[1]
 row["test_tick"]=packet.tick
 return row
func enemy(at:Vector3)->Dictionary:
 return {701:{"id":701,"profile":Sim.Combat.profile(2,0),"p":at,"home":at,"hp":5000.,"max_hp":5000.,"base_hp":5000.,"yaw":0.,"cast":{},"wind":0.,"cd":90.,"sequence":0,"alert":true,"site":0,"contributors":{}}}
func build_timeline(style:int,choice:int,kind:int,dir:Vector2,profile:int)->Dictionary:
 var sim:=Sim.new()
 ck(sim.add_player(1,"DynamicPoseQA",0,style),"isolated player")
 sim.phase="wave"
 var p:Dictionary=sim.players[1];p.p=Vector3(0,0,8)
 if style==3:p.hp=p.max_hp-35.
 p.commissions=2;p.weapon_choice=[3,choice];p.armor=[3,choice]
 var weapon:=Sim.Choices.read(Sim.Choices.packet(Sim.zone_for_phase(sim.phase),sim.players,1),1)
 var armor:=Sim.Armor.read(Sim.Armor.packet(Sim.zone_for_phase(sim.phase),sim.players,1),1)
 ck(weapon.roster[1]==choice and armor.roster[1]==choice and Sim.Weapon.tier(p)==1,"actual equipment receipt")
 # Three profiles exercise stationary, bounded normal walking and running.
 var initial_dir:Vector2=[Vector2.ZERO,Vector2.UP*.20,Vector2.UP*.72][profile]
 p.yaw=0.
 sim.foes=enemy(p.p+Vector3(0,0,-1.5))
 var timeline:Array=[decode(sim)]
 var seq:=0
 var before_dodge:=Vector3.ZERO
 for tick in range(1,30):
  seq+=1
  var movement:Vector2=initial_dir
  if tick==17:movement=-dir # stale opposite input on same authority step
  elif tick>17:movement=Vector2.ZERO if profile==0 else -dir*.20
  ck(sim.movement(1,seq,movement),"actual movement sequence")
  if tick==13:
   # Position the in-memory target just ahead of the actual runner. This
   # fixture isolates valid combat receipts; not a world encounter.
   sim.foes=enemy(p.p+Vector3(0,0,-1.5))
   if style==3:p.hp=p.max_hp-35.
   ck(sim.action(1,1,kind),"prior action queued")
  if tick==17:
   before_dodge=p.p
   ck(sim.action(1,2,InputCode.dodge_code(dir)),"dodge queued")
  if tick==18:
   ck(not sim.action(1,2,InputCode.dodge_code(dir)),"authority rejects exact duplicate")
  sim.step()
  timeline.append(decode(sim))
 var prior:Dictionary=timeline[13];var dodge:Dictionary=timeline[17]
 ck(prior.action_id!=timeline[12].action_id and Protocol.visual_action(prior,true)==(6 if kind==Sim.Kit.ALTERNATE else kind),"prior accepted canonical receipt")
 ck(dodge.action_id!=prior.action_id and dodge.action==4,"accepted dodge receipt")
 var displacement:Vector3=dodge.p-before_dodge
 var want:=dir if dir.length_squared()>.001 else Vector2(0,-1).rotated(-float(prior.yaw))
 ck(Vector2(displacement.x,displacement.z).normalized().dot(want)>.99,"authoritative direction despite stale opposite move")
 ck(timeline[18].action_id==dodge.action_id,"duplicate did not make a new receipt")
 return {"timeline":timeline,"delta":vec(displacement),"yaw":dodge.yaw,"serial":dodge.action_id,"prior_kind":Protocol.visual_action(prior,true)}
func frame(row:Dictionary,dt:float,duplicate:=false):
 for i in 2:
  var av:=a[i]
  # Exact relevant TrialRuntime operations, no unverified world mount.
  var target:Vector3=row.p
  if i==1:
   last_candidate_sample=motion.observe(row,int(row.test_tick),1,"wave",av.equipped,InputCode.DIRECTIONAL_DODGE_BUILD,av.rotation.y,av.position,int(av.get_meta("action_id")),dt,not final[1].is_empty(),true,dt)
   if last_candidate_sample.clear_history:av.pose.clear_continuity()
   if last_candidate_sample.accepted_dodge:accepted_observations+=1
   if last_candidate_sample.direction_valid:direction_observations+=1
  av.position=target if av.position.distance_to(target)>4.0 else av.position.lerp(target,minf(1.,dt*14.))
  av.rotation.y=lerp_angle(av.rotation.y,float(row.yaw),minf(1.,dt*14.))
  av.rotation.z=1.20 if row.hp<=0 else 0.
  av.down=row.hp<=0
  if row.action_id!=av.get_meta("action_id"):
   av.set_meta("action_id",row.action_id)
   av.on_action(Protocol.visual_action(row,true),int(row.action_id))
  if duplicate:
   var old_elapsed:float=av.pose.elapsed
   av.on_action(Protocol.visual_action(row,true),int(row.action_id))
   ck(old_elapsed==av.pose.elapsed,"same receipt does not restart native action")
  if i==1:
   # Test-only ingress into exact original selector: replace only its
   # delta sample, not actual actor position, action or game authority.
   av.prior=av.position-last_candidate_sample.velocity*dt
  av.move_pose(dt)
  av.anim.advance(dt)
  pre[i]=solver.capture(av.bones)
  counts[i]=0;updates[i]=0
  av.bones.advance(dt)
 await process_frame
 native_samples+=1
 for i in 2:
  var av:=a[i]
  ck(counts[i]==1 and updates[i]==1,"exact one modifier and one skin update per sample")
  ck(max_angle(post[i],final[i])<.002 and max_pos(post[i],final[i])<.00002,"actual postmodifier agrees with finalized skin")
  var outside:Array=solver.capture(av.bones)
  ck(max_angle(outside,pre[i])<.002 and max_pos(outside,pre[i])<.00002,"engine restored unique premodifier base")
  for name_ in LOWER:
   var idx:int=solver.idx[name_]
   ck(pre[i][idx].is_equal_approx(post[i][idx]),"gear never modifies lower chain "+name_)
  for name_ in ["Foot.L","Foot.R","Toe.L","Toe.R"]:
   var idx:int=solver.idx[name_]
   ck(solver.fk(pre[i])[idx].origin.distance_to(solver.fk(post[i])[idx].origin)<.00002,"unchanged lower FK")
 ck(a[0].position.is_equal_approx(a[1].position) and is_equal_approx(a[0].rotation.y,a[1].rotation.y),"exact presentation root/yaw unchanged")
 ck(last_candidate_sample.velocity.length()<=Motion.MAX_ORDINARY_MPS+.001,"bounded independent ordinary velocity")
 ck(a[1].pose.last_base.size()==56 and a[1].pose.last_final.size()==56,"candidate pre/final separately retained")
 if a[1].pose.last_base.size()==56:
  for i in 56:
   ck(a[1].pose.last_base[i].angle_to(solver.rot(pre[1][i]))<.002 and a[1].pose.last_final[i].angle_to(solver.rot(post[1][i]))<.002,"candidate actual pre/final, no post fed back")
   ck((a[1].pose.last_base[i]*a[1].pose.last_additive[i]).normalized().angle_to(a[1].pose.last_final[i])<.002,"candidate reconstructed displayed additive")
 ck(a[0].pose.elapsed==a[1].pose.elapsed,"unchanged action clock")
func rate_dt(rate:String,k:int)->float:
 return 1./float(rate) if rate!="jitter" else [1./60.,1./38.,1./90.,1./48.,1./120.][k%5]
func run_case(style:int,choice:int,kind:int,dir:Vector2,rate:String,idx:int):
 var profile:=posmod(idx+style+choice+["60","30","120","jitter"].find(rate),3)
 var receipt:=build_timeline(style,choice,kind,dir,profile)
 var timeline:Array=receipt.timeline
 await reset(style,choice,timeline[0])
 var k:=0;var t:=0.;var cut_time:=-1.
 var old_local:Array=[Transform3D.IDENTITY,Transform3D.IDENTITY]
 var old_world:Array=[Transform3D.IDENTITY,Transform3D.IDENTITY]
 var old_final:Array=[[],[]]
 var old_base:Array=[]
 var peak_local:=[0.,0.];var peak_world:=[0.,0.];var peak_rot:=[0.,0.]
 var peak_post_local:=[0.,0.];var peak_post_rot:=[0.,0.]
 var first_step:=[0.,0.];var first_step_rot:=[0.,0.];var first_world:=[0.,0.]
 var base_at_cut:=0.;var peak_base_rate:=0.;var peak_root_rate:=0.
 var candidate_rate_max:=0.;var candidate_overcap:=0;var candidate_clip_names:Dictionary={}
 var old_candidate_base:Array=[];var peak_candidate_base_rate:=0.;var candidate_first_clip:=""
 var candidate_accepted:=0;var candidate_direction:=0
 var root_old:=a[0].position
 var prior_clip:="";var first_clip:="";var clip_names:Dictionary={}
 var rate_max:=0.;var overcap:=0
 var trace:Array=[]
 var actual_count:=0
 var trace_it:=rate=="60" and (idx%12)==0
 var dodge_end:=false
 var prior_elapsed:=0.
 while t<1.4-1e-8:
  var dt:=minf(rate_dt(rate,k),1.4-t);t+=dt;k+=1
  var ix:=mini(timeline.size()-1,floori((t+.0000001)/Sim.TICK))
  var p:Dictionary=timeline[ix]
  var new_cut:bool= cut_time<0. and p.action_id==receipt.serial
  var duplicate:=cut_time>=0. and t-cut_time>.06 and t-cut_time<=.06+dt
  if new_cut:
   cut_time=t;prior_clip=a[0].anim.current_animation;prior_elapsed=a[0].pose.elapsed
  await frame(p,dt,duplicate)
  if last_candidate_sample.accepted_dodge:candidate_accepted+=1
  if last_candidate_sample.direction_valid:candidate_direction+=1
  var root_delta:=a[0].position.distance_to(root_old)
  root_old=a[0].position
  var local:Array=[socket_global(post[0],0),socket_global(post[1],1)]
  var world:Array=[a[0].bones.global_transform*local[0],a[1].bones.global_transform*local[1]]
  if cut_time>=0.:
   actual_count+=1
   if new_cut:
    if trace_it:
     trace.append({"t":-dt,"dt":dt,"receipt_tick":ix-1,"clip":prior_clip,"base":enc_pose(old_base),"baseline":enc_pose(old_final[0]),"candidate_base":enc_pose(old_candidate_base),"candidate":enc_pose(old_final[1]),"baseline_socket":enc(old_local[0]),"candidate_socket":enc(old_local[1]),"baseline_world_socket":enc(old_world[0]),"candidate_world_socket":enc(old_world[1]),"note":"previous finalized sample; no future pose used"})
    ck(a[1].pose.skill==4 and a[1].pose.previous_action==receipt.serial and a[1].pose.duration==.38,"actual action received unchanged")
    ck(last_candidate_sample.accepted_dodge,"adjacent actual decoded dodge")
    candidate_first_clip=a[1].anim.current_animation
    candidate_first_clips[candidate_first_clip]=int(candidate_first_clips.get(candidate_first_clip,0))+1
    base_first_clips[a[0].anim.current_animation]=int(base_first_clips.get(a[0].anim.current_animation,0))+1
    first_clip=a[0].anim.current_animation
    base_at_cut=max_angle(old_base,pre[0])
   if a[0].pose.elapsed>=.18:
    ck(not a[1].pose.seam_active,"no continuation after original .18 seam window")
   if a[0].pose.elapsed>=.38:dodge_end=true
   peak_root_rate=maxf(peak_root_rate,root_delta/dt)
   peak_base_rate=maxf(peak_base_rate,max_angle(old_base,pre[0])/dt)
   rate_max=maxf(rate_max,a[0].anim.speed_scale)
   candidate_rate_max=maxf(candidate_rate_max,a[1].anim.speed_scale)
   if is_equal_approx(a[1].anim.speed_scale,3.25):candidate_overcap+=1
   candidate_clip_names[a[1].anim.current_animation]=true
   if not old_candidate_base.is_empty():peak_candidate_base_rate=maxf(peak_candidate_base_rate,max_angle(old_candidate_base,pre[1])/dt)
   if is_equal_approx(a[0].anim.speed_scale,3.25):overcap+=1
   clip_names[a[0].anim.current_animation]=true
   ck(a[0].directional_index==-1 if a[0].pose.elapsed<a[0].pose.duration else true,"current selector excludes directional clips during combat")
   for i in 2:
    var v:float=local[i].origin.distance_to(old_local[i].origin)/dt
    var w:float=max_angle(post[i],old_final[i])/dt
    var vw:float=world[i].origin.distance_to(old_world[i].origin)/dt
    peak_local[i]=maxf(peak_local[i],v);peak_world[i]=maxf(peak_world[i],vw);peak_rot[i]=maxf(peak_rot[i],w)
    if new_cut:
     first_step[i]=v*dt;first_step_rot[i]=w*dt;first_world[i]=vw*dt
    else:
     peak_post_local[i]=maxf(peak_post_local[i],v);peak_post_rot[i]=maxf(peak_post_rot[i],w)
   if trace_it:
    trace.append({"t":t-cut_time,"dt":dt,"receipt_tick":ix,"clip":a[0].anim.current_animation,"rate":a[0].anim.speed_scale,"action_elapsed":a[0].pose.elapsed,"root":vec(a[0].position),"yaw":a[0].rotation.y,"base":enc_pose(pre[0]),"baseline":enc_pose(post[0]),"candidate":enc_pose(post[1]),"candidate_base":enc_pose(pre[1]),"candidate_clip":a[1].anim.current_animation,"candidate_rate":a[1].anim.speed_scale,"ordinary_velocity":vec(last_candidate_sample.velocity),"accepted_dodge":last_candidate_sample.accepted_dodge,"direction_valid":last_candidate_sample.direction_valid,"heading_actor_local":[last_candidate_sample.heading_actor_local.x,last_candidate_sample.heading_actor_local.y] if last_candidate_sample.direction_valid else null,"baseline_socket":enc(local[0]),"candidate_socket":enc(local[1]),"baseline_world_socket":enc(world[0]),"candidate_world_socket":enc(world[1])})
  old_candidate_base=pre[1].duplicate()
  old_local=local;old_world=world;old_final=[post[0].duplicate(),post[1].duplicate()];old_base=pre[0].duplicate()
 ck(cut_time>0. and dodge_end,"observed entire .38s action")
 ck(candidate_accepted==1,"exactly one accepted motion receipt; no duplicate")
 ck(candidate_direction==1,"actual displacement heading, including zero-input facing dodge")
 caps+=overcap
 candidate_caps+=candidate_overcap
 var r={"style":style,"choice":choice,"prior":receipt.prior_kind,"dir":[dir.x,dir.y],"profile":profile,"rate":rate,"authority_delta":receipt.delta,"receipt_yaw":receipt.yaw,"prior_elapsed":prior_elapsed,"first_clip":first_clip,"prior_clip":prior_clip,"clips":clip_names.keys(),"peak_rate":rate_max,"run_cap_frames":overcap,"base_first_rad":base_at_cut,"peak_base_rad_s":peak_base_rate,"peak_root_m_s":peak_root_rate,"first_local_m":first_step,"first_joint_rad":first_step_rot,"first_world_m":first_world,"peak_local_m_s":peak_local,"peak_world_m_s":peak_world,"peak_joint_rad_s":peak_rot,"postcut_peak_local_m_s":peak_post_local,"postcut_peak_joint_rad_s":peak_post_rot,"frames":actual_count}
 r["candidate_first_clip"]=candidate_first_clip;r["candidate_clips"]=candidate_clip_names.keys();r["candidate_peak_rate"]=candidate_rate_max;r["candidate_cap_frames"]=candidate_overcap;r["peak_candidate_base_rad_s"]=peak_candidate_base_rate;r["accepted_observations"]=candidate_accepted;r["direction_observations"]=candidate_direction
 rows.append(r)
 if trace_it:traces[str(idx)+"_"+rate]=trace
func guards():
 # Exact Art R1 diagnostic: positive finite hitch clears state AND returns
 # before production clock advance. Demonstrate discrepancy with same
 # actual prior/dodge receipt; NOT a proposed new live modifier.
 var receipt:=build_timeline(0,1,3,Vector2.RIGHT,2)
 var line:Array=receipt.timeline
 await reset(0,1,line[0])
 for tick in range(1,18):
  await frame(line[tick],.05)
 var before:float=a[0].pose.elapsed
 var was_active:bool=a[1].pose.seam_active
 for av in a:av.pose.advance(.12)
 var old:float=a[0].pose.elapsed;var cand:float=a[1].pose.elapsed
 guard_results["finite_hitch"]={"prior_elapsed":before,"r2_seam_before":was_active,"baseline_elapsed":old,"candidate_elapsed":cand,"lost_seconds":old-cand,"candidate_history_cleared":a[1].pose.last_additive.is_empty()}
 ck(is_equal_approx(old-before,.12) and is_equal_approx(cand,old) and a[1].pose.last_additive.is_empty(),"R2 finite positive hitch consumes same time as original")
func motion_guards():
 # Actual zero-displacement dodge at the original wave boundary. No injected
 # position change in the accepted tick, authority's own walk clamps.
 var sim:=Sim.new()
 ck(sim.add_player(1,"WallQA",0,0),"actual wall actor")
 sim.phase="wave";sim.players[1].p=Vector3(15.45,0,8)
 var before:=decode(sim)
 ck(sim.movement(1,1,Vector2.ZERO),"stationary wall movement")
 ck(sim.action(1,1,InputCode.dodge_code(Vector2.RIGHT)),"wall dodge queued")
 sim.step()
 var after:=decode(sim)
 ck(after.action_id==before.action_id+1 and after.action==4 and Vector2(after.p.x-before.p.x,after.p.z-before.p.z).length()<.001,"actual accepted fully blocked dodge")
 var b:=Motion.new()
 var gear:=Vector3i(1,1,1)
 var boot:=InputCode.DIRECTIONAL_DODGE_BUILD
 var seed:=b.observe(before,before.test_tick,1,"wave",gear,boot,before.yaw,before.p,before.action_id,.016,true,true,.016)
 var wall:=b.observe(after,after.test_tick,1,"wave",gear,boot,before.yaw,before.p,before.action_id,.016,true,true,.016)
 ck(wall.accepted_dodge and not wall.direction_valid and not wall.has("heading_actor_local") and wall.velocity==Vector3.ZERO,"zero displacement unknown; no heading or running")
 var repeated:=b.observe(after,after.test_tick,1,"wave",gear,boot,before.yaw,before.p,after.action_id,.016,true,true,.016)
 ck(not repeated.accepted_dodge and not repeated.direction_valid,"retained receipt does not restart")
 var results:Dictionary={"wall_authority_delta":vec(after.p-before.p),"wall_serial":after.action_id,"zero_direction_unknown":not wall.direction_valid}
 # Use actual decoded adjacent nonzero accepted receipt and replay altered
 # scope/data for fail-closed negative controls only (not altered authority).
 var receipt:=build_timeline(1,2,3,Vector2.LEFT,2)
 var line:Array=receipt.timeline
 var r0:Dictionary=line[15];var r1:Dictionary=line[16];var r2:Dictionary=line[17]
 for name_ in ["gap","epoch","fit","phase","down","travel","link","root_snap","legacy","conflict","malformed","stale","outlier","serial_gap"]:
  b=Motion.new()
  b.observe(r0,r0.test_tick,3,"wave",gear,boot,r0.yaw,r0.p,r0.action_id,.016,true,true,.016)
  b.observe(r1,r1.test_tick,3,"wave",gear,boot,r1.yaw,r1.p,r1.action_id,.016,true,true,.016)
  var bad:Dictionary=r2.duplicate(true)
  var tick:int=r2.test_tick;var epoch:=3;var phase:="wave";var fit:=gear;var build:=boot;var pos:Vector3=r1.p;var link:=true
  match name_:
   "gap":tick+=1
   "epoch":epoch+=1
   "fit":fit.y=2
   "phase":phase="wilds"
   "down":bad.hp=0.
   "travel":bad.travel_lock=.1
   "link":link=false
   "root_snap":pos+=Vector3(20,0,0)
   "legacy":build-=1
   "conflict":bad=r1.duplicate(true);bad.p+=Vector3(.02,0,0);tick=r1.test_tick
   "malformed":bad.yaw=NAN
   "stale":bad=r1.duplicate(true);tick=r1.test_tick
   "outlier":bad=r1.duplicate(true);bad.p+=Vector3(2,0,0);tick=r1.test_tick+1
   "serial_gap":bad.action_id+=3
  var res:=b.observe(bad,tick,epoch,phase,fit,build,r1.yaw,pos,r1.action_id,.016,true,link,.016)
  if name_=="stale":
   for i in 10:res=b.observe(bad,tick,epoch,phase,fit,build,r1.yaw,pos,r1.action_id,.016,true,link,.016)
  ck(not res.direction_valid and not res.accepted_dodge and res.velocity==Vector3.ZERO and res.clear_history,"negative motion scope clears "+name_+" "+str(res))
  results[name_]=res.reason
 guard_results["receipt_motion"]=results
func run():
 var args:=OS.get_cmdline_user_args()
 if args.size()<2 or args[0]!="--isolated-dynamic-selector":quit(2);return
 await install()
 var max_cases:=9999 if args.size()<3 else int(args[2])
 var start_case:=0 if args.size()<4 else int(args[3])
 var dirs:=[Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT,Vector2(-1,-1).normalized(),Vector2(1,-1).normalized(),Vector2(-1,1).normalized(),Vector2(1,1).normalized(),Vector2.ZERO]
 var cases:Array=[]
 for style in 4:
  for choice in 3:
   for kind in [1,2,3,Sim.Kit.ALTERNATE]:
    for dir:Vector2 in dirs:cases.append([style,choice,kind,dir])
 for i in range(start_case,mini(cases.size(),start_case+max_cases)):
  var c:Array=cases[i]
  for rate in ["60","30","120","jitter"]:
   await run_case(c[0],c[1],c[2],c[3],rate,i)
  if i%12==0:print("dynamic cases ",rows.size(),"/",mini(cases.size()-start_case,max_cases)*4," errors ",failures.size())
 await guards()
 motion_guards()
 var report={"status":"HOLD receipt-ordinary locomotion selection trial, original vs R2 clock plus independent receipt delta, actual native installed avatars, real decoded snapshots, no full game/graphics/Windows/mount","checks":checks,"failures":failures,"native_frame_pairs":native_samples,"run_cap_frames":caps,"guards":guard_results,"cases":rows,"actual_directions_optional_asset":a[0].directional_ready,"start_case":start_case,"case_count":mini(cases.size()-start_case,max_cases),"candidate_cap_frames":candidate_caps,"accepted_observations":accepted_observations,"direction_observations":direction_observations,"candidate_first_clips":candidate_first_clips,"baseline_first_clips":base_first_clips}
 var out:=FileAccess.open(args[1],FileAccess.WRITE);out.store_string(JSON.stringify(report,"  ",true)+"\n");out.close()
 var trace_file:=FileAccess.open(args[1]+".traces.json",FileAccess.WRITE);trace_file.store_string(JSON.stringify(traces,"",true)+"\n");trace_file.close()
 print("DYNAMIC SELECTOR ",checks-failures.size(),"/",checks," cases ",rows.size()," frame pairs ",native_samples)
 scope.free();quit(2 if not failures.is_empty() else 0)
