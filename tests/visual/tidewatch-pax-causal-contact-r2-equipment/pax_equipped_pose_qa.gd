extends SceneTree
## Native isolated PAX rig, exact cumulative controller and production gear
## socket/modifier. Uses no substitute weapon meshes and no realm connection.
const Avatar=preload("res://realm_avatar.gd")
const Solver=preload("res://pax_causal_contact_r2.gd")
const Sim=preload("res://trial_sim.gd")
const Protocol=preload("res://trial_protocol.gd")
const InputCode=preload("res://combat_input.gd")
const TRACE="--trace"
var checks:=0
var failures:Array[String]=[]
var a:Node3D
var kit:Node3D
var socket:Node3D
var s:Skeleton3D
var solver=Solver.new()
var observations:Array=[]
var actions:Array=[]
var callbacks:Array=[]
var native_rest:Array[Transform3D]=[]
var fingers:Array[int]=[]
var hand:int
var chest:int
func _initialize():run.call_deferred()
func ck(ok:bool,msg:String):
 checks+=1
 if not ok:failures.append(msg);printerr(msg)
func v3(x:Array)->Vector3:return Vector3(x[0],x[1],x[2])
func q4(x:Array)->Quaternion:return Quaternion(x[0],x[1],x[2],x[3]).normalized()
func vec(x:Vector3)->Array:return [x.x,x.y,x.z]
func transform_array(x:Transform3D)->Array:return [vec(x.origin),vec(x.basis.x),vec(x.basis.y),vec(x.basis.z)]
func decode_pose(row:Dictionary)->Array[Transform3D]:
 var out:Array[Transform3D]=[]
 for b in row.pose:out.append(Transform3D(Basis(q4(b[1])).scaled(v3(b[2])),v3(b[0])))
 return out
func angle(x:Transform3D,y:Transform3D)->float:return solver.rot(x).angle_to(solver.rot(y))
func delta(x:Transform3D,y:Transform3D)->float:return x.origin.distance_to(y.origin)
func finite_pose(p:Array[Transform3D])->bool:
 for t in p:
  if not t.is_finite():return false
 return true
func reset_controller(style:int,choice:int):
 a.style=style;a.equipped=Vector3i(0,choice,0)
 a.down=false;a.gesture=0.;a.speed=0.;a.directional_index=-1
 a.prior=a.position
 a.pose.action_style=style;a.pose.weapon_choice=choice
 a.pose.previous_action=-1;a.pose.duration=0.;a.pose.elapsed=0.;a.pose.moving=false
 a.pose.skill=0;a.pose.armed=true
 a.anim.stop(true);a.anim.play("Idle");a.anim.advance(0.)
func current_socket()->Transform3D:
 return s.get_bone_global_pose(hand)*socket.transform
func set_base(p:Array[Transform3D]):
 solver.apply_pose(s,p)
func sample_pose()->Array[Transform3D]:
 return solver.capture(s)
func run_trace(label:String,rows:Array,style:int,choice:int):
 reset_controller(style,choice)
 var feet_error:=0.;var toe_error:=0.;var changed_fingers:=0
 var first_grip_error:=0.;var socket_error:=0.;var double_offset:=0.
 var max_socket_speed:=0.;var max_socket_turn:=0.;var changes:=0
 var grip_double_rad:=0.;var base_socket:Transform3D;var past:Transform3D
 var prev_time:=-1.;var plant_frames:=0
 for row:Dictionary in rows:
  var bp:=decode_pose(row)
  ck(bp.size()==56 and finite_pose(bp),"valid native trace "+label)
  a.position=v3(row.root);a.rotation.y=float(row.yaw)-PI
  # Actual stopped/moving flag follows display velocity in this experiment.
  # Current controller not wired to R2; base pose supplied by exact trace.
  a.pose.moving=true
  set_base(bp)
  var before:=sample_pose()
  var global_before:=solver.fk(before)
  base_socket=current_socket()
  a.pose.apply_pose(s);s.force_update_all_bone_transforms()
  var after:=sample_pose()
  var global_after:=solver.fk(after)
  ck(finite_pose(after),"finite production postmodifier "+label)
  for name_ in ["Root","Pelvis","Thigh.L","Thigh.R","Shin.L","Shin.R","Foot.L","Foot.R","Toe.L","Toe.R"]:
   var i:int=solver.idx[name_]
   ck(before[i].is_equal_approx(after[i]),"lower local unchanged "+name_)
  for side in ["L","R"]:
   var fi:int=solver.idx["Foot."+side];var ti:int=solver.idx["Toe."+side]
   feet_error=maxf(feet_error,delta(global_before[fi],global_after[fi]))
   toe_error=maxf(toe_error,delta(global_before[ti],global_after[ti]))
   if row.plant[side]:plant_frames+=1
  for i in fingers:
   if angle(before[i],after[i])>.01:changed_fingers+=1
  var g:=current_socket()
  var expected:=global_after[hand]*socket.transform
  socket_error=maxf(socket_error,delta(g,expected))
  first_grip_error=maxf(first_grip_error,delta(g,base_socket))
  ck(g.is_equal_approx(expected),"rigid bone-relative socket follows final hand")
  var world_g:=Transform3D(Basis(Vector3.UP,float(row.yaw)),v3(row.root))*g
  var time:float=row.t
  if prev_time>=0. and time>prev_time:
   max_socket_speed=maxf(max_socket_speed,delta(world_g,past)/(time-prev_time))
   max_socket_turn=maxf(max_socket_turn,angle(world_g,past)/(time-prev_time))
  past=world_g;prev_time=time
  # Negative control: feeding a post-modifier pose back into the same
  # additive grip layer curls a second time. Do not mount such a pipeline.
  a.pose.apply_pose(s);s.force_update_all_bone_transforms()
  var double:=sample_pose()
  for i in fingers:
   grip_double_rad=maxf(grip_double_rad,angle(double[i],after[i]))
  double_offset=maxf(double_offset,delta(current_socket(),g))
  changes+=1
 ck(feet_error<.00001 and toe_error<.00001,"gear arm/finger-only layer preserves native ankle/toe FK")
 ck(changed_fingers>0 and grip_double_rad>.1,"non-idempotent real grip: prohibit double-application")
 ck(first_grip_error<.00001 and double_offset<.00001,"finger curl does not move hand socket")
 observations.append({"trace":label,"style":style,"choice":choice,"samples":changes,"plant_samples":plant_frames,"finger_changes":changed_fingers,"max_ankle_delta_mm":feet_error*1000.,"max_toe_delta_mm":toe_error*1000.,"max_socket_fk_error_mm":socket_error*1000.,"max_single_curl_socket_delta_mm":first_grip_error*1000.,"max_double_curl_socket_delta_mm":double_offset*1000.,"max_extra_double_curl_rad":grip_double_rad,"max_socket_speed_m_s":max_socket_speed,"max_socket_angle_rad_s":max_socket_turn})
func wire_decode(sim)->Dictionary:
 var data:Dictionary=Protocol.decode(bytes_to_var(var_to_bytes(Protocol.encode(sim.snapshot(),true))),false,true)
 return data.players[1]
func action_test(style:int,choice:int,dir:Vector2,base:Array[Transform3D],prior_action:=3):
 reset_controller(style,choice)
 var sim:=Sim.new()
 ck(sim.add_player(1,"GearPoseQA",0,style),"isolated PAX player")
 sim.phase="wave"
 var p:Dictionary=sim.players[1];p.p=Vector3(0,0,8)
 if style==3:p.hp=p.max_hp-35. # legitimate wounded-healer fixture; full-health sustain rejected
 # Seed valid earned equipment ownership in an isolated in-memory fixture.
 # This tests exact side-channel serialization, not earning/crafting or a
 # full runtime mount. No v17 write.
 p.commissions=2
 p.weapon_choice=[3,choice]
 p.armor=[3,choice]
 var weapon_view:=Sim.Choices.read(Sim.Choices.packet(Sim.zone_for_phase(sim.phase),sim.players,1),1)
 var armor_view:=Sim.Armor.read(Sim.Armor.packet(Sim.zone_for_phase(sim.phase),sim.players,1),1)
 ck(not weapon_view.is_empty() and weapon_view.roster[1]==choice,"owned weapon selection receipt")
 ck(not armor_view.is_empty() and armor_view.roster[1]==choice,"owned chest selection receipt")
 ck(Sim.Weapon.tier(p)==1,"seeded Wayfarer tier")
 a.equipped=Vector3i(Sim.Weapon.tier(p),weapon_view.roster[1],armor_view.roster[1])
 if prior_action!=3:
  var at:Vector3=p.p+Vector3(0,0,-1.5)
  sim.foes={701:{"id":701,"profile":Sim.Combat.profile(2,0),"p":at,"home":at,"hp":5000.,"max_hp":5000.,"base_hp":5000.,"yaw":0.,"cast":{},"wind":0.,"cd":90.,"sequence":0,"alert":true,"site":0,"contributors":{}}}
  # Healer alternate requires an injured living target, not a foe.
  if style==3:p.hp=p.max_hp-35.
 # Actual queued gameplay receipt, not synthesized animation event.
 var old:=wire_decode(sim)
 ck(sim.action(1,1,prior_action),"queue prior action "+str(prior_action))
 sim.step()
 var row:=wire_decode(sim)
 if row.action_id==old.action_id:
  ck(false,"prior action did not produce committed receipt "+str([style,choice,prior_action]));return
 var first_kind:int=Protocol.visual_action(row,true)
 a.on_action(first_kind,int(row.action_id))
 ck(a.pose.skill==first_kind and a.pose.previous_action==row.action_id,"actual receipt owns visual serial")
 a.pose.advance(.16)
 var prev_elapsed:float=a.pose.elapsed
 a.on_action(first_kind,int(row.action_id))
 ck(a.pose.elapsed==prev_elapsed,"repeat same serial does not restart action")
 set_base(base);a.pose.apply_pose(s);s.force_update_all_bone_transforms()
 var prev:=sample_pose();var g_before:=current_socket()
 # Deliberately stale opposite move: explicit reliable direction is used.
 var origin:Vector3=p.p
 var expected_dir:=dir if dir.length_squared()>.001 else Vector2(0,-1).rotated(-float(p.yaw))
 ck(sim.action(1,2,InputCode.dodge_code(dir)),"queue directional dodge")
 ck(sim.movement(1,1,-dir),"opposite continuing input")
 sim.step()
 var dodge:=wire_decode(sim)
 ck(dodge.action==4 and dodge.action_id!=row.action_id,"authority committed dodge, one new decoded serial")
 ck(dodge.p.distance_to(p.p)<.00001 and absf(dodge.yaw-float(p.yaw))<.00001,"wire target/yaw parity")
 var displacement:Vector3=dodge.p-origin
 ck(Vector2(displacement.x,displacement.z).normalized().dot(expected_dir)>.99,"explicit direction over stale opposite movement")
 # Existing controller receives canonical visual action=4, not signed input.
 a.on_action(Protocol.visual_action(dodge,true),int(dodge.action_id))
 ck(a.pose.skill==4 and a.pose.previous_action==dodge.action_id and is_equal_approx(a.pose.duration,.38) and a.pose.elapsed==0.,"dodge immediately owns gear pose")
 a.pose.moving=true
 set_base(base);a.pose.apply_pose(s);s.force_update_all_bone_transforms()
 var current:=sample_pose();var g_after:=current_socket()
 var max_seam:=0.
 for i in current.size():max_seam=maxf(max_seam,angle(prev[i],current[i]))
 a.pose.advance(.19)
 set_base(base);a.pose.apply_pose(s);s.force_update_all_bone_transforms()
 var mid:=sample_pose();var g_mid:=current_socket()
 ck(finite_pose(mid),"finite dodge mid-frame")
 ck(mid[solver.idx["Foot.L"]].is_equal_approx(base[solver.idx["Foot.L"]]) and mid[solver.idx["Foot.R"]].is_equal_approx(base[solver.idx["Foot.R"]]),"dodge equipped modifier does not itself author feet")
 ck(a.pose.elapsed<.38,"dodge active duration")
 # Downed controller cancels presentation action before advance.
 a.down=true;a.move_pose(1./60.)
 ck(a.pose.elapsed==a.pose.duration and a.gesture==0. and a.speed==0.,"downed clears pose/move")
 actions.append({"style":style,"choice":choice,"weapon_tier":a.equipped.x,"chest_choice":a.equipped.z,"command_dir":[dir.x,dir.y],"decoded_action":dodge.action,"decoded_serial":dodge.action_id,"authority_delta_m":vec(displacement),"decoded_yaw":dodge.yaw,"prior_action":first_kind,"prior_duration":prev_elapsed,"initial_pose_jump_rad":max_seam,"initial_socket_jump_mm":delta(g_before,g_after)*1000.,"mid_dodge_socket_from_initial_mm":delta(g_after,g_mid)*1000.,"dodge_modifier_duration_s":.38})
func run():
 var args=OS.get_cmdline_user_args()
 if args.size()!=3 or args[0]!="--isolated-gear-qa":quit(2);return
 var traces=JSON.parse_string(FileAccess.get_file_as_string(args[1]))
 if not traces is Dictionary:quit(2);return
 a=Avatar.new();root.add_child(a);a.set_process(false);a.race=0
 a.body=(load("res://pax-rig-v1.glb") as PackedScene).instantiate()
 a.add_child(a.body);a.body.rotation.y=PI
 s=a.body.find_children("*","Skeleton3D",true,false)[0]
 a.bones=s
 a.anim=a.body.find_children("*","AnimationPlayer",true,false)[0]
 a.anim.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
 ck(solver.setup(s),"exact 56-bone rig")
 hand=s.find_bone("Hand.R");chest=s.find_bone("Chest")
 kit=Avatar.Kit.new()
 # Actual socket/skin attachment constructor, without _ready() loading
 # unavailable original review weapon/armor meshes. No replacements.
 kit.start_peer(a.get_instance_id(),{"model":a.body,"race":0})
 socket=kit.state[a.get_instance_id()].socket
 ck(socket.transform.is_equal_approx(kit.mount_transform(0,s)),"actual production grip pivot")
 a.pose=Avatar.Pose.new();s.add_child(a.pose)
 a.pose.configure(s,0,socket.transform)
 a.pose.active=false # explicit single post-animation application per sample
 for j in a.pose.joints:fingers.append(j.bone)
 ck(fingers.size()>0,"configured actual grip joints")
 # Preserve original authored rig and animations; R2 only as trace data.
 var labels=traces.keys();labels.sort()
 for label in labels:
  for style in 4:
   # Moving nonaction grip independent of choice (still probe representative 0).
   run_trace(label,traces[label].rows,style,0)
 # Current controller cannot preserve an externally selected R2 phase:
 # its exact move_pose() picks legacy Run and speed clamps to 3.25.
 # This is a negative ownership probe, not mounting the R2 as gameplay.
 reset_controller(0,0)
 var lib:=load("res://PAX-Forward-Motion-R2.tres") as AnimationLibrary
 ck(a.anim.add_animation_library(&"forward_probe",lib)==OK,"exact R2 probe library")
 a.anim.play("forward_probe/RunForward_56_R2");a.anim.advance(0.)
 a.anim.seek(.23,true)
 a.speed=5.6;a.prior=Vector3.ZERO;a.position=Vector3(0,0,-5.6/60.)
 a.move_pose(1./60.)
 ck(a.anim.current_animation=="Run" and is_equal_approx(a.anim.speed_scale,5.6/1.85),"current controller replaces external R2 phase with legacy Run")
 var ownership={"external_clip":"forward_probe/RunForward_56_R2","external_phase_s":.23,"actual_selected_clip":a.anim.current_animation,"actual_rate":a.anim.speed_scale,"actual_legacy_blend_s":.10}
 var base:=decode_pose(traces[labels[0]].rows[0])
 for style in 4:
  for choice in 3:
   for dir in [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT,Vector2(-1,-1).normalized(),Vector2(1,-1).normalized(),Vector2(-1,1).normalized(),Vector2(1,1).normalized()]:
    action_test(style,choice,dir,base)
   action_test(style,choice,Vector2.ZERO,base)
   for prior_action in [1,2,Sim.Kit.ALTERNATE]:
    action_test(style,choice,Vector2.RIGHT,base,prior_action)
 var report={"status":"diagnostic only; actual controller, arm/finger modifier and exact mount; original weapon meshes/armor/LOD not loaded; no release or positive equipped collision/visual acceptance","checks":checks,"failures":failures,"grip_joint_count":fingers.size(),"grip_joint_names":[],"ownership_probe":ownership,"socket_mount":transform_array(socket.transform),"trace_observations":observations,"action_observations":actions}
 for i in fingers:report.grip_joint_names.append(s.get_bone_name(i))
 var f=FileAccess.open(args[2],FileAccess.WRITE)
 f.store_string(JSON.stringify(report,"  ",true)+"\n");f.close()
 print("PAX EQUIPPED POSE DIAGNOSTIC: ",checks-failures.size(),"/",checks,"; trace cases ",observations.size(),"; authority action cases ",actions.size())
 a.free();kit.free()
 quit(2 if not failures.is_empty() else 0)
