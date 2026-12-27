extends SceneTree
## Native Godot callback ordering and non-idempotence probe. Exact
## production SkeletonModifier3D, original rig; no gear mesh or game mount.
const Avatar=preload("res://realm_avatar.gd")
const Solver=preload("res://pax_causal_contact_r2.gd")
var s:Skeleton3D
var a:Node3D
var kit:Node3D
var solver=Solver.new()
var events:Array[String]=[]
var post:Array[Transform3D]=[]
var rendered:Array[Transform3D]=[]
var mod_count:=0
var updates:=0
var checks:=0
var failures:Array[String]=[]
func _initialize():run.call_deferred()
func ck(ok:bool,msg:String):
 checks+=1
 if not ok:failures.append(msg);printerr(msg)
func mod_signal():
 events.append("modifier_processed")
 post=solver.capture(s)
 mod_count+=1
func skeleton_signal():
 events.append("skeleton_updated")
 rendered=solver.capture(s)
 updates+=1
func max_angle(x:Array[Transform3D],y:Array[Transform3D])->float:
 var out:=0.
 if x.size()!=y.size():return INF
 for i in x.size():out=maxf(out,solver.rot(x[i]).angle_to(solver.rot(y[i])))
 return out
func max_pos(x:Array[Transform3D],y:Array[Transform3D])->float:
 var out:=0.
 if x.size()!=y.size():return INF
 for i in x.size():out=maxf(out,x[i].origin.distance_to(y[i].origin))
 return out
func run():
 var args=OS.get_cmdline_user_args()
 if args.size()!=2 or args[0]!="--isolated-modifier-order":quit(2);return
 a=Avatar.new();root.add_child(a);a.set_process(false);a.race=0
 a.body=(load("res://pax-rig-v1.glb") as PackedScene).instantiate()
 a.add_child(a.body);a.body.rotation.y=PI
 s=a.body.find_children("*","Skeleton3D",true,false)[0];a.bones=s
 a.anim=a.body.find_children("*","AnimationPlayer",true,false)[0]
 var original_anim_callback:int=a.anim.callback_mode_process
 var original_skeleton_callback:int=s.modifier_callback_mode_process
 a.anim.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
 ck(solver.setup(s),"real rig")
 kit=Avatar.Kit.new()
 var socket:Transform3D=kit.mount_transform(0,s)
 a.pose=Avatar.Pose.new()
 s.add_child(a.pose);a.pose.configure(s,0,socket)
 a.pose.active=false
 a.pose.armed=true
 var rows:Array=[]
 for name_ in ["Idle","Walk","Run"]:
  for mode in ["moving","sustain","dodge","idle"]:
   a.anim.stop(true);a.anim.play(name_);a.anim.advance(0.)
   a.anim.seek(.25,true);a.anim.advance(0.)
   a.pose.active=false;a.pose.duration=0.;a.pose.elapsed=0.;a.pose.previous_action=-1
   a.pose.moving=mode!="idle"
   a.pose.action_style=0
   if mode in ["sustain","dodge"]:
    a.on_action(3 if mode=="sustain" else 4,1)
    a.pose.advance(a.pose.duration*.5)
   # Wait out any prior scheduled skin update before golden sample.
   await process_frame;await process_frame
   var base:=solver.capture(s)
   a.pose.apply_pose(s);s.force_update_all_bone_transforms()
   var expected:=solver.capture(s)
   solver.apply_pose(s,base)
   await process_frame;await process_frame
   events.clear();post.clear();rendered.clear();mod_count=0;updates=0
   a.pose.modification_processed.connect(mod_signal)
   s.skeleton_updated.connect(skeleton_signal)
   a.pose.active=true
   # Force a real animation sample using the original AnimationPlayer.
   a.anim.seek(.25,true);a.anim.advance(0.)
   for i in 5:await process_frame
   a.pose.modification_processed.disconnect(mod_signal)
   s.skeleton_updated.disconnect(skeleton_signal)
   var after:=solver.capture(s)
   var post_angle:=max_angle(expected,post)
   var render_angle:=max_angle(post,rendered)
   var restored_angle:=max_angle(base,after)
   ck(mod_count>0 and updates>0,"native signals "+name_+" "+mode)
   ck(post_angle<.002 and max_pos(expected,post)<.00002,"exact once native modifier equals explicit production calculation")
   ck(render_angle<.002 and max_pos(post,rendered)<.00002,"skeleton_updated sees final postmodifier")
   ck(restored_angle<.002 and max_pos(base,after)<.00002,"outside callback pose restored, not accumulating")
   ck(events.find("modifier_processed")<events.find("skeleton_updated"),"modifier before finalized skin")
   rows.append({"clip":name_,"mode":mode,"modifier_calls":mod_count,"skeleton_updates":updates,"events":events.duplicate(),"expected_vs_post_rad":post_angle,"post_vs_skeleton_rad":render_angle,"outside_vs_base_rad":restored_angle,"outside_vs_base_m":max_pos(base,after),"single_curl_angle_rad":max_angle(base,expected)})
   a.pose.active=false
 var report={"status":"native callback order diagnostic; manually scheduled exact animation sample; no real client/gear mesh","original_animation_callback_mode":original_anim_callback,"original_skeleton_callback_mode":original_skeleton_callback,"checks":checks,"failures":failures,"cases":rows}
 var f=FileAccess.open(args[1],FileAccess.WRITE);f.store_string(JSON.stringify(report,"  ",true)+"\n");f.close()
 print("PAX MODIFIER CALLBACK ",checks-failures.size(),"/",checks," cases ",rows.size())
 a.free();kit.free();quit(2 if not failures.is_empty() else 0)
