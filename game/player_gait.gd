extends RefCounted
## Travel-driven render-only stride for Eldryth's authored player/world rigs.
## The authority still owns position, movement speed, collision, and damage.
const Ground=preload("res://creature_gait.gd")
const STRIDE=[1.86,1.76,2.02,1.86,1.88]
const STANCE=.52
const LIFT=[.16,.13,.18,.10,.17]
const LEGS=["LegL","LegR"]

static func initialize(actor:Node3D,rig:Node3D,clock:float):
	actor.set_meta("walk_last_position",actor.position)
	actor.set_meta("walk_last_clock",clock)
	actor.set_meta("walk_phase",0.)
	actor.set_meta("walk_weight",0.)
	actor.set_meta("walk_direction",Vector3.FORWARD)
	for part_name in LEGS:
		var part:=rig.get_node(part_name) as Node3D
		part.set_meta("walk_rest_scale",part.scale)
		part.set_meta("walk_contact",Ground.foot_anchor(part))

static func stride_offset(phase:float,length:float,lift:float)->Vector2:
	# A stance foot travels backward relative to the body by exactly the
	# distance the body advances. The airborne foot sweeps back forward.
	var half:=length*STANCE*.5
	if phase<STANCE: return Vector2(phase*length-half,0.)
	var swing:=clampf((phase-STANCE)/(1.-STANCE),0.,1.)
	return Vector2(lerpf(half,-half,smoothstep(0.,1.,swing)),sin(swing*PI)*lift)

static func plant(part:Node3D,direction:Vector3,offset:Vector2,weight:float,body_y:float):
	var contact:Vector3=part.get_meta("walk_contact")
	var rest:Vector3=part.get_meta("walk_rest_scale")
	# Use the authored mesh's actual contact point, not a fixed pelvis-to-floor
	# approximation. A small axial compensation on rigid limbs keeps the
	# foot on the target without detaching the hip or adding synthetic bones.
	var rest_contact:=contact*rest
	var wanted:=rest_contact-direction*offset.x*weight+Vector3.UP*(offset.y*weight-body_y)
	var horizontal_sq:=rest_contact.x*rest_contact.x+rest_contact.z*rest_contact.z
	var axial:=sqrt(maxf(.01,wanted.length_squared()-horizontal_sq))
	var length_scale:=clampf(axial/maxf(.1,absf(rest_contact.y)),.76,1.29)
	part.scale=Vector3(rest.x,rest.y*length_scale,rest.z)
	var scaled:=contact*part.scale
	if scaled.length_squared()>.0001 and wanted.length_squared()>.0001:
		part.quaternion=Quaternion(scaled.normalized(),wanted.normalized())
	else: part.quaternion=Quaternion.IDENTITY

static func pose(actor:Node3D,rig:Node3D,clock:float):
	if not actor.has_meta("walk_phase"): initialize(actor,rig,clock)
	var people:=clampi(int(actor.get_meta("people",0)),0,STRIDE.size()-1)
	var previous:Vector3=actor.get_meta("walk_last_position")
	var elapsed:float=clock-float(actor.get_meta("walk_last_clock"))
	var delta:=actor.position-previous
	delta.y=0.
	var distance:=delta.length()
	var phase:float=actor.get_meta("walk_phase")
	var weight:float=actor.get_meta("walk_weight")
	var direction:Vector3=actor.get_meta("walk_direction")
	# Reconnect/teleport, region rebases and paused clocks are not footsteps.
	var snapped:=distance>2.4 or elapsed<0. or elapsed>.28
	if snapped:
		distance=0.;phase=0.;weight=0.
	var dt:=clampf(elapsed,0.,.12)
	var scale_:float=maxf(.1,absf(actor.scale.z*rig.scale.z))
	var active:=not snapped and dt>0. and distance>.0002 and distance/dt>.045
	if active:
		var local:=actor.basis.orthonormalized().inverse()*delta.normalized()
		local.y=0.
		if local.length_squared()>.0001: direction=local.normalized()
		phase=fposmod(phase+distance/(STRIDE[people]*scale_),1.)
	weight=move_toward(weight,1. if active else 0.,dt*(18. if active else 7.))
	actor.set_meta("walk_last_position",actor.position)
	actor.set_meta("walk_last_clock",clock)
	actor.set_meta("walk_phase",phase)
	actor.set_meta("walk_weight",weight)
	actor.set_meta("walk_direction",direction)
	var arm_swing:=sin(phase*TAU)*.49*weight
	var left:=rig.get_node("ArmL") as Node3D
	var right:=rig.get_node("ArmR") as Node3D
	rig.rotation=Vector3.ZERO
	left.rotation=Vector3(-arm_swing,0,0)
	right.rotation=Vector3(arm_swing,0,0)
	if people==3:
		# Swathern Lights float rather than feigning invisible foot contacts.
		rig.position.y=.05*sin(clock*3.2)+.05*weight
		left.rotation.z=-.12*weight;right.rotation.z=.12*weight
		return
	var body_y:=lerpf(sin(clock*2.)*.012,.035*(1.-cos(phase*TAU*2.)),weight)
	rig.position.y=body_y
	for i in range(LEGS.size()):
		var part:=rig.get_node(LEGS[i]) as Node3D
		var t:=fposmod(phase+float(i)*.5,1.)
		plant(part,direction,stride_offset(t,STRIDE[people],LIFT[people]),weight,body_y)
