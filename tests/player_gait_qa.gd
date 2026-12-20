extends SceneTree
const Gait=preload("res://player_gait.gd")
var errors:=0
var samples:=0
var max_slip:=0.
func _initialize(): call_deferred("run")
func check(ok:bool,why:String):
	if not ok: errors+=1;push_error(why)
func contact(actor:Node3D,index:int)->Vector3:
	var part:=actor.get_node("Rig/"+Gait.LEGS[index]) as Node3D
	return part.to_global(part.get_meta("walk_contact"))

func test_walk(g:Node3D,actor:Node3D,people:int,direction:Vector3,speed:float):
	# Restart the measurement with a planted rig. No actual user save data.
	actor.position=Vector3.ZERO
	actor.rotation.y=0.
	g.clock+=1.
	g.animate_actor(actor,false,false)
	var base:Array=[contact(actor,0).y,contact(actor,1).y]
	var before:Array=[contact(actor,0),contact(actor,1)]
	var last_phase:float=actor.get_meta("walk_phase")
	var last_weight:float=actor.get_meta("walk_weight")
	var raised:=0.
	var sample_count:=0
	var drift:=0.
	var dt:=1./60.
	for i in range(150):
		g.clock+=dt
		actor.position+=direction*speed*dt
		g.animate_actor(actor,true,false)
		var phase:float=actor.get_meta("walk_phase")
		var weight:float=actor.get_meta("walk_weight")
		for side in range(2):
			var foot:=contact(actor,side)
			var t:=fposmod(phase+side*.5,1.)
			var previous:=fposmod(last_phase+side*.5,1.)
			if weight>.999 and last_weight>.999 and t< Gait.STANCE and previous< Gait.STANCE and t>=previous:
				sample_count+=1
				var planar:=Vector2(foot.x-before[side].x,foot.z-before[side].z).length()
				drift=maxf(drift,planar)
				check(absf(foot.y-float(base[side]))<.055,"stance height varies too much %d @ %s (%s)"%[people,speed,foot.y-base[side]])
			if t>Gait.STANCE: raised=maxf(raised,foot.y-float(base[side]))
			before[side]=foot
		last_phase=phase;last_weight=weight
	samples+=sample_count
	max_slip=maxf(max_slip,drift)
	check(sample_count>50 and drift<.035,"stance foot slipped %d @ %s: %.4f m/frame (%d samples)"%[people,speed,drift,sample_count])
	check(raised>.07,"no visible airborne step for %d @ %s"%[people,speed])
	var stop_phase:float=actor.get_meta("walk_phase")
	# Requested movement while blocked must not cycle the legs.
	for i in range(24):
		g.clock+=dt
		g.animate_actor(actor,true,false)
	check(is_equal_approx(stop_phase,float(actor.get_meta("walk_phase"))) and actor.get_meta("walk_weight")<.001,"blocked/stop did not settle")
	# A network correction or zone rebase is not a burst of footsteps.
	actor.position+=Vector3(20,0,15)
	g.clock+=dt
	g.animate_actor(actor,true,false)
	check(actor.get_meta("walk_weight")==0. and actor.get_meta("walk_phase")==0.,"large snap caused phantom gait")

func run():
	if not "--isolated-local-qa" in OS.get_cmdline_user_args() or not OS.get_environment("XDG_DATA_HOME").contains("player-gait-qa-"): quit(3);return
	var g:Node3D=load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	for people in [0,1,2,4]:
		for style in ["Warrior","Mage","Rogue","Cleric"]:
			var actor:Node3D=g.FactionArt.create(g,Vector3.ZERO,people,style)
			for pace in [2.0,5.5,7.4]:
				test_walk(g,actor,people,Vector3.FORWARD,pace)
			if style=="Warrior":
				test_walk(g,actor,people,Vector3.BACK,5.5)
				test_walk(g,actor,people,Vector3.RIGHT,4.5)
			# Attacks and rendered equipment remain attached to the same joints.
			g.clock+=.02
			g.animate_actor(actor,false,false)
			g.PlayerActions.pose(actor.get_node("Rig"),"earthshatter",.5)
			check(actor.get_node("Rig/ArmR").rotation.x< -1. and actor.has_node("Rig/ArmR/ClassWeapon"),"attack/weapon mount altered")
			actor.free()
	var ethereal:Node3D=g.FactionArt.create(g,Vector3.ZERO,3,"Cleric")
	g.animate_actor(ethereal,false,false)
	for i in range(40):
		g.clock+=.016
		ethereal.position.z-=.08
		g.animate_actor(ethereal,true,false)
	check(not ethereal.get_node("Rig/LegL").visible and not ethereal.get_node("Rig/LegR").visible and ethereal.get_meta("walk_weight")>.9,"Ethereal floating identity changed")
	ethereal.free()
	# Two actors walking different distances at the same global clock must
	# not run in synchronized lockstep.
	var a:Node3D=g.FactionArt.create(g,Vector3.ZERO,0,"Mage")
	var b:Node3D=g.FactionArt.create(g,Vector3(2,0,0),0,"Mage")
	g.animate_actor(a,false,false);g.animate_actor(b,false,false)
	var total:=0.
	for i in range(25):
		g.clock+=.02
		a.position.z-=.08
		if i%2==0: b.position.z-=.18;total+=.18
		g.animate_actor(a,true,false);g.animate_actor(b,true,false)
	check(not is_equal_approx(a.get_meta("walk_phase"),b.get_meta("walk_phase")),"actors remain global-clock synced")
	check(is_equal_approx(float(b.get_meta("walk_phase")),fposmod(total/Gait.STRIDE[0],1.)),"irregular packet travel phase incorrect")
	print("PLAYER GAIT QA: %d failures; %d measured stance-contact pairs; maximum world lateral slip %.4f m/frame; grounded walk across 4 peoples/4 classes/3 speeds, backwards/sideways, blocked movement, teleport, Ethereal float and action mounts."%[errors,samples,max_slip])
	g.queue_free()
	await process_frame
	quit(2 if errors else 0)
