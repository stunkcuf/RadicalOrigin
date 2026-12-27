extends SceneTree
const Guard=preload("res://pax_body_lag_guard_trial.gd")
const Trial=preload("res://pax_body_lag_trial.gd")
const Motion=preload("res://pax_receipt_locomotion_trial.gd")
const Tide=preload("res://tidewatch_sites.gd")
const Sim=preload("res://trial_sim.gd")
const Protocol=preload("res://trial_protocol.gd")
const InputCode=preload("res://combat_input.gd")
const Caps:=[.35,.60,.85]
var checks:=0
var failures:Array[String]=[]
func ck(test:bool,why:String):
 checks+=1
 if not test and failures.size()<40:failures.append(why);printerr(why)
func v3(p:Vector2)->Vector3:return Tide.SITE+Vector3(p.x,0,p.y)
func local(p:Vector3)->Vector2:return Vector2(p.x-Tide.SITE.x,p.z-Tide.SITE.z)
func decode(sim)->Dictionary:
 var frame:Dictionary=sim.snapshot()
 frame.foes=sim.encounter_views.get(1,{})
 var s:=Protocol.decode(bytes_to_var(var_to_bytes(Protocol.encode(frame,true))),false,true)
 if s.is_empty():
  printerr("invalid fixture packet ",frame.phase," ",frame.realm," ",frame.world_counts," foes ",frame.foes.size());quit(2);return {}
 var r:Dictionary=s.players[1]
 r["test_tick"]=s.tick
 return r
func inc(counts:Dictionary,k:String):
 counts[k]=int(counts.get(k,0))+1
func _initialize():
 var mode:String=OS.get_cmdline_user_args()[2] if OS.get_cmdline_user_args().size()>2 else "opposite"
 var g=Guard.new()
 var static_counts:Array=[]
 var starts:Array[Vector3]=[]
 var circles=g.circles
 for rect:Rect2 in Tide.BOXES:
  var anchors:=[Vector2(rect.position.x,rect.get_center().y),Vector2(rect.end.x,rect.get_center().y),Vector2(rect.get_center().x,rect.position.y),Vector2(rect.get_center().x,rect.end.y),rect.position,rect.end,Vector2(rect.position.x,rect.end.y),Vector2(rect.end.x,rect.position.y)]
  for a:Vector2 in anchors:
   var side:=(a-rect.get_center()).normalized()
   for extra in [.02,.15,.50]:
    var p:Vector3=v3(a+side*(Guard.RADIUS+extra))
    if g.segment(p,p):starts.append(p)
 for cap in ([] if mode=="lateral" else Caps):
  var sg=Guard.new(cap)
  var n:=0;var unsafe:=0;var admitted:=0;var rejected:=0;var hold:=0;var causes:={}
  for root in starts:
   for i in 8:
    var h:=Vector2.from_angle(i*TAU/8.)
    var l:=Vector2(-h.y,h.x)
    for along in [.05,.10,.20]:
     for drift in [-.11,.0,.11]:
      var old:=root-Vector3(h.x*along+l.x*drift,0,h.y*along+l.y*drift)
      if not sg.segment(old,root):continue
      n+=1
      var offset:=Vector3(-h.x*cap,0,-h.y*cap)
      var safe:bool=Tide.local_segment(local(root),local(root+offset),Guard.RADIUS,circles,false)
      if not safe:unsafe+=1
      var r:Dictionary=sg.check_candidate(old,old,root,root,offset)
      if r.admitted:
       admitted+=1
       ck(safe and sg.segment(old,root+offset) and sg.segment(root+offset,root),"admitted static unsafe")
      else:
       rejected+=1;inc(causes,r.reason)
       ck(r.offset==Vector3.ZERO,"rejected static debt")
       if r.hold_required:hold+=1
      ck(safe or not r.admitted,"static crossing admitted")
  static_counts.append({"cap":cap,"cases":n,"unguarded_root_to_body_crossings":unsafe,"admitted":admitted,"rejected":rejected,"hold_required":hold,"reasons":causes})
  ck(n>0 and unsafe>0 and admitted>0,"static coverage")
 # Real simulated authority trajectories, not model collision or full player-camera.
 # Use 1/4 of the checked edge starts plus clear central and circle-adjacent starts.
 var fixtures:Array[Vector3]=[]
 for i in range(0,starts.size(),4):fixtures.append(starts[i])
 for circle:Vector3 in circles:
  for heading in [Vector2.RIGHT,Vector2.DOWN]:
   var p:=v3(Vector2(circle.x,circle.z)+heading*(circle.y+Guard.RADIUS+.06))
   if g.segment(p,p):fixtures.append(p)
 for x in [-8.,0.,8.]:
  for z in [25.,39.,53.]:
   var p:=v3(Vector2(x,z))
   if g.segment(p,p):fixtures.append(p)
 print("static finished ",JSON.stringify(static_counts)," fixtures ",fixtures.size())
 if OS.get_cmdline_user_args().size()>1:
  var selected:Array[Vector3]=[]
  var max_fixture:=int(OS.get_cmdline_user_args()[1])
  for i in max_fixture:selected.append(fixtures[roundi(float(i)*(fixtures.size()-1)/maxf(1.,max_fixture-1.))])
  fixtures=selected
 var timeline_count:=0;var blocked:=0;var partial:=0;var complete:=0;var totals:Array=[]
 for cap in Caps:
  totals.append({"cap":cap,"frames":0,"accepted_observed":0,"signed":0,"offset_frames":0,"rejected_offset_frames":0,"unguarded_unsafe_offset_frames":0,"guarded_unsafe_offset_frames":0,"hold_required":0,"peak_raw_offset_m":0.,"peak_guard_offset_m":0.,"first_frame_reduction_samples":0,"first_frame_reduction_sum_m":0.,"reasons":{}})
 for start in fixtures:
  print("fixture ",timeline_count/8,"/",fixtures.size())
  for i in 8:
   var h:=Vector2.from_angle(i*TAU/8.)
   var sim:=Sim.new()
   sim.managed=true;sim.realm=true;sim.phase="outpost"
   ck(sim.add_player(1,"SweptProxyQA",0,0),"fixture add")
   var p:Dictionary=sim.players[1];p.p=start;p.yaw=0.
   ck(sim.action(1,1,3),"prior input")
   sim.step()
   var rows:Array=[decode(sim)]
   ck(rows[0].action==3,"prior authority sustain")
   ck(sim.movement(1,1,Vector2.ZERO),"zero movement")
   ck(sim.action(1,2,InputCode.dodge_code(h)),"dodge queued")
   sim.step()
   rows.append(decode(sim))
   ck(rows[1].action_id==rows[0].action_id+1 and rows[1].action==4,"actual committed dodge")
   var disp:float=rows[0].p.distance_to(rows[1].p)
   if disp<.02:blocked+=1
   elif disp<3.79:partial+=1
   else:complete+=1
   for tick in range(2,13):
    var movement:=Vector2.ZERO if tick<=3 else Vector2(-h.y,h.x)*.35 if mode=="lateral" else -h*.20
    ck(sim.movement(1,tick,movement),"ordinary movement sequence")
    sim.step();rows.append(decode(sim))
   timeline_count+=1
   for cap_index in Caps.size():
    for profile in [30,60,120,0]:
     var sg=Guard.new(Caps[cap_index]);var raw=Trial.new(Caps[cap_index]);var m=Motion.new()
     var t:Dictionary=totals[cap_index]
     var r:Vector3=rows[0].p;var previous_body:=r;var previous_raw:=r
     var yaw:float=rows[0].yaw
     var age:=0.;var elapsed:=0.;var serial:int=rows[0].action_id
     var tm:=0.;var frame:=0;var saw_dodge:=false
     var m0:Dictionary=m.observe(rows[0],rows[0].test_tick,1,"outpost",Vector3i(1,1,1),InputCode.DIRECTIONAL_DODGE_BUILD,yaw,r,serial,0.,false,true,.016)
     while tm<.59:
      var dt:float=1./profile if profile!=0 else [.016,.029,.011,.023][frame%4]
      tm+=dt;frame+=1
      var idx:=mini(int(floor((tm+1.e-7)/Sim.TICK)),rows.size()-1)
      var row:Dictionary=rows[idx]
      var sample:Dictionary=m.observe(row,row.test_tick,1,"outpost",Vector3i(1,1,1),InputCode.DIRECTIONAL_DODGE_BUILD,yaw,r,serial,age,true,true,dt)
      if row.action_id!=serial:serial=row.action_id;elapsed=0.
      else:elapsed+=dt
      var target:Vector3=row.p
      var new_root:Vector3=target if r.distance_to(target)>4. else r.lerp(target,minf(1.,dt*14.))
      yaw=lerp_angle(yaw,float(row.yaw),minf(1.,dt*14.))
      var raw_offset:Vector3=raw.update(new_root-r,sample,serial,elapsed,dt)
      var candidate:Dictionary=sg.update(r,previous_body,new_root,target,sample,serial,elapsed,dt,"outpost")
      var offset:Vector3=candidate.offset
      t.frames+=1
      if sample.accepted_dodge:
       saw_dodge=true;t.accepted_observed+=1
       if sample.direction_valid:t.signed+=1
       else:ck(offset==Vector3.ZERO,"blocked/unknown gets no lag")
      var raw_body:=new_root+raw_offset
      var body:=new_root+offset
      if raw_offset.length()>.00001:
       t.peak_raw_offset_m=maxf(t.peak_raw_offset_m,raw_offset.length())
       if not (sg.segment(new_root,raw_body) and sg.segment(previous_raw,raw_body) and sg.segment(raw_body,target)):t.unguarded_unsafe_offset_frames+=1
       if not candidate.admitted:t.rejected_offset_frames+=1
      if candidate.hold_required:t.hold_required+=1
      if not candidate.admitted:inc(t.reasons,candidate.reason);ck(offset==Vector3.ZERO,"fallback offset zero")
      if offset.length()>.00001:
       t.offset_frames+=1;t.peak_guard_offset_m=maxf(t.peak_guard_offset_m,offset.length())
       var ok:bool=sg.segment(new_root,body) and sg.segment(previous_body,body) and sg.segment(body,target) and sg.segment(previous_body,new_root)
       if not ok:t.guarded_unsafe_offset_frames+=1
       ck(ok,"guarded offset crossed geometry")
      if sample.accepted_dodge and offset.length()>.00001:
       t.first_frame_reduction_samples+=1;t.first_frame_reduction_sum_m+=new_root.distance_to(r)-body.distance_to(previous_body)
      # If no safe fallback, this diagnostic records unresolved original root;
      # don't invent render behavior. Hold last proxy only for subsequent checks.
      if not candidate.hold_required:previous_body=body
      previous_raw=raw_body;r=new_root;age=dt
     ck(saw_dodge,"actual receipt observed")
 # Explicit negative cases: scope/phase, invalid receipt, unsafe recovered root.
 var q:=fixtures[-1]
 for condition in [{"phase":"wave","sample":{"clear_history":false}},{"phase":"outpost","sample":{"clear_history":true}}]:
  var r:Dictionary=g.update(q,q,q,q,condition.sample,1,.02,.016,condition.phase)
  ck(not r.admitted and r.offset==Vector3.ZERO,"reset rejected")
 for offset in [Vector3(NAN,0,0),Vector3(0,.1,0),Vector3(20,0,0)]:
  var invalid:Dictionary=g.check_candidate(q,q,q,q,offset)
  ck(not invalid.admitted and invalid.offset==Vector3.ZERO,"invalid offset rejected")
 var inside:=v3(Tide.BOXES[0].get_center())
 var bad:Dictionary=g.check_candidate(q,q,inside,inside,Vector3.ZERO)
 ck(not bad.admitted and bad.hold_required,"unsafe fallback explicitly unresolved")
 for t in totals:ck(t.accepted_observed>0 and t.signed>0 and t.offset_frames>0 and t.guarded_unsafe_offset_frames==0,"real receipt coverage")
 var result={"status":"Isolated actual authority receipts and planar Tidewatch static proxy; not full runtime, skin/gear, terrain, camera, performance or Windows QA. No game mutation.","static":static_counts,"scope_clear_edge_starts":starts.size(),"fixture_starts":fixtures.size(),"timelines":timeline_count,"blocked":blocked,"partial":partial,"complete":complete,"profiles":[30,60,120,"jitter"],"post_dodge_motion":mode,"receipt_frames":totals,"checks":checks,"failures":failures}
 var f:=FileAccess.open(OS.get_cmdline_user_args()[0],FileAccess.WRITE);f.store_string(JSON.stringify(result,"  "));f.close()
 print(JSON.stringify(result));quit(0 if failures.is_empty() else 1)
