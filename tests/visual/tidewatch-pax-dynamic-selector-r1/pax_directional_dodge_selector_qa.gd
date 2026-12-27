extends SceneTree
## Negative control on the exact Art directional R1 library. Only isolated
## native controller. No production path or mount, no new directional clip.
const Avatar=preload("res://realm_avatar.gd")
const Sim=preload("res://trial_sim.gd")
const Protocol=preload("res://trial_protocol.gd")
const InputCode=preload("res://combat_input.gd")
class Fixture extends Node3D:
 var world:Node3D
var checks:=0
var failures:Array[String]=[]
var records:Array=[]
func _initialize():run.call_deferred()
func ck(ok:bool,msg:String):
 checks+=1
 if not ok:failures.append(msg);printerr(msg)
func wire(sim)->Dictionary:
 return Protocol.decode(bytes_to_var(var_to_bytes(Protocol.encode(sim.snapshot(),true))),false,true).players[1]
func run():
 var args:=OS.get_cmdline_user_args()
 if args.size()!=2 or args[0]!="--isolated-directional-dodge-selector":quit(2);return
 var f:=Fixture.new();root.add_child(f);f.world=Node3D.new();f.add_child(f.world)
 var a:=Avatar.new();f.world.add_child(a);a.set_process(false)
 ck(a.install(f,0,0,true),"actual original avatar")
 a.set_process(false);a.anim.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
 ck(not a.directional_ready,"optional Art library absent at actual production resource path")
 var lib:=load("res://qa_art_input/PAX-Directional-Locomotion-R1.tres") as AnimationLibrary
 ck(a.accept_directional_library(lib),"exact existing acceptance validator only, isolated")
 var dt:=1./60.
 for axis in 3:
  for n in 4:
   var sim:=Sim.new();ck(sim.add_player(1,"PAXDirQA",0,0),"isolated sim")
   sim.phase="wave";var p:Dictionary=sim.players[1];p.p=Vector3(0,0,8);p.yaw=n*PI*.5
   var at:Vector3=p.p+Vector3(0,0,-1.5)
   sim.foes={701:{"id":701,"profile":Sim.Combat.profile(2,0),"p":at,"home":at,"hp":5000.,"max_hp":5000.,"base_hp":5000.,"yaw":0.,"cast":{},"wind":0.,"cd":90.,"sequence":0,"alert":true,"site":0,"contributors":{}}}
   # Deliberately controlled selector-only movement basis. The receipt is
   # real, but the following low-speed displacement isn't a replay of sim
   # position; it isolates the active-action directional eligibility guard.
   a.position=Vector3.ZERO;a.prior=a.position;a.rotation.y=p.yaw
   a.speed=0.;a.gesture=0.;a.down=false;a.directional_index=-1
   a.pose.elapsed=0.;a.pose.duration=0.;a.pose.previous_action=-1
   var v:Vector2=Avatar.DIR_AXES[axis]
   var d:Vector3=a.body.global_basis*Vector3(v.x,0,v.y)*Avatar.DIR_SPEEDS[axis]*dt
   for i in 40:
    a.position+=d;a.move_pose(dt);a.anim.advance(dt)
   var clip:String=str(Avatar.DIR_LIB)+"/"+Avatar.DIR_CLIPS[axis]
   ck(a.directional_index==axis and a.anim.current_animation==clip,"matching actual direction selected outside action")
   var before_rate:=a.anim.speed_scale
   var direction:=Vector2(d.x,d.z).normalized()
   ck(sim.movement(1,1,-direction) and sim.action(1,1,InputCode.dodge_code(direction)),"actual authority request")
   sim.step();var receipt:=wire(sim)
   ck(receipt.action==4,"actual decoded dodge")
   a.on_action(Protocol.visual_action(receipt,true),receipt.action_id)
   var frames:=0
   while a.pose.elapsed<a.pose.duration-1e-7:
    a.position+=d;a.move_pose(dt);a.anim.advance(dt)
    if a.pose.elapsed<a.pose.duration:
     frames+=1
     ck(a.directional_index==-1 and not a.anim.current_animation.begins_with(str(Avatar.DIR_LIB)),"actual controller strips directional clip during active dodge")
   ck(a.directional_index==axis and a.anim.current_animation==clip,"exact existing directional clip restored on action end")
   records.append({"axis":Avatar.DIR_CLIPS[axis],"yaw_index":n,"before_rate":before_rate,"dodge_frames_excluded":frames,"duration":a.pose.duration,"after_rate":a.anim.speed_scale})
 var report={"status":"negative control only; optional exact original directional R1 accepted in native test fixture, isolated controlled low-speed displacement and actual committed dodge receipt; not full runtime or positive locomotion quality","checks":checks,"failures":failures,"cases":records}
 var out:=FileAccess.open(args[1],FileAccess.WRITE);out.store_string(JSON.stringify(report,"  ",true)+"\n");out.close()
 print("DIRECTIONAL SELECTOR NEGATIVE ",checks-failures.size(),"/",checks," cases ",records.size())
 f.free();quit(2 if not failures.is_empty() else 0)
