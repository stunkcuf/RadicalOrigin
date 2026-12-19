extends SceneTree
## Motion samples use the same interpolated transform/idle flag cadence as
## the multiplayer client. Never reads persistence beyond the test's isolated home.
var game:Node
var Gait

func _initialize(): call_deferred("run")

func fail(reason:String):
	push_error(reason)
	quit(2)

func run():
	if not "--isolated-local-qa" in OS.get_cmdline_user_args():
		fail("Isolated flag required");return
	Gait=load("res://creature_gait.gd")
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	var types:=["forest","mitpal","dusk","relay","heartwood"]
	for type in types:
		var n:Node3D=game.EnemyArt.create(game,Vector3.ZERO,{"id":type,"variant":0,"plate":3.2,"ring":1.1})
		var rig:=n.get_node("EncounterRig") as Node3D
		var legs:Array=[]
		var anchors:Array=[]
		var last:Dictionary={}
		for part in n.get_meta("encounter_limbs"):
			if part.get_meta("gait_leg"):
				legs.append(part)
				anchors.append(part.position)
		if legs.size()!=(4 if type in ["dusk","relay"] else 2):
			fail("wrong leg count "+type);return
		game.EnemyArt.animate(n,0.,"idle")
		var rest_feet:Array=[]
		for part in legs: rest_feet.append(part.to_global(part.get_meta("gait_foot")))
		var goal:=Vector3.ZERO
		var contact_frames:=0
		var max_slide:=0.
		var max_y_error:=0.
		var max_lift:=0.
		var idle_move_frames:=0
		for frame in range(1,241):
			# The older authority sends a sample every 50ms; the render side
			# interpolates over each snapshot. Its position-error flag flickers.
			if frame%3==0: goal.z-=.055
			var error:=n.position.distance_to(goal)
			n.position=n.position.lerp(goal,13./60.)
			var where:=n.position
			var raw:="move" if error>.08 else "idle"
			game.EnemyArt.animate(n,float(frame)/60.,raw)
			if not n.position.is_equal_approx(where):fail("Modified authority position "+type);return
			var weight:float=n.get_meta("gait_weight")
			var phase:float=n.get_meta("gait_phase")
			if raw=="idle" and weight>.95: idle_move_frames+=1
			for j in range(legs.size()):
				var part:Node3D=legs[j]
				var t:=fposmod(phase+float(part.get_meta("gait_phase_offset")),1.)
				var foot:=part.to_global(part.get_meta("gait_foot"))
				var stance:bool=t>.02 and t<Gait.stance(type)-.02
				var height:=foot.y-float(rest_feet[j].y)
				if not part.position.is_equal_approx(anchors[j]):fail("Detached hip "+type);return
				if not part.transform.is_finite():fail("Nonfinite pose "+type);return
				if frame>24 and weight>.95:
					if stance:
						max_y_error=maxf(max_y_error,absf(height))
						if last.has(j) and last[j].stance:
							var prev:Vector3=last[j].foot
							max_slide=maxf(max_slide,Vector2(foot.x-prev.x,foot.z-prev.z).length())
							contact_frames+=1
					else: max_lift=maxf(max_lift,height)
				last[j]={"stance":stance,"foot":foot}
		print("%s contact samples=%d max stance slide=%.4fm max stance vertical error=%.4fm swing lift=%.3fm animated idle-flag frames=%d"%[type,contact_frames,max_slide,max_y_error,max_lift,idle_move_frames])
		if contact_frames<50 or idle_move_frames<30 or max_slide>.025 or max_y_error>.14 or max_lift<.07:
			fail("Distance driven gait or ground contact failed "+type);return
		var stop_position:=n.position
		var phase_before:float=n.get_meta("gait_phase")
		for frame in range(241,272): game.EnemyArt.animate(n,float(frame)/60.,"idle")
		if float(n.get_meta("gait_weight"))>.001 or not is_equal_approx(float(n.get_meta("gait_phase")),phase_before):
			fail("Feet keep cycling without travel "+type);return
		var stop_phase:float=n.get_meta("gait_phase")
		n.position=stop_position+Vector3(0,0,-12.)
		game.EnemyArt.animate(n,272./60.,"move")
		if not is_zero_approx(float(n.get_meta("gait_phase"))) or not is_zero_approx(float(n.get_meta("gait_weight"))):
			fail("Snap driven fake stride "+type);return
		n.queue_free()
	# Remote attack follows through only after a sufficiently advanced windup.
	var attacker:Node3D=game.EnemyArt.create(game,Vector3.ZERO,{"id":"forest","variant":0,"plate":3.2,"ring":1.1})
	game.EnemyArt.animate(attacker,1.,"wind",.85)
	game.EnemyArt.animate(attacker,1.05,"idle")
	game.EnemyArt.animate(attacker,1.16,"idle")
	if float(attacker.get_meta("gait_release"))!=1.05 or attacker.get_node("EncounterRig").position.z>=-.05:
		fail("No visible release on committed warning completion");return
	game.EnemyArt.animate(attacker,1.4,"idle")
	if not is_zero_approx(attacker.get_node("EncounterRig").position.z):
		fail("Attack follow-through never ends");return
	game.EnemyArt.animate(attacker,2.,"wind",.2)
	game.EnemyArt.animate(attacker,2.05,"idle")
	if float(attacker.get_meta("gait_release"))>=0.:
		fail("Early cancellation incorrectly becomes strike");return
	attacker.queue_free()
	for type in ["shore","astral","warden","vault","tideglass"]:
		var n:Node3D=game.EnemyArt.create(game,Vector3.ZERO,{"id":type,"variant":0,"plate":3.5,"ring":1.2})
		for part in n.get_meta("encounter_limbs"):
			if part.get_meta("gait_leg"):
				fail("Invented feet for a hovering creature "+type);return
		game.EnemyArt.animate(n,.2,"idle")
		game.EnemyArt.animate(n,1.2,"idle")
		n.queue_free()
	print("PASS: actual multiplayer interpolation advances grounded locomotion, planted contacts, air swing, stop/snap reset, fixed roots, late strike follow-through, and intentional hover species")
	game.queue_free()
	await process_frame
	quit()
