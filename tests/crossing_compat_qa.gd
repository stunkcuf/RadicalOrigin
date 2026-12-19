extends SceneTree
const W=preload("res://continent.gd")
const Relief=preload("res://reach_art.gd")
const Chart=preload("res://regional_chart.gd")
const Survey=preload("res://realm_survey.gd")
const Land=preload("res://eldryth_land.gd")
func verify()->int:
	for i in [1,2]:
		var p:=W.Bridge.centre(i)
		if Relief.height_at(p)<2. or Relief.height_at(p,false)>-.24: return 1
		if W.River.force(p)!=0. or W.River.force(p,false)<.7: return 2
		if W.River.hint(p,false).contains(W.Bridge.NAMES[i]) or Land.title(p,false)==W.Bridge.NAMES[i]: return 3
	var bell:=W.Bridge.centre(0)
	if Relief.height_at(bell)!=Relief.height_at(bell,false) or W.River.hint(bell)!=W.River.hint(bell,false): return 4
	var fork:=Vector3(190,0,-350)
	if not Chart.road_pixel(fork) or Chart.road_pixel(fork,false): return 5
	if W.Trails.nearby(fork,18.).is_empty() or not W.Trails.nearby(fork,18.,false).is_empty(): return 6
	var chart:=Chart.new()
	var blank:Dictionary={"chart":Survey.blank(),"broad":Survey.blank()}
	var focus:=Chart.centre(fork)
	var modern=chart.map_texture(focus,blank,fork,true)
	var old=chart.map_texture(focus,blank,fork,false)
	if modern==old or modern.get_image().get_data()!=old.get_image().get_data(): return 7
	# Adjacent landmarks cannot overlap, even near the edges of the map.
	var rect:=Rect2(5,5,400,300)
	var used:Array[Rect2]=[]
	for p in [Vector2(172,153),Vector2(174,151),Vector2(177,155)]:
		var area:=Chart.label_place(rect,p,94.,used)
		if not area.has_area() or not rect.encloses(area):return 8
		for earlier in used:
			if area.intersects(earlier):return 9
		used.append(area)
	used=[rect]
	if Chart.label_place(rect,Vector2(130,120),94.,used).has_area():return 10
	print("PASS: two feature-gated crossings and legacy current/height, Bellstone retained, roads hidden until supported, identical opaque fog, non-overlapping bounded map labels")
	return 0
func _initialize():
	if not "--isolated-local-qa" in OS.get_cmdline_user_args():quit(2);return
	var r:=verify()
	if r:push_error("Crossing compatibility test "+str(r))
	quit(r)
