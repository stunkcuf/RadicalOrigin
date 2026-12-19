extends SceneTree
const Signs=preload("res://trail_waymarks.gd")
const Reach=preload("res://reach_art.gd")
const Chart=preload("res://regional_chart.gd")
const Survey=preload("res://realm_survey.gd")
func verify()->int:
	var roads=Signs.Trails
	for sign in Signs.SIGNS:
		var p:Variant=Signs.position_for(sign,Reach.height_at)
		if not p is Vector3 or p.y<-.05:
			print("Unusable sign: ",sign[0]);return 1
		if not Signs.clear(p) or roads.nearest(p,15.)<5.6 or roads.nearest(Signs.to_world(sign[0]),15.)>.01: return 2
		for option in sign[1]:
			# Every sign points down actual adjacent trail, not straight
			# across unknown terrain. Verify samples along each segment.
			for step in range(1,10):
				var at:Vector2=sign[0].lerp(option[0],step*.1)
				if roads.nearest(Signs.to_world(at),15.)>.03:
					print("Not a road: ",sign[0]," -> ",option);return 3
			if option[2]<=0 or Signs.direction(sign[0],option[0]).length()<.99: return 4
		if Signs.lines(sign).split("\n").size()!=sign[1].size():return 5
	for landmark in Reach.Sim.Landmarks.POINTS:
		if roads.nearest(landmark,15.)>.01 or not Chart.road_pixel(landmark): return 6
	# Radar clipping near an endpoint must not extend an imaginary road
	# backwards or past an endpoint; every returned point is in the circle.
	for origin in [Vector3(-15,0,25),Vector3(57,0,-209),Vector3(-96,0,-530),Vector3(-1370,0,-2120)]:
		for line in roads.nearby(origin,43.):
			for at in line:
				if origin.distance_to(at)>43.01 or roads.nearest(at,15.)>.04:return 7
	# A road must not appear in the blank map. At pixel resolution seek
	# known road pixels, reveal one, and insist unknown pixels stay exact.
	var focus:=Chart.centre(Vector3(65,0,-160))
	var known:Dictionary={"chart":Survey.blank(),"broad":Survey.blank()}
	var chart:=Chart.new()
	var blank:=chart.map_texture(focus,known).get_image()
	var found:=false
	var pixel:=Vector2i.ZERO
	for y in Chart.H:
		for x in Chart.W:
			var at:=focus+Vector3(((x+.5)/Chart.W-.5)*Chart.HALF.x*2.,0,((y+.5)/Chart.H-.5)*Chart.HALF.y*2.)
			if Reach.Land.Wild.edge(at)>=0 or at.distance_to(Vector3(65,0,-160))>60. or not Chart.road_pixel(at):continue
			Survey.reveal(known.chart,Survey.cell(at),0)
			pixel=Vector2i(x,y)
			found=true
			break
		if found: break
	if not found:return 8
	var next:=chart.map_texture(focus,known).get_image()
	if next.get_pixelv(pixel).is_equal_approx(blank.get_pixelv(pixel)):return 9
	for y in Chart.H:
		for x in Chart.W:
			var at:=focus+Vector3(((x+.5)/Chart.W-.5)*Chart.HALF.x*2.,0,((y+.5)/Chart.H-.5)*Chart.HALF.y*2.)
			if not Chart.known(known,at) and not next.get_pixel(x,y).is_equal_approx(blank.get_pixel(x,y)):return 10
	print("PASS: all signed junctions have dry roadside footings and real outgoing road segments; three connected ruins, exact radar clipping and opaque map fog")
	return 0
func _initialize():
	if not "--isolated-local-qa" in OS.get_cmdline_user_args():quit(1);return
	var result:=verify()
	if result:push_error("Waymark check "+str(result))
	quit(result)
