extends SceneTree
## TEST ONLY. Never loaded by runtime/export. Evaluate exact WIP library in
## original unarmed PAX rig against actual Sim.step and copied presentation
## interpolation (verify the two source expressions below against source).
## Diagnostic candidates are not integration or production eligibility.
const Sim=preload("res://trial_sim.gd")
const Rig="res://assets/pax-rig-v1.glb"
const Fixture="res://tests/isolated_forward_motion_r1/PAX-Forward-Motion-R1.tres"
const Clip="isolated_forward/RunForward_56_R1"
const Speed=5.6
const Cycle=.6
const Stance=5./18.
const RigSHA="b77b548f50ba11fd5cca49d4a534eb73d07ec18b0fcf379ff74432272b9fd562"
var checks:=0
var faults:=0
var actor:Node3D
var skeleton:Skeleton3D
var player:AnimationPlayer
var feet:Array[int]
func _initialize(): go.call_deferred()
func ck(v:bool,m:String):
	checks+=1
	if not v:
		faults+=1
		printerr(m)
func sample(t:float)->Array[Vector3]:
	player.seek(fposmod(t,Cycle),true)
	player.advance(0.)
	skeleton.force_update_all_bone_transforms()
	var out:Array[Vector3]=[]
	for f in feet:out.append(skeleton.global_transform*skeleton.get_bone_global_pose(f).origin)
	return out
func planted(t:float,f:int)->bool:
	return fposmod(t/Cycle+(.5 if f==1 else 0.),1.)<Stance
func fresh_stats()->Dictionary:return {"peak_m_s":0.,"max_stance_drift_m":0.,"pairs":0,"sum_speed_sq":0.}
func count_contact(stats:Dictionary,phase:float,previous:float,positions:Array[Vector3],last:Array[Vector3],anchor:Array[Vector3],dt:float,measure:bool):
	for f in 2:
		if not planted(phase,f):continue
		if not planted(previous,f):anchor[f]=positions[f]
		elif measure:
			var v:=positions[f].distance_to(last[f])/dt
			stats.peak_m_s=maxf(stats.peak_m_s,v)
			stats.max_stance_drift_m=maxf(stats.max_stance_drift_m,positions[f].distance_to(anchor[f]))
			stats.pairs+=1
			stats.sum_speed_sq+=v*v
func finish(stats:Dictionary)->Dictionary:
	stats.rms_m_s=sqrt(stats.sum_speed_sq/maxi(1,stats.pairs))
	stats.erase("sum_speed_sq")
	return stats
func uniform()->Dictionary:
	var dt:=1./480.
	var last:Array[Vector3]=[Vector3.ZERO,Vector3.ZERO]
	var anchor:Array[Vector3]=last.duplicate()
	var stats:=fresh_stats()
	for k in range(289):
		var t:=k*dt
		actor.position=Vector3(0,0,-Speed*t)
		actor.rotation.y=0.
		var pos:=sample(t)
		if k==0:anchor=pos.duplicate()
		else:count_contact(stats,t,t-dt,pos,last,anchor,dt,true)
		last=pos
	return finish(stats)
func authority_trace(turn:bool)->Array[Dictionary]:
	var sim:=Sim.new()
	ck(sim.add_player(1,"IsolatedMotion",0,0),"fresh isolated player")
	sim.phase="wave"
	var p:Dictionary=sim.players[1]
	p.p=Vector3(0,0,8)
	var out:Array[Dictionary]=[{"p":p.p,"yaw":p.yaw,"dir":Vector2.ZERO}]
	for k in range(1,77):
		var dir:=Vector2.UP
		if turn:
			if k>=35 and k<49:dir=Vector2.RIGHT
			elif k>=49 and k<59:dir=Vector2.LEFT
			elif k>=59:dir=Vector2.ZERO
		ck(sim.movement(1,k,dir),"accepted input "+str(k))
		var prev:Vector3=p.p
		sim.step()
		ck(p.p.is_finite() and p.hp>0,"valid authoritative motion")
		if not turn:ck(absf(prev.distance_to(p.p)-Speed*Sim.TICK)<.00002,"straight authority at exact speed")
		out.append({"p":p.p,"yaw":p.yaw,"dir":dir})
	return out
func render_trace(trace:Array[Dictionary],fps:int,drop:bool,turn:bool)->Dictionary:
	var dt:=1./float(fps)
	var phase:=0.
	var elapsed_phase:=0.
	var last_fixed:Array[Vector3]=[Vector3.ZERO,Vector3.ZERO]
	var last_distance:Array[Vector3]=last_fixed.duplicate()
	var anchor_fixed:Array[Vector3]=last_fixed.duplicate()
	var anchor_distance:Array[Vector3]=last_fixed.duplicate()
	var fixed:=fresh_stats();var distance:=fresh_stats()
	var prev_measure:=false
	var snapshot:=0
	var seen:=0
	var age:=0.
	var maximum_speed:=0.;var minimum_speed:=INF
	var admitted:=0;var rejected_turn:=0;var rejected_stop:=0;var rejected_stale:=0
	var stop_phase_errors:Array[float]=[]
	var stop_remaining_m:float=0.
	var stop_tail_m:float=0.
	var was_stop:=true
	actor.position=trace[0].p
	actor.rotation.y=trace[0].yaw
	for frame in range(1,roundi(3.8*fps)+1):
		var t:=float(frame)*dt
		var desired:=mini(trace.size()-1,floori((t+1e-7)/Sim.TICK))
		while seen<desired:
			seen+=1
			# Simulate every 7th snapshot lost. Server input stays unchanged.
			if not drop or seen%7!=0:snapshot=seen
		age=t-snapshot*Sim.TICK
		var tick:Dictionary=trace[snapshot]
		var prev:=actor.position
		var old_yaw:=actor.rotation.y
		var target:Vector3=tick.p
		# Exact current TrialRuntime interpolation expressions, not a prediction.
		actor.position=target if actor.position.distance_to(target)>4.0 else actor.position.lerp(target,minf(1,dt*14))
		actor.rotation.y=lerp_angle(actor.rotation.y,float(tick.yaw),minf(1,dt*14))
		var delta:=actor.position-prev
		var local:=Basis(Vector3.UP,actor.rotation.y+PI).inverse()*delta
		var v:=delta.length()/dt
		# Proposed diagnostic only: disable on stop, turn, stale or large step.
		# Remote action/dodge/gesture/down/gear gates remain future prerequisites.
		var stop:bool=(tick.dir as Vector2).length_squared()<.01
		var turning:=absf(angle_difference(old_yaw,actor.rotation.y))>.005 or absf(local.x)>.05*maxf(.00001,local.z)
		var stale:=age>.0751
		var eligible:=not stop and not turning and not stale and delta.length()<3. and local.z>0. and v>=2.8 and v<=11.2
		if eligible:admitted+=1
		elif stop:rejected_stop+=1
		elif turning:rejected_turn+=1
		elif stale:rejected_stale+=1
		var next_fixed:=elapsed_phase+dt
		var next_distance:=phase+maxf(0.,local.z)/Speed
		if stop and not was_stop:
			stop_remaining_m=prev.distance_to(target)
			var p:=fposmod(phase,Cycle)
			stop_phase_errors.append(minf(absf(p-.0833333333),absf(p-.3833333333)))
		if stop and not stop_phase_errors.is_empty():stop_tail_m+=delta.length()
		was_stop=stop
		# Measure only settled straight section and same contiguous stance.
		# No claim of correctness on turns/stops or dropped-frame entry.
		var measure:=not turn and t>=.8 and eligible
		var pos_fixed:=sample(next_fixed)
		var pos_distance:=sample(next_distance)
		if measure:
			maximum_speed=maxf(maximum_speed,v);minimum_speed=minf(minimum_speed,v)
		if measure and prev_measure:
			count_contact(fixed,next_fixed,elapsed_phase,pos_fixed,last_fixed,anchor_fixed,dt,true)
			count_contact(distance,next_distance,phase,pos_distance,last_distance,anchor_distance,dt,true)
		else:
			anchor_fixed=pos_fixed.duplicate();anchor_distance=pos_distance.duplicate()
		last_fixed=pos_fixed;last_distance=pos_distance
		phase=next_distance;elapsed_phase=next_fixed;prev_measure=measure
	ck(actor.position.is_finite(),"finite presentation")
	if not turn:
		ck(distance.pairs>10 and fixed.pairs>10,"substantial contact evidence")
		ck(distance.max_stance_drift_m<fixed.max_stance_drift_m,"distance-phase reduces straight contact drift")
		ck(distance.sum_speed_sq/distance.pairs<fixed.sum_speed_sq/fixed.pairs,"distance-phase reduces straight contact residual")
	else:
		ck(rejected_turn>0 and rejected_stop>0,"unsafe turn and stop detected")
		ck(stop_remaining_m>.01 and stop_tail_m>.01,"actual presentation still travels after zero authority input")
	return {"fps":fps,"drop_every_seventh_snapshot":drop,"turn_then_stop":turn,"fixed_1x":finish(fixed),"distance_phase":finish(distance),"min_render_speed_m_s":minimum_speed if minimum_speed<INF else 0.,"max_render_speed_m_s":maximum_speed,"eligible_frames":admitted,"turn_rejected_frames":rejected_turn,"stop_rejected_frames":rejected_stop,"stale_rejected_frames":rejected_stale,"illustrative_stop_phase_error_samples_s":stop_phase_errors,"stop_remaining_before_first_zero_m":stop_remaining_m,"stop_tail_travel_m":stop_tail_m}
func go():
	if not OS.get_cmdline_user_args().has("--isolated-local-qa"):
		quit(3);return
	ck(FileAccess.get_sha256(Rig)==RigSHA,"exact original rig")
	ck(FileAccess.get_sha256(Fixture)=="55aceb76ef5157022394a724daaf4e1dd33357a1c3da243f39fb0b9bedc8a7dc","exact handoff resource")
	var packed:=load(Rig) as PackedScene
	if packed==null:quit(2);return
	actor=Node3D.new();root.add_child(actor)
	var body:=packed.instantiate() as Node3D
	actor.add_child(body);body.rotation.y=PI
	skeleton=body.find_children("*","Skeleton3D",true,false)[0]
	player=body.find_children("*","AnimationPlayer",true,false)[0]
	player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	feet=[skeleton.find_bone("Foot.L"),skeleton.find_bone("Foot.R")]
	ck(skeleton.get_bone_count()==56 and feet[0]>=0 and feet[1]>=0,"exact skeleton")
	var lib:=load(Fixture) as AnimationLibrary
	if lib==null:quit(2);return
	ck(lib.get_animation_list().size()==4,"exact four-clip library")
	ck(player.add_animation_library("isolated_forward",lib)==OK,"test-only native mount")
	player.play(Clip);player.advance(0.)
	var a:=player.get_animation(Clip)
	ck(absf(a.length-Cycle)<.00001 and a.get_track_count()==168 and a.loop_mode==Animation.LOOP_LINEAR,"run properties")
	var source:=FileAccess.get_file_as_string("res://trial_runtime.gd")
	ck(source.contains("n.position=target if n.position.distance_to(target)>4.0 else n.position.lerp(target,minf(1,dt*14))"),"pinned production position formula")
	ck(source.contains("n.rotation.y=lerp_angle(n.rotation.y,float(p.yaw),minf(1,dt*14))"),"pinned production yaw formula")
	var uniform_result:=uniform()
	# This reproduces Art's known gate failure. Deliberately don't mask it.
	ck(uniform_result.peak_m_s>.125,"expected native subframe HOLD still reproduced")
	var straight:=authority_trace(false)
	var turning:=authority_trace(true)
	var results:Array=[]
	for fps in [30,60,120]:
		results.append(render_trace(straight,fps,false,false))
		results.append(render_trace(straight,fps,true,false))
		results.append(render_trace(turning,fps,false,true))
	for result in results:ck(result.has("fps"),"complete nonempty result row")
	var report:={"status":"TEST ONLY — R1 HOLD; no native client, gear, LOD, GPU or production integration","checks":checks,"faults":faults,"uniform_480hz":uniform_result,"results":results,"authority_tick_s":Sim.TICK,"source_rig_sha256":RigSHA,"fixture_sha256":FileAccess.get_sha256(Fixture)}
	var path:=OS.get_cmdline_user_args()[-1]
	var file:=FileAccess.open(path,FileAccess.WRITE)
	file.store_string(JSON.stringify(report,"  "))
	file.close()
	actor.free()
	print(JSON.stringify(report))
	quit(1 if faults else 0)
