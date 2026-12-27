extends SceneTree
## Isolated diagnosis only. No game code/authority, animation mount or live connection.
const RUN := "forward/RunForward_56_R2"
const DUR := 0.48
const HZ := 400
const PINS := {
 "pax-rig-v1.glb":"b77b548f50ba11fd5cca49d4a534eb73d07ec18b0fcf379ff74432272b9fd562",
 "PAX-Forward-Motion-R2.tres":"c77fe9cca9e40073297dcf9f2cc8149c7dce5453c7e991c7358d81cc208fac9f",
 "PAX-Phase-Stop-R2.tres":"97cadb54bc7f74ed24aea6c42528f5ca8da5146b55418ec20e932e66e7d21774",
 "PAX-Phase-Stop-R2-TracePlans.json":"4766b248b83e4f5288eebc29dbf00b4b309aec53297898c3c757a6185f8c1385",
 "PAX-Authority-Traces-R2.json":"b6aa2cfd3aed12b1d6b4aaac4c5d6a292e54905f3bccf116aae433ccf91399bf",
}
var checks:=0
var failures:Array[String]=[]
var s:Skeleton3D
var p:AnimationPlayer
var feet:Array[int]=[]
func ck(v:bool,m:String):
 checks+=1
 if not v:failures.append(m);printerr(m)
func v3(a:Array)->Vector3:return Vector3(a[0],a[1],a[2])
func pose(n:String,t:float)->Array[Transform3D]:
 if p.current_animation!=n:p.play(n);p.advance(0.)
 p.seek(t,true);p.advance(0.)
 s.force_update_all_bone_transforms()
 var out:Array[Transform3D]=[]
 for i in s.get_bone_count():out.append(s.get_bone_global_pose(i))
 return out
func seam(a:Array[Transform3D],b:Array[Transform3D])->Array:
 var d:=0.;var r:=0.
 for i in a.size():
  d=maxf(d,a[i].origin.distance_to(b[i].origin))
  r=maxf(r,a[i].basis.get_rotation_quaternion().angle_to(b[i].basis.get_rotation_quaternion()))
 return [d,r]
func phase_dist(a:float,b:float)->float:return absf(fposmod(a-b+.5,1.)-.5)
func choose(phase:float,examples:Dictionary)->String:
 var best:=""
 var d:=INF
 for n in examples:
  var e:=phase_dist(phase,float(examples[n].entry_phase))
  if e<d:d=e;best=n
 return best
func sample_root(rows:Array,t:float)->Array:
 var i:=0
 while i+1<rows.size()-1 and float(rows[i+1].t)<t:i+=1
 var a:Dictionary=rows[i];var b:Dictionary=rows[i+1]
 var u:=clampf((t-float(a.t))/(float(b.t)-float(a.t)),0.,1.)
 return [v3(a.p).lerp(v3(b.p),u),lerp_angle(float(a.yaw),float(b.yaw),u)]
func contact(ex:Dictionary,k:int,side:String)->bool:
 return bool(ex.rows[k].feet[side].plant)
func score(c:Dictionary,index:int,phase:float,n:String,ex:Dictionary)->Dictionary:
 var rows:Array=c.rows
 var start:Dictionary=rows[index]
 var origin:=v3(start.p);var yaw:=float(start.yaw)
 var entry:=seam(pose(RUN,phase*.6),pose("phase/"+n,0.))
 var exit:=seam(pose("Idle",1./30.),pose("phase/"+n,DUR))
 var peak:=0.;var drift:=0.;var max_root:=0.;var samples:=0
 var last:Array[Vector3]=[Vector3.ZERO,Vector3.ZERO]
 var anchor:Array[Vector3]=last.duplicate()
 var prev:Array[bool]=[false,false]
 for k in range(roundi(DUR*HZ)+1):
  var t:=float(k)/HZ
  var r:=sample_root(rows,float(start.t)+t)
  var root_pos:Vector3=Basis(Vector3.UP,-yaw)*(r[0]-origin)
  var rot:=Basis(Vector3.UP,float(r[1])-yaw)
  var q:=pose("phase/"+n,t)
  max_root=maxf(max_root,q[s.find_bone("Root")].origin.distance_to(s.get_bone_global_rest(s.find_bone("Root")).origin))
  for f in 2:
   var side:="L" if f==0 else "R"
   var point:Vector3=root_pos+rot*q[feet[f]].origin
   ck(point.is_finite(),"finite stop pose")
   var planted:=contact(ex,k,side)
   if planted:
    samples+=1
    if not prev[f]:anchor[f]=point
    else:
     peak=maxf(peak,point.distance_to(last[f])*HZ)
     drift=maxf(drift,point.distance_to(anchor[f]))
   prev[f]=planted
   last[f]=point
 var pass_gate:bool=entry[0]<.003 and entry[1]<.03 and exit[0]<.003 and exit[1]<.03 and drift<.002 and peak<.125 and max_root<.0001
 return {"clip":n,"entry_seam_m":entry[0],"entry_seam_rad":entry[1],"exit_seam_m":exit[0],"exit_seam_rad":exit[1],"peak_contact_m_s":peak,"drift_m":drift,"root_delta_m":max_root,"contact_samples":samples,"pass":pass_gate}
func _initialize():run.call_deferred()
func run():
 if not OS.get_cmdline_user_args().has("--isolated-local-qa"):quit(3);return
 for name in PINS:ck(FileAccess.get_sha256("res://"+name)==PINS[name],"exact "+name)
 var a:Node=(load("res://pax-rig-v1.glb") as PackedScene).instantiate()
 root.add_child(a)
 s=a.find_children("*","Skeleton3D",true,false)[0]
 p=a.find_children("*","AnimationPlayer",true,false)[0]
 feet=[s.find_bone("Foot.L"),s.find_bone("Foot.R")]
 ck(s.get_bone_count()==56 and feet[0]>=0 and feet[1]>=0,"rig")
 ck(p.add_animation_library("forward",load("res://PAX-Forward-Motion-R2.tres"))==OK,"forward library")
 ck(p.add_animation_library("phase",load("res://PAX-Phase-Stop-R2.tres"))==OK,"stop library")
 var plans:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://PAX-Phase-Stop-R2-TracePlans.json"))
 var traces:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://PAX-Authority-Traces-R2.json"))
 var results:Array=[]
 var exact_pass:=0
 var prior_pass:=0
 var causal_pass:=0
 var oracle_pass:=0
 var rejected_turns:=0
 for c in traces.cases:
  # Straight-only diagnostic; direction changes are deliberately unsupported.
  if c.mode!="straight_stop":rejected_turns+=1;continue
  var rows:Array=c.rows
  var idx:=-1
  var dist:=0.
  var prev_dist:=0.
  for i in range(1,rows.size()):
   prev_dist=dist
   dist+=v3(rows[i].p).distance_to(v3(rows[i-1].p))
   if rows[i].dir==[0.,0.] and rows[i].snapshot>=c.release:idx=i;break
  ck(idx>1,"first observed zero input")
  if idx<2:continue
  # Prior frame is an optimistic retrospective reference, not a deployable trigger.
  var prior_phase:=fposmod(prev_dist/(5.6*.6)+1./6.,1.)
  var observed_phase:=fposmod(dist/(5.6*.6)+1./6.,1.)
  var prior_name:=choose(prior_phase,plans.examples)
  var causal_name:=choose(observed_phase,plans.examples)
  var prior_all:Array=[]
  var oracle:=false
  for n in plans.examples:
   var sc:=score(c,idx-1,prior_phase,n,plans.examples[n]);prior_all.append(sc)
   if sc.pass:oracle=true
   var ex:Dictionary=plans.examples[n]
   if c.release==int(ex.release_tick) and c.fps==int(ex.fps) and c.drop==ex.drop:
    ck(absf(phase_dist(prior_phase,ex.entry_phase))<.00001,"authored phase match")
    ck(sc.pass,"exact authored exemplar passes")
    if sc.pass:exact_pass+=1
  var prior:Dictionary=prior_all.filter(func(x):return x.clip==prior_name)[0]
  var causal:=score(c,idx,observed_phase,causal_name,plans.examples[causal_name])
  if prior.pass:prior_pass+=1
  if causal.pass:causal_pass+=1
  if oracle:oracle_pass+=1
  results.append({"release":c.release,"fps":c.fps,"drop":c.drop,"prior_entry_t":rows[idx-1].t,"first_observed_stop_t":rows[idx].t,"prior_phase":prior_phase,"observed_phase":observed_phase,"prior_nearest":prior,"causal_nearest":causal,"prior_all":prior_all,"oracle_pass":oracle})
 ck(results.size()==24 and rejected_turns==6,"24 straight and six turn traces")
 ck(exact_pass==4,"four authored cases")
 var report:={"status":"diagnostic only; no generic stop promotion","checks":checks,"failures":failures,"exact_authored_pass":exact_pass,"retrospective_nearest_pass":prior_pass,"causal_nearest_pass":causal_pass,"retrospective_oracle_pass":oracle_pass,"straight_cases":results.size(),"turn_cases_excluded":rejected_turns,"results":results}
 var f:=FileAccess.open(OS.get_cmdline_user_args()[-1],FileAccess.WRITE)
 f.store_string(JSON.stringify(report,"  "));f.close()
 print("checks ",checks," errors ",failures.size()," exact ",exact_pass," prior ",prior_pass," causal ",causal_pass," oracle ",oracle_pass)
 quit(0 if failures.is_empty() else 1)
