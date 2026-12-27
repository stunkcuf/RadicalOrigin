extends SceneTree
## Test only: actual TrialSim -> actual compact encode -> decode -> frame
## receipt and current root interpolation -> conservative native pose experiment.
const Sim=preload("res://trial_sim.gd")
const Protocol=preload("res://trial_protocol.gd")
const Pages=preload("res://realm_hub_pages.gd")
const Reach=preload("res://reach_art.gd")
const Gate=preload("res://pax_observed_stop_gate.gd")
const Solver=preload("res://pax_causal_contact_r1.gd")
const RUN="forward/RunForward_56_R2"
var checks:=0
var failures:Array[String]=[]
var cases:Array=[]
var guards:Array=[]
var limitations:Array=[]
var recovery_diagnostics:Array=[]
var s:Skeleton3D
var anim:AnimationPlayer
var solver=Solver.new()
var idle:Array[Transform3D]
var fi:Array[int]
func ck(ok:bool,msg:String):
 checks+=1
 if not ok:failures.append(msg);printerr(msg)
func pose(name:String,t:float)->Array[Transform3D]:
 if anim.current_animation!=name:anim.play(name);anim.advance(0.)
 anim.seek(t,true);anim.advance(0.);s.force_update_all_bone_transforms()
 return solver.capture(s)
func diff(a:Array[Transform3D],b:Array[Transform3D])->Vector2:
 var dist:=0.;var angle:=0.
 for i in a.size():
  dist=maxf(dist,a[i].origin.distance_to(b[i].origin))
  angle=maxf(angle,absf(solver.rot(a[i]).angle_to(solver.rot(b[i]))))
 return Vector2(dist,angle)
# Deliberately generic blend diagnostic, not a proposed shipped recovery:
# exact last visible local pose, current measured reference on each step.
func generic_blend(a:Array[Transform3D],b:Array[Transform3D],u:float)->Array[Transform3D]:
 var out:Array[Transform3D]=[]
 var w:=solver.smooth(u)
 for i in a.size():
  var first:=a[i];var next:=b[i]
  out.append(Transform3D(Basis(solver.rot(first).slerp(solver.rot(next),w)).scaled(first.basis.get_scale().lerp(next.basis.get_scale(),w)),first.origin.lerp(next.origin,w)))
 return out
func phase_at(d:float)->float:
 return fposmod(.5+(d/5.6-.2)/.6,1.)
func make_wire(release:int,mode:String)->Array:
 var sim:=Sim.new()
 ck(sim.add_player(1,"WirePax",0,0),"isolated player")
 sim.phase="wave"
 var p:Dictionary=sim.players[1]
 if mode in ["outpost","outpost_slope"]:
  sim.phase="outpost";sim.realm=true;sim.capacity=8
  for id in [2,3]:ck(sim.add_player(id,"WirePeer"+str(id),0,0),"second/third peer for two expanded pages")
  p.p=Vector3(185.83545,0,60.62128) if mode=="outpost" else Sim.Land.START+Vector3(0,0,-15)
 elif mode=="blocked":p.p=Vector3(0,0,-13)
 else:p.p=Vector3(0,0,8)
 var pages=Pages.new()
 var latest:=-1
 var rows:Array=[]
 for k in range(0,74):
  if k>0:
   var dir:=Vector2.UP if k>=8 and k<release else Vector2.ZERO
   if mode=="turn":
    if k>=release-21 and k<release-10:dir=Vector2.RIGHT
    elif k>=release-10 and k<release:dir=Vector2.LEFT
   if mode=="blocked" and k>=8:dir=Vector2.UP
   if mode=="resume" and k>=release+5 and k<release+16:dir=Vector2.UP
   if mode=="dodge" and k==release+5:ck(sim.action(1,1,4),"actual authority dodge queued")
   ck(sim.movement(1,k,dir),"authority input accepted "+str(k))
   sim.step()
  var packet:=Protocol.encode(sim.snapshot(),true)
  # Real payload survives variant serialization; no added dir or velocity.
  var data:Dictionary={}
  if mode in ["outpost","outpost_slope"]:
   var chunks:=Protocol.hub_pages(packet,true)
   ck(chunks.size()==2,"actual two-page expanded roster")
   # Tail page arrives first, must never expose partial data or duplicate.
   ck(pages.push(bytes_to_var(var_to_bytes(chunks[1])),latest,true).is_empty(),"partial page is not snapshot")
   data=pages.push(bytes_to_var(var_to_bytes(chunks[0])),latest,true)
   ck(pages.push(chunks[1],int(data.get("tick",-1)),true).is_empty(),"completed tick not replayed")
   latest=int(data.get("tick",-1))
  else:data=Protocol.decode(bytes_to_var(var_to_bytes(packet)),false,true)
  ck(not data.is_empty(),"wire decode "+str(k))
  if data.is_empty():return []
  var row:Dictionary=data.players[1]
  ck(not row.has("dir") and not row.has("move") and not row.has("velocity"),"wire omits intent/velocity")
  ck(row.p.distance_to(p.p)<.00001 and int(row.action_id)==int(p.action_id),"decoded authority parity")
  rows.append(data)
 return rows
func grounded(data:Dictionary)->Vector3:
 var target:Vector3=data.players[1].p
 if data.phase=="outpost":target.y=Reach.height_at(target,true)
 return target
func clearance(p:Dictionary,phase:String)->bool:
 var delta:=Basis(Vector3.UP,float(p.yaw)+PI)*Vector3(0,0,.14)
 var ahead:=Sim.static_walk(p.p,delta,phase)
 return ahead.distance_to(p.p+delta)<.002
func root_step(old:Vector3,target:Vector3,dt:float)->Vector3:
 return target if old.distance_to(target)>4.0 else old.lerp(target,minf(1.,dt*14.))
func render_case(wire:Array,release:int,fps:int,drop:bool,mode:String,local:bool,jitter:bool=false):
 if wire.is_empty():return
 var gate=Gate.new()
 var root_:Vector3=grounded(wire[0])
 var yaw:float=wire[0].players[1].yaw
 var snapshot:=0;var seen:=0;var tm:=0.;var frame_index:=0;var receipt_time:=0.
 var travelled:=0.;var prior_dist:=0.
 var pl:Dictionary={};var held:Array[Transform3D]=[]
 var offered:=0;var cancelled:=0;var finished:=0;var onset:=-1.;var tail:=0.
 var maxdrift:=0.;var maxspeed:=0.;var maxentry:=Vector2.ZERO;var maxexit:=Vector2.ZERO;var maxroot:=0.;var maxik:=0.
 var last_feet:Array=[Vector3.ZERO,Vector3.ZERO];var anchors:Array=[Vector3.ZERO,Vector3.ZERO];var last_plant:Array=[false,false]
 var action_cancel:="";var rejected:=0;var after_known:=false
 var recovery:Dictionary={};var last_time:=0.;var recovery_needed:=false;var clear_rejects:=0;var height_min:=root_.y;var height_max:=root_.y
 var timings:=[.007,.021,.010,.035,.012,.016,.008,.025]
 while tm<minf(3.55,float(release)*Sim.TICK+.9):
  var dt:float=timings[frame_index%timings.size()] if jitter else 1./float(fps)
  frame_index+=1;tm+=dt
  var desired:=mini(wire.size()-1,floori((tm+1e-7)/Sim.TICK))
  while seen<desired:
   seen+=1
   if not drop or seen%7!=0:snapshot=seen;receipt_time=tm
  var data:Dictionary=wire[snapshot]
  var p:Dictionary=data.players[1]
  var prior_root:=root_
  var actual_target:=grounded(data)
  root_=root_step(root_,actual_target,dt)
  height_min=minf(height_min,root_.y);height_max=maxf(height_max,root_.y)
  yaw=lerp_angle(yaw,float(p.yaw),minf(1.,dt*14.))
  prior_dist=travelled;travelled+=root_.distance_to(prior_root)
  # Local input known only in local fixture, never used for remote target.
  var local_requested:=local and (desired>=8 and (desired<release or mode=="blocked") or mode=="resume" and desired>=release+5 and desired<release+16)
  var busy:=mode=="dodge" and int(p.action_id)>0
  var prior_gate_tick:int=gate.tick
  var clear_path:=clearance(p,data.phase)
  if not clear_path:clear_rejects+=1
  var out:Dictionary=gate.observe(p,snapshot,"fixture:"+str(Sim.zone_for_phase(data.phase)),actual_target,root_,yaw+PI,dt,tm-receipt_time,clear_path and not recovery_needed,busy,local_requested)
  if out.status=="reject":rejected+=1
  if out.status=="offer":
   offered+=1
   if offered==1:onset=tm;tail=root_.distance_to(actual_target)
   ck(snapshot>=release and prior_gate_tick>=0 and prior_gate_tick<snapshot and wire[prior_gate_tick].players[1].p==p.p,"offer after two distinct accepted stationary targets")
   var ph:=phase_at(travelled)
   var prev_pose:=pose(RUN,phase_at(prior_dist)*.6)
   var entry:=pose(RUN,ph*.6)
   pl=solver.plan(entry,prev_pose,idle,ph,root_,prior_root,actual_target,yaw+PI,dt)
   ck(not pl.is_empty(),"plan from actual decoded target")
   if pl.is_empty():gate.finish();continue
   var start:=solver.step(pl,0.,root_,actual_target,yaw+PI,dt)
   ck(start.ok,"entry step")
   if not start.ok:gate.finish();pl={};continue
   solver.apply_pose(s,start.pose);held=solver.capture(s)
   maxentry=diff(held,entry)
   ck(maxentry.x<.0001 and maxentry.y<.002,"entry current exact run pose")
   last_plant=[false,false]
   for i in 2:
    var foot:=root_+Basis(Vector3.UP,yaw+PI)*s.get_bone_global_pose(fi[i]).origin
    anchors[i]=foot;last_feet[i]=foot;last_plant[i]=start.plant["L" if i==0 else "R"]
   last_time=0.
   # Unchanged raw solver guard flaws; do not consume an invalid pose.
   if limitations.is_empty():
    var nan_target:Vector3=Vector3(NAN,0.,0.)
    limitations.append({"nonfinite_target_eligibility":solver.eligibility(pl,root_,nan_target,yaw+PI,dt),"nonfinite_yaw_eligibility":solver.eligibility(pl,root_,p.p,NAN,dt),"nonfinite_dt_eligibility":solver.eligibility(pl,root_,p.p,yaw+PI,NAN)})
  elif out.status=="active" and not pl.is_empty():
   ck(out.elapsed>last_time,"monotonic elapsed")
   var sample:=solver.step(pl,out.elapsed,root_,actual_target,yaw+PI,dt)
   ck(sample.ok,"actual root native step")
   if not sample.ok:gate.finish();pl={};continue
   solver.apply_pose(s,sample.pose);held=solver.capture(s)
   maxroot=maxf(maxroot,held[solver.root_index].origin.distance_to(pl.entry[solver.root_index].origin))
   for i in 2:
    var bone:=s.get_bone_global_pose(fi[i]).origin
    var foot:=root_+Basis(Vector3.UP,yaw+PI)*bone
    var side:="L" if i==0 else "R"
    var plant:bool=sample.plant[side]
    if sample.has("targets"):maxik=maxf(maxik,bone.distance_to(sample.targets[side]))
    if plant and last_plant[i]:
     maxdrift=maxf(maxdrift,foot.distance_to(anchors[i]))
     maxspeed=maxf(maxspeed,foot.distance_to(last_feet[i])/dt)
    elif plant:anchors[i]=foot
    last_feet[i]=foot;last_plant[i]=plant
   last_time=out.elapsed
   if out.elapsed>=Solver.DURATION and root_.distance_to(actual_target)<=Solver.POS_EPS:
    maxexit=diff(held,idle)
    ck(maxexit.x<.0001 and maxexit.y<.002,"exact idle endpoint")
    finished+=1;gate.finish();pl={}
  elif out.status=="cancel" and not pl.is_empty():
   cancelled+=1;action_cancel=out.reason
   ck(diff(solver.capture(s),held).x<.000001,"rejection preserves last native pose")
   # Do not claim actual transition: retained pose vs unblended run
   # endpoint documents the remaining recovery problem.
   var next_pose:=pose(RUN,phase_at(travelled)*.6)
   var seam:=diff(held,next_pose)
   if mode=="resume":
    solver.apply_pose(s,held)
    var feet:Array=[]
    for i in 2:feet.append(root_+Basis(Vector3.UP,yaw+PI)*s.get_bone_global_pose(fi[i]).origin)
    recovery={"started":tm,"source":held.duplicate(),"previous":held.duplicate(),"previous_feet":feet,"plant":[false,false],"anchors":feet.duplicate(),"max_step_rad":0.,"max_joint_rad_s":0.,"max_foot_drift_m":0.,"max_plant_speed_m_s":0.,"plant_samples":0,"direct_jump_rad":seam.y,"direct_jump_m":seam.x}
   guards.append({"type":mode,"fps":fps,"local":local,"drop":drop,"reason":out.reason,"hard_switch_m":seam.x,"hard_switch_rad":seam.y,"time":tm})
   pl={}
   after_known=true;recovery_needed=true
  if not recovery.is_empty() and tm>float(recovery.started):
   var phase:=phase_at(travelled)
   var ref:=pose(RUN,phase*.6)
   var blend:=generic_blend(recovery.source,ref,(tm-float(recovery.started))/.14)
   solver.apply_pose(s,blend)
   var step_diff:=diff(recovery.previous,blend)
   recovery.max_step_rad=maxf(recovery.max_step_rad,step_diff.y)
   recovery.max_joint_rad_s=maxf(recovery.max_joint_rad_s,step_diff.y/dt)
   recovery.previous=blend
   for i in 2:
    var foot:=root_+Basis(Vector3.UP,yaw+PI)*s.get_bone_global_pose(fi[i]).origin
    var planted:=fposmod(phase+(.5 if i==1 else 0.),1.)<Solver.STANCE
    if planted:
     recovery.plant_samples+=1
     if recovery.plant[i]:
      recovery.max_foot_drift_m=maxf(recovery.max_foot_drift_m,foot.distance_to(recovery.anchors[i]))
      recovery.max_plant_speed_m_s=maxf(recovery.max_plant_speed_m_s,foot.distance_to(recovery.previous_feet[i])/dt)
     else:recovery.anchors[i]=foot
    recovery.plant[i]=planted;recovery.previous_feet[i]=foot
   if tm-float(recovery.started)>=.14:
    var end:=diff(blend,ref)
    ck(end.x<.00001 and end.y<.002,"generic recovery native endpoint")
    recovery_diagnostics.append({"fps":fps,"drop":drop,"local":local,"direct_jump_rad":recovery.direct_jump_rad,"direct_jump_m":recovery.direct_jump_m,"blend_max_step_rad":recovery.max_step_rad,"blend_max_joint_rad_s":recovery.max_joint_rad_s,"nominal_run_plant_drift_m":recovery.max_foot_drift_m,"nominal_run_plant_peak_m_s":recovery.max_plant_speed_m_s,"plant_samples":recovery.plant_samples,"end_m":end.x,"end_rad":end.y})
    recovery={}
 if mode=="straight":
  ck(offered==1 and finished==1 and cancelled==0,"straight single completed offer "+str([release,fps,drop,local,jitter,offered,finished,cancelled]))
  ck(maxdrift<.002 and maxspeed<.125 and maxroot<.0001 and maxik<.0002,"actual wire contact and root limits "+str([maxdrift,maxspeed,maxroot,maxik]))
 elif mode in ["turn","blocked"]:
  ck(offered==0,"no turn/reverse/blocked stop")
  if mode=="blocked":ck(clear_rejects>0,"actual static boundary lock detected")
 elif mode in ["outpost","outpost_slope"]:
  # Real terrain and wire eligibility remain separately visible; no claim
  # of an entire region pass from this one path.
  ck(offered==(1 if mode=="outpost" else 0) and cancelled==0,"flat guide vs slope outpost eligibility")
  if offered>0:ck(finished==1 and maxdrift<.002 and maxspeed<.125,"outpost supported native contact")
  else:ck(rejected>0,"record incompatible terrain rejection")
 else:
  ck(offered==1 and cancelled==1 and after_known,"actual cancel path "+mode+str([offered,cancelled]))
 cases.append({"mode":mode,"release":release,"fps":fps,"drop":drop,"local":local,"jitter":jitter,"offers":offered,"finished":finished,"cancelled":cancelled,"first_offer_s":onset,"confirmation_after_input_ms":(onset-release*Sim.TICK)*1000. if onset>=0. else -1.,"tail_m":tail,"contact_drift_m":maxdrift,"contact_speed_m_s":maxspeed,"root_local_delta_m":maxroot,"ik_error_m":maxik,"entry_m":maxentry.x,"entry_rad":maxentry.y,"exit_m":maxexit.x,"exit_rad":maxexit.y,"reject_events":rejected,"clearance_reject_frames":clear_rejects,"terrain_height_range_m":height_max-height_min,"cancel_reason":action_cancel})
func duplicate_while_moving():
 var wire:=make_wire(35,"straight")
 var g=Gate.new()
 var r:Vector3=wire[0].players[1].p
 var y:float=wire[0].players[1].yaw+PI
 for tick_ in range(0,25):
  var p:Dictionary=wire[tick_].players[1]
  r=root_step(r,p.p,.05)
  var state:=g.observe(p,tick_,"duplicate_fixture",p.p,r,y,.05,0.,true,false,false)
  ck(state.status!="offer","moving receipt never offers")
 ck(g.distance>=Gate.MIN_FORWARD_DISTANCE,"duplicate fixture established motion")
 var p:Dictionary=wire[24].players[1]
 for frame in range(1,25):
  r=root_step(r,p.p,.016)
  var state:=g.observe(p,24,"duplicate_fixture",p.p,r,y,.016,frame*.016,true,false,false)
  ck(state.status!="offer" and state.status!="active","same stale moving snapshot cannot confirm stop")
 ck(g.tick==-1,"stale receipt resets")
 guards.append({"type":"frozen_moving_receipt","result":"24 repeated frames, neither offer nor active; stale reset"})
func context_guards():
 # Deterministic independent context rejection using genuine decoded rows.
 var wire:=make_wire(35,"straight")
 for x in ["duplicate","rewind","gap","stale","epoch","nan_target","nan_yaw","nan_dt","nan_hp","nan_root","down","travel","busy","unsupported","snap","local_request","changed_duplicate","identity","style"]:
  var g=Gate.new();var r:Vector3=wire[0].players[1].p
  var y:float=wire[0].players[1].yaw+PI
  var reached:=false
  for k in range(0,37):
   var p:Dictionary=wire[k].players[1]
   r=root_step(r,p.p,.05)
   var o:=g.observe(p,k,"session:1",p.p,r,y,.05,0.,true,false,false)
   if o.status=="offer":reached=true;break
  ck(reached,"guard initial offer "+x)
  if not reached:continue
  var tick_:int=g.tick
  var row:Dictionary=wire[tick_].players[1].duplicate(true)
  var target:Vector3=row.p;var now:=root_step(r,target,.016);var dt:=.016;var age:=.016
  var epoch:="session:1";var compatible:=true;var busy:=false;var local:=false
  match x:
   "rewind":tick_-=1
   "gap":tick_+=3
   "stale":age=.5
   "epoch":epoch="session:2"
   "nan_target":target.x=NAN
   "nan_yaw":y=NAN
   "nan_dt":dt=NAN
   "nan_hp":row.hp=NAN
   "nan_root":now.x=NAN
   "down":row.hp=0.
   "travel":row.travel_lock=1.
   "busy":busy=true
   "unsupported":compatible=false
   "snap":now+=Vector3(3,0,0)
   "local_request":local=true
   "identity":row.id=2
   "style":row.style=1
   "changed_duplicate":target+=Vector3(.01,0,0);row.p=target;now=root_step(r,target,.016)
  var o:=g.observe(row,tick_,epoch,target,now,y,dt,age,compatible,busy,local)
  ck(o.status==("active" if x=="duplicate" else "cancel"),"guard "+x+str(o))
  guards.append({"type":x,"result":o.status,"reason":o.reason})
func _initialize():go.call_deferred()
func go():
 if not OS.get_cmdline_user_args().has("--isolated-local-qa"):quit(3);return
 for pin in [["trial_sim.gd","57eca91d496e5d6ce5e290e902eb8840c4c9c084cb2c9f3b3d14c486e3309009"],["trial_protocol.gd","653ac5f0cd7435fcf2a029d87674c90be594ffa821b8c150f2e2430ee283bb57"],["runtime-source.txt","bdd224922bd686357d2a6071821c0283d73b088211527192dceb73a61d3c6679"],["reach_art.gd","d8ef6c309c0c8d574878b8e2b2a5beb3bdb89e56973fb8a642774d1ae73bf428"],["realm_hub_pages.gd","12e6ed827e93df29c14d12270a6e355c90cdc76ca372a74c3605e5c65739ee4d"],["pax-rig-v1.glb","b77b548f50ba11fd5cca49d4a534eb73d07ec18b0fcf379ff74432272b9fd562"],["PAX-Forward-Motion-R2.tres","c77fe9cca9e40073297dcf9f2cc8149c7dce5453c7e991c7358d81cc208fac9f"],["pax_causal_contact_r1.gd","7e3d9b0d7c09c217547b9e21009ea135c467cea51444ca4d1853c9af8fb99281"]]:
  ck(FileAccess.get_sha256("res://"+pin[0])==pin[1],"source pin "+pin[0])
 var source:=FileAccess.get_file_as_string("res://runtime-source.txt")
 ck(source.contains("n.position=target if n.position.distance_to(target)>4.0 else n.position.lerp(target,minf(1,dt*14))"),"exact interpolation")
 ck(source.contains("if int(data.get(\"tick\",-1))<=int(frame.get(\"tick\",-1)): return"),"current receive order")
 var inst:Node=(load("res://pax-rig-v1.glb") as PackedScene).instantiate()
 root.add_child(inst);s=inst.find_children("*","Skeleton3D",true,false)[0];anim=inst.find_children("*","AnimationPlayer",true,false)[0]
 ck(solver.setup(s),"source setup");fi=[s.find_bone("Foot.L"),s.find_bone("Foot.R")]
 ck(anim.add_animation_library("forward",load("res://PAX-Forward-Motion-R2.tres"))==OK,"exact Run library")
 idle=pose("Idle",1./30.)
 for release in [35,37,39,41]:
  var wire:=make_wire(release,"straight")
  for fps in [30,60,120]:
   for drop in [false,true]:
    for local in [false,true]:render_case(wire,release,fps,drop,"straight",local)
  for drop in [false,true]:render_case(wire,release,60,drop,"straight",false,true)
 var turns:=make_wire(59,"turn")
 for fps in [30,60,120]:
  for drop in [false,true]:render_case(turns,59,fps,drop,"turn",false)
 var blocked:=make_wire(35,"blocked")
 for fps in [30,60,120]:
  for local in [false,true]:render_case(blocked,35,fps,false,"blocked",local)
 for mode in ["outpost","outpost_slope"]:
  var wire:=make_wire(35,mode)
  for fps in [30,60,120]:
   for drop in [false,true]:render_case(wire,35,fps,drop,mode,false)
 for mode in ["resume","dodge"]:
  var wire:=make_wire(35,mode)
  for fps in [30,60,120]:
   for drop in [false,true]:
    for local in [false,true]:render_case(wire,35,fps,drop,mode,local)
 duplicate_while_moving()
 context_guards()
 ck(recovery_diagnostics.size()==12,"all actual resume recovery diagnostics")
 var f:=FileAccess.open(OS.get_cmdline_user_args()[-1],FileAccess.WRITE)
 f.store_string(JSON.stringify({"status":"isolated exact wire+conditional native R2 gate, no live mount", "checks":checks,"failures":failures,"cases":cases,"guards":guards,"raw_solver_limitations":limitations,"generic_resume_blend_diagnostics":recovery_diagnostics}));f.close()
 print("WIRE CHECKS ",checks," FAILURES ",failures.size()," CASES ",cases.size()," GUARDS ",guards.size())
 quit(0 if failures.is_empty() else 1)
