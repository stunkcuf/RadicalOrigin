extends RefCounted
# Isolated diagnostic ONLY; stock authored mesh, no new clip or authority inputs.
const Rake=preload("res://shorebound_rake_presentation.gd")
const STEP=.05
const TRANSITION=.18
var model:RefCounted
var body:Node3D
var parts:Dictionary={}
var stock:Dictionary={}
var displayed:Dictionary={}
var origin_pose:Dictionary={}
var previous_root:=Vector3.INF
var previous_authority:=Vector3.INF
var previous_yaw:=0.
var previous_tick:=-1
var previous_seq:=-1
var previous_id:=-1
var clean:=0
var zero_run:=0
var mode:="stock"
var reason:="initial"
var phase_distance:=0.
var remaining:=0.
var age:=0.
var weight:=0.
var consumed:=0.
var receipt_distance:=0.
var display_distance:=0.
var last_receipt_speed:=0.
var last_turn:=0.
var receipt_mode:="none"

func install(actor:Node3D)->bool:
	var rig:=actor.get_node_or_null("EncounterRig") as Node3D
	if rig==null or rig.get_meta("encounter_asset","")!="shore" or not rig.has_meta("reviewed_body"):return false
	model=rig.get_meta("reviewed_body")
	body=rig.get_node_or_null("ReviewedBody") as Node3D
	if body==null or model.model!=body or body.scene_file_path!="res://assets/encounters/shore.glb" or model.shell==null:return false
	var originals:=body.find_children("*","MeshInstance3D",true,false)
	if originals.size()!=24:return false
	var count:=0
	for mesh in originals:
		if mesh.mesh==null or mesh.skin!=null:return false
		count+=mesh.mesh.get_surface_count()
		parts[body.get_path_to(mesh)]=mesh
	if count!=123 or parts.size()!=24:return false
	stock=read_pose()
	displayed=stock.duplicate()
	return true

func read_pose()->Dictionary:
	var p:Dictionary={}
	for path in parts:p[path]=parts[path].transform
	return p

func assign_pose(p:Dictionary):
	for path in p:parts[path].transform=p[path]

func before_stock():
	if not stock.is_empty():assign_pose(stock)

func flat_support(actor:Node3D,height:Callable)->bool:
	var center:=float(height.call(actor.position))
	for x in [-2.85,0.,2.85]:
		for z in [-2.85,0.,2.85]:
			if absf(float(height.call(actor.position+Vector3(x,0,z)))-center)>.006:return false
	return absf(actor.position.y-center)<.006

func blend(a:Dictionary,b:Dictionary,w:float)->Dictionary:
	if w<=0.:return a.duplicate()
	if w>=1.:return b.duplicate()
	var p:Dictionary={}
	for path in b:
		var aa:Transform3D=a[path]
		var bb:Transform3D=b[path]
		p[path]=Transform3D(Basis(aa.basis.get_rotation_quaternion().slerp(bb.basis.get_rotation_quaternion(),w)).scaled(bb.basis.get_scale()),aa.origin.lerp(bb.origin,w))
	return p

func fallback(why:String):
	mode="stock"
	reason=why
	receipt_mode="none"
	clean=0
	zero_run=0
	remaining=0.
	weight=0.
	age=0.
	origin_pose.clear()
	displayed=stock.duplicate()
	assign_pose(stock)

func after_stock(actor:Node3D,e:Dictionary,tick:int,dt:float,unsafe:bool,height:Callable,clock:float):
	var prior_display:=displayed.duplicate()
	stock=read_pose()
	consumed=0.
	receipt_distance=0.
	display_distance=0.
	var at:Vector3=e.get("p",Vector3.INF)
	var yaw:=float(e.get("yaw",0.))
	var seq:=int(e.get("sequence",-1))
	var id:=int(e.get("id",-1))
	var fresh:=tick!=previous_tick
	var span:=tick-previous_tick
	var old_at:=previous_authority
	var old_yaw:=previous_yaw
	var same:=id==previous_id and seq==previous_seq
	if previous_root.is_finite():display_distance=Vector2(actor.position.x-previous_root.x,actor.position.z-previous_root.z).length()
	previous_root=actor.position
	if fresh:
		previous_tick=tick
		previous_authority=at
		previous_yaw=yaw
		previous_id=id
		previous_seq=seq
	if unsafe or not Rake.matches(e) or not at.is_finite() or not is_finite(yaw) or id<0 or tick<0 or seq<0 or float(e.get("hp",0.))<=0. or not flat_support(actor,height):
		fallback("unsafe_identity_support");return
	if not e.get("cast",{}).is_empty() or e.has("motion_release") or e.has("dusk_release") or e.has("relay_release") or e.has("astral_release"):
		fallback("cast_or_release");return
	if display_distance>3. or (fresh and (span!=1 or not same or not old_at.is_finite())):
		fallback("discontinuity");return
	if not fresh and (not same or at!=previous_authority or absf(angle_difference(yaw,previous_yaw))>.00001):
		fallback("inconsistent_repeat");return
	if fresh:
		var delta:=Vector2(at.x-old_at.x,at.z-old_at.z)
		receipt_distance=delta.length()
		last_receipt_speed=receipt_distance/STEP
		last_turn=absf(angle_difference(old_yaw,yaw))
		# Compact snapshots are quantized; only actual accepted 1.15m/s
		# native idle patrol / 3m/s ordinary chase, or stationary, qualify.
		# No post-hit/miss accelerated pursuit / return clip is introduced.
		if receipt_distance<=.005:
			zero_run+=1
			remaining=0.
			# Real stock idle patrol alternates 1.15m/s and 1–2 zero
			# ticks (walk_enemy's 6cm threshold). A single zero receipt
			# must stop phase advance but must NOT reset the transition.
			# Three consecutive zero receipts confirm a nonmoving seam.
			receipt_mode="hold" if mode=="walk" and zero_run<3 else "turn" if last_turn>.015 else "idle"
		elif (absf(last_receipt_speed-3.)<=.20 or absf(last_receipt_speed-1.15)<=.20) and last_turn<=.26 and Vector2(-sin(yaw),-cos(yaw)).dot(delta.normalized())>=.90:
			zero_run=0
			receipt_mode="walk"
			# Unspent previous accepted motion cannot be carried indefinitely.
			remaining=minf(remaining+receipt_distance,.30)
		else:
			fallback("unsupported_speed_or_direction");return
		clean+=1
	if clean<2:
		reason="reacquire";displayed=stock.duplicate();return
	if receipt_mode=="none":fallback("no_receipt");return
	var next:="walk" if receipt_mode in ["walk","hold"] else "idle"
	if mode!=next:
		origin_pose=prior_display
		age=0.
		weight=0.
		if next=="walk":
			phase_distance=model.stride*3.
		mode=next
	else:
		age=minf(TRANSITION,age+dt)
		weight=smoothstep(0.,TRANSITION,age)
	if mode=="walk" and receipt_mode=="walk":
		consumed=minf(remaining,display_distance)
		remaining-=consumed
		phase_distance+=consumed
	# Sample the existing procedural stock shell independent of its cache.
	# Preserve exact stock pose and shell diagnostic for next stock sample.
	var floor_error:float=model.shell.floor_error
	model.shell.pose("walk" if mode=="walk" else "idle",phase_distance/3. if mode=="walk" else floorf(clock*24.)/24.,2.5,0.)
	var target:=read_pose()
	model.shell.floor_error=floor_error
	displayed=blend(origin_pose,target,weight)
	assign_pose(displayed)
	reason=receipt_mode

func diagnostic()->Dictionary:
	return {"mode":mode,"reason":reason,"clean":clean,"receipt_mode":receipt_mode,"phase_distance":phase_distance,"remaining":remaining,"weight":weight,"consumed":consumed,"receipt_distance":receipt_distance,"display_distance":display_distance,"speed":last_receipt_speed,"turn":last_turn,"zero_run":zero_run}
