extends RefCounted
## Render-only locomotion. Phase is accumulated from displayed world travel,
## not a global animation clock; network snapshot interpolation cannot reset it.
const FLOATING=["shore","astral","warden","vault","tideglass"]
const QUADRUPED=["dusk","relay"]
const RELEASE_TIME=.26

static func stride(type:String)->float:
	match type:
		"dusk": return 1.30
		"relay": return .92
		"mitpal": return 1.10
		_: return 1.02

static func stance(type:String)->float:
	return .61 if type!="relay" else .65

static func foot_offset(type:String,phase:float)->Vector2:
	# Each stance foot sweeps back by exactly the distance the body travels
	# in a full cycle. Only the airborne foot returns forward.
	var contact:=stance(type)
	var length:=stride(type)
	var half:=contact*length*.5
	if phase<contact:
		return Vector2(phase*length-half,0.)
	var t:=clampf((phase-contact)/(1.-contact),0,1)
	var lift:=.18 if type=="dusk" else .11 if type=="relay" else .15
	return Vector2(lerpf(half,-half,smoothstep(0.,1.,t)),sin(t*PI)*lift)

static func foot_anchor(part:Node3D)->Vector3:
	# The bottom of the real mesh, in the fixed joint's local coordinates.
	# Bounds are gathered once per instance, not every render frame.
	var bounds:=AABB()
	var found:=false
	for child in part.find_children("*","MeshInstance3D",true,false):
		var mesh:=child as MeshInstance3D
		var local:=part.global_transform.affine_inverse()*mesh.global_transform
		var box:=local*mesh.get_aabb()
		bounds=bounds.merge(box) if found else box
		found=true
	if not found: return Vector3(0,-.8,0)
	return Vector3(bounds.get_center().x,bounds.position.y,bounds.get_center().z)

static func initialize(n:Node3D,limbs:Array,type:String):
	n.set_meta("gait_position",n.position)
	n.set_meta("gait_clock",-1.)
	n.set_meta("gait_phase",0.)
	n.set_meta("gait_weight",0.)
	n.set_meta("gait_last_pose","idle")
	n.set_meta("gait_last_wind",0.)
	n.set_meta("gait_release",-1.)
	for i in range(limbs.size()):
		var part:Node3D=limbs[i]
		var humanoid:=type in ["forest","mitpal","heartwood"]
		var arm:bool=part.get_meta("attack_arm",i>=2 if humanoid else type=="shore")
		var foot:=not type in FLOATING and not arm
		part.set_meta("gait_arm",arm)
		part.set_meta("gait_leg",foot)
		part.set_meta("gait_phase_offset",0. if (i in [0,3] if type in QUADRUPED else i%2==0) else .5)
		part.set_meta("gait_rest_scale",part.scale)
		if foot: part.set_meta("gait_foot",foot_anchor(part))

static func sample(n:Node3D,rig:Node3D,clock:float,raw_pose:String,progress:float,preview:bool)->Dictionary:
	var type:String=n.get_meta("encounter_species")
	var previous:Vector3=n.get_meta("gait_position",n.position)
	var last:float=n.get_meta("gait_clock",-1.)
	var phase:float=n.get_meta("gait_phase",0.)
	var weight:float=n.get_meta("gait_weight",0.)
	var pose:=raw_pose
	var release:float=n.get_meta("gait_release",-1.)
	if preview:
		return {"phase":fposmod(clock*1.6,1.),"weight":1. if pose=="move" else 0.,"pose":pose,"release":.55,"speed":0.}
	var dt:=clampf(clock-last,0.,.12) if last>=0. else 0.
	var movement:=Vector2(n.position.x-previous.x,n.position.z-previous.z).length()
	# Corrections/zone snaps are not steps, and never wind the feet through
	# many cycles. A new rig starts planted. Ignore non-forward time jumps.
	if movement>2.5 or clock<last:
		phase=0.
		weight=0.
		movement=0.
	var unit:=maxf(.1,absf(rig.scale.z*n.scale.z))
	var velocity:=movement/maxf(dt,.0001)
	var active:=dt>0. and movement>.0003 and velocity>.035
	var old_pose:String=n.get_meta("gait_last_pose","idle")
	if raw_pose=="wind":
		n.set_meta("gait_last_wind",progress)
		release=-1.
	elif old_pose=="wind" and float(n.get_meta("gait_last_wind",0.))>=.68:
		# The remote protocol announces a completed cast by removing its warning.
		# Only show a short follow-through after a late-stage windup, never
		# invent a collision, hit number, or damage event.
		release=clock
	elif raw_pose=="strike" and old_pose!="strike" and release<0.:
		release=clock
	n.set_meta("gait_last_pose",raw_pose)
	n.set_meta("gait_release",release)
	var release_progress:=clampf((clock-release)/RELEASE_TIME,0.,1.) if release>=0. else 1.
	if raw_pose!="wind" and release>=0. and release_progress<1.:
		pose="strike"
	elif raw_pose!="wind" and raw_pose!="strike":
		pose="move" if active or weight>.05 else "idle"
	if pose in ["wind","strike"]:
		weight=0.
	else:
		if active: phase=fposmod(phase+movement/unit/stride(type),1.)
		# Hold the current phase between short network packets; decay gently
		# with no travel rather than flip from 'walk' to 'idle' each snapshot.
		weight=move_toward(weight,1. if active else 0.,dt*(18. if active else 7.))
	n.set_meta("gait_position",n.position)
	n.set_meta("gait_clock",clock)
	n.set_meta("gait_phase",phase)
	n.set_meta("gait_weight",weight)
	return {"phase":phase,"weight":weight,"pose":pose,"release":release_progress,"speed":velocity}

static func leg(part:Node3D,type:String,phase:float,weight:float,body_y:float,rig_scale:float):
	# Solve a fixed-root sagittal foot target. Mild length compensation for
	# rigid modular legs provides lift/plant without detaching hip joints.
	# A future skeletal mesh can replace this with true knee/ankle IK.
	var anchor:Vector3=part.get_meta("gait_foot")
	var rest:Vector3=part.get_meta("gait_rest_scale")
	var t:=fposmod(phase+float(part.get_meta("gait_phase_offset")),1.)
	var step:=foot_offset(type,t)*weight
	var wanted_y:=anchor.y+step.y-body_y/maxf(.1,rig_scale)
	var wanted_z:=anchor.z+step.x
	var adjusted_y:=-sqrt(maxf(.01,wanted_y*wanted_y+wanted_z*wanted_z-anchor.z*anchor.z))
	var stretch:=clampf(adjusted_y/minf(-.1,anchor.y),.79,1.23)
	adjusted_y=anchor.y*stretch
	part.scale=Vector3(rest.x,rest.y*stretch,rest.z)
	part.rotation.x=atan2(-wanted_z,-wanted_y)-atan2(-anchor.z,-adjusted_y)
	part.rotation.z=0.
