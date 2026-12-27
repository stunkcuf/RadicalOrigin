extends SceneTree
## INTERNAL diagnostic exact sampled animation library, not runtime selector.
## Original source skeleton is unchanged. Native resource avoids glTF importer key reduction.
func _initialize():run.call_deferred()
func v(x:Array)->Vector3:return Vector3(x[0],x[1],x[2])
func q(x:Array)->Quaternion:return Quaternion(x[0],x[1],x[2],x[3]).normalized()
func run():
 var args=OS.get_cmdline_user_args()
 if args.size()!=3:quit(2);return
 var raw:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(args[0]))
 var rig=load("res://pax-rig-v1.glb").instantiate()
 root.add_child(rig)
 var s:Skeleton3D=rig.find_children("*","Skeleton3D",true,false)[0]
 var ap:AnimationPlayer=rig.find_children("*","AnimationPlayer",true,false)[0]
 ap.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
 var rt=ap.get_node(ap.root_node)
 var relative=String(rt.get_path_to(s))
 var clips:=0
 var keyed:=0
 var read=ResourceLoader.load(args[1],"AnimationLibrary",ResourceLoader.CACHE_MODE_IGNORE)
 if read==null:printerr("resource reopen error");quit(2);return
 clips=read.get_animation_list().size()
 for name_ in read.get_animation_list():
  var aa:Animation=read.get_animation(name_)
  for ti in aa.get_track_count():keyed+=aa.track_get_key_count(ti)
 ap.add_animation_library("r3diag",read)
 var checks:=0;var failed:=0;var peak_p:=0.;var peak_q:=0.;var peak_s:=0.;var results:Array=[]
 for key in raw.traces.keys():
  var seq:Array=raw.traces[key]
  for mode in ["candidate","directional"]:
   var name="r3diag/PAX_Receipt_R3_"+key+"_"+mode
   s.reset_bone_poses();ap.play(name)
   var mp:=0.;var mq:=0.;var ms:=0.
   for j in range(seq.size()-1):
    for off in [0.,.25,.5,.75]:
     ap.seek((j+off)/60.,true,true);s.force_update_all_bone_transforms()
     for i in s.get_bone_count():
      var a=seq[j][mode][i];var b=seq[j+1][mode][i]
      var dp=s.get_bone_pose_position(i).distance_to(v(a[0]).lerp(v(b[0]),off))
      var actual=s.get_bone_pose_rotation(i).normalized()
      var expect=q(a[1]).slerp(q(b[1]),off).normalized()
      var delta=(actual.inverse()*expect).normalized()
      var dq=2.*atan2(Vector3(delta.x,delta.y,delta.z).length(),absf(delta.w))
      var ds=s.get_bone_pose_scale(i).distance_to(v(a[2]).lerp(v(b[2]),off))
      mp=maxf(mp,dp);mq=maxf(mq,dq);ms=maxf(ms,ds);checks+=1
      if dp>.002 or dq>.004 or ds>.002:failed+=1
   ap.stop()
   peak_p=maxf(peak_p,mp);peak_q=maxf(peak_q,mq);peak_s=maxf(peak_s,ms)
   results.append({"clip":name,"max_position_m":mp,"max_rotation_rad":mq,"max_scale":ms})
 var report={"status":"INTERNAL standalone AnimationLibrary save/reopen on exact original Skeleton3D, not runtime selector/gameplay. Exact 60Hz source keys with native 240Hz interpolation sampling.","clips":clips,"source_key_channels":keyed,"bone_pose_comparisons":checks,"outside_tolerance":failed,"max_position_m":peak_p,"max_rotation_rad":peak_q,"max_scale":peak_s,"track_path":relative,"results":results}
 var f=FileAccess.open(args[2],FileAccess.WRITE);f.store_string(JSON.stringify(report,"  "));f.close()
 print("Exact resource ",clips," clips ",checks," comparisons ",failed," failed, ",peak_p," m / ",peak_q," rad.")
 rig.free();quit(2 if failed else 0)
