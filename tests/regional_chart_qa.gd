extends SceneTree
const Chart=preload("res://regional_chart.gd")
const Survey=preload("res://realm_survey.gd")
const Sites=preload("res://wilderness_landmarks.gd")
const Meeting=preload("res://meeting_trail.gd")
func verify()->int:
	var rect:=Rect2(120,90,600,450)
	var focus:=Chart.centre(Vector3(95,0,-310))
	var p:=Vector3(123,0,-452)
	var at:=Chart.project(rect,focus,p)
	if p.distance_to(Chart.point(rect,focus,at))>.01: return 1
	var s:={"chart":Survey.blank(),"broad":Survey.blank()}
	if Chart.pin(s,rect,focus,at)!=null or Chart.pin(s,rect,focus,Vector2.ZERO)!=null: return 2
	Survey.reveal(s.broad,Survey.outer_cell(p),0)
	if Chart.pin(s,rect,focus,at)==null: return 3
	var basin:=Vector3(84,0,-238)
	var xy:=Chart.project(rect,focus,basin)
	Survey.reveal(s.broad,Survey.outer_cell(basin),0)
	if Chart.pin(s,rect,focus,xy)!=null: return 4
	Survey.reveal(s.chart,Survey.cell(basin),0)
	if Chart.pin(s,rect,focus,xy)==null: return 5
	var chart:=Chart.new()
	var tex=chart.map_texture(focus,s)
	if tex.get_size()!=Vector2(Chart.W,Chart.H) or chart.map_texture(focus,s)!=tex: return 6
	var blank=chart.map_texture(focus,{"chart":Survey.blank(),"broad":Survey.blank()})
	if blank==tex or blank.get_image().get_pixel(60,45).r>.2: return 7
	for i in range(Sites.POINTS.size()):
		var site:Vector3=Sites.POINTS[i]
		if Sites.nearby(site)!=i or Chart.Sim.Land.Sites.nearby(site,140.)>=0: return 8
	var m:=Meeting.new()
	m.scout(p)
	if m.objective().line!="Reach your map pin": return 9
	m.sync(true,{"p":p,"hp":1},100)
	if m.objective().line!="Map pin reached": return 10
	m.sync(true,{"p":p,"hp":1},4100)
	if not m.target.is_empty(): return 11
	m.scout(p)
	m.sync(false,{},4200)
	if not m.target.is_empty(): return 12
	var edge:=Chart.centre(Vector3(-99999,0,99999))
	if edge.x!=Chart.Sim.Land.Wild.WEST+Chart.HALF.x or edge.z!=Chart.Sim.Land.Wild.SOUTH-Chart.HALF.y: return 13
	print("PASS: chart round trip, fine starter fog, broad wilderness fog, opaque unknown pixels, cached image invalidation, landmarks and scout arrival/zone reset")
	return 0
func _initialize():
	if not "--isolated-local-qa" in OS.get_cmdline_user_args(): quit(1);return
	var result:=verify()
	if result: push_error("Regional check "+str(result))
	quit(result)
