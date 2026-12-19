extends SceneTree
const S=preload("res://trial_sim.gd")
const W=S.Land.Wild
const B=W.Bridge
const Trails=W.Trails
const Signs=preload("res://trail_waymarks.gd")
const Chart=preload("res://regional_chart.gd")
func verify()->int:
	var path:Array=Trails.ROUTES.back()
	if path[0]!=Vector2(84,-238) or path.back()!=Vector2(132,-1072):return 1
	var length:=0.
	var samples:=0
	for j in range(path.size()-1):
		var a:Vector2=path[j]
		var b:Vector2=path[j+1]
		length+=a.distance_to(b)
		var steps:=ceili(a.distance_to(b))
		for k in range(steps+1):
			var at:=a.lerp(b,float(k)/steps)
			var p:=Vector3(at.x,0,at.y)
			samples+=1
			if Trails.nearest(p,12.)>.02 or W.surface(p)<-.24 or W.River.force(p)>.01:return 2
	var min_clear:=INF
	var wet_count:=0
	for i in range(B.NAMES.size()):
		var at:=B.centre(i)
		var axis:=B.axis(i)
		var side:=Vector3(axis.z,0,-axis.x)
		var levels:=B.profile(i,W.raw_surface)
		if B.crossing(at)!=i or B.crossing(at+side*(B.width(i)+.25))>=0 or B.crossing(at+axis*(B.half(i)+.25))>=0 or not W.River.hint(at).contains(B.NAMES[i]):return 3
		if S.Land.title(at)!=B.NAMES[i]:return 4
		# Verify deck/road agreement and every wet sample across all three
		# bridge footprints. Actual bridge centerline ramp grade is bounded.
		var old_y:=W.surface(at-axis*B.half(i))
		for k in range(-int(B.half(i)),int(B.half(i))+1):
			var p:=at+axis*k
			var y:float=B.height_for(i,k,levels)
			var height:=W.surface(p)
			if height<y-.01 or absf(height-old_y)>.3 or Trails.nearest(p,12.)>.25:
				print("deck mismatch ",i," at ",k," heights ",height," ",y," ",old_y," road ",Trails.nearest(p,12.));return 5
			if W.River.velocity(p,axis*5.6).distance_to(axis*5.6)>.001:return 6
			old_y=height
			for offset in [-B.width(i)*.8,0.,B.width(i)*.8]:
				var q:Vector3=p+side*offset
				var ground:=W.raw_surface(q)
				if ground<-.24:
					wet_count+=1
					min_clear=minf(min_clear,y-ground)
					if y<1. or W.surface(q)<1. or ground>=y or W.River.force(q)!=0.:return 7
		if not Chart.road_pixel(at) or not preload("res://ground_cover.gd").protected(at):return 8
	# In a nearby nonbridge river segment the original current still acts.
	var river:=Vector3(480,0,W.River.bed(480))
	if W.River.force(river)<.5 or W.River.velocity(river,Vector3.FORWARD*5.6).distance_to(Vector3.FORWARD*5.6)<1.:return 9
	# Actual server simulation accepts ordinary movement on the new deck
	# in both directions, at base walking speed, with no special action.
	var sim=S.new()
	sim.phase="outpost"
	sim.managed=true
	if not sim.add_player(2,"Bridge QA",0,1):return 10
	var hero:Dictionary=sim.players[2]
	for i in [1,2]:
		var c:=B.centre(i);var axis:=B.axis(i)
		hero.p=c-axis*(B.half(i)-1.)
		var count:=floori(2.*(B.half(i)-1.)/(S.TICK*5.6))
		var seq:int=hero.last_input
		for sign_ in [1.,-1.]:
			var start:Vector3=hero.p
			var direction:Vector3=axis*sign_
			for j in range(count):
				seq+=1
				if not sim.movement(2,seq,Vector2(direction.x,direction.z)):return 11
				sim.step()
			if absf((hero.p-start).dot(axis)-sign_*count*S.TICK*5.6)>.08 or absf((hero.p-c).dot(Vector3(axis.z,0,-axis.x)))>.05:return 12
		sim.foes.clear()
	# No discovery bits are granted by new roads: blank chart rejects a pin.
	var blank:Dictionary={"chart":preload("res://realm_survey.gd").blank(),"broad":preload("res://realm_survey.gd").blank()}
	if Chart.known(blank,B.centre(1)) or Chart.known(blank,B.centre(2)):return 13
	print("PASS: ",roundi(length)," m alternate route, ",samples," dry samples, ",wet_count," elevated wet samples, minimum deck clearance ",snappedf(min_clear,.01)," m, protected crossing current, chart fog and real server movement both directions")
	return 0
func _initialize():
	if not "--isolated-local-qa" in OS.get_cmdline_user_args() or not OS.get_environment("XDG_DATA_HOME").contains("route-test-"):quit(2);return
	var r:=verify()
	if r:push_error("Bridge QA failure "+str(r))
	quit(r)
