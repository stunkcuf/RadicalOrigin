extends SceneTree
const Trails=preload("res://wilderness_paths.gd")
const Wayfinder=preload("res://realm_wayfinder.gd")

func fail(message:String):
	push_error(message)
	quit(1)

func _initialize():
	if not "--isolated-local-qa" in OS.get_cmdline_user_args() or not OS.get_environment("XDG_DATA_HOME").contains("route-test-"):
		fail("Isolated test only")
		return
	var origin:=Vector3(640,0,-280)
	var destination:=Vector3(-3984,0,-3286)
	var first:=Trails.next_waypoint(origin,destination)
	if first==destination or first.distance_to(origin)<24.:
		fail("Long journey did not produce a forward trail turn")
		return
	if Trails.nearest(first,1.1)>1.:
		fail("Breadcrumb is not on an authored trade trail")
		return
	var frame:={"phase":"outpost","realm":true}
	var me:={"p":origin,"hp":100}
	var guided:=Wayfinder.trail_guide({"p":destination,"line":"Find the Dusk Wastes"},frame,me)
	if not guided.get("trail",false) or guided.p!=first or guided.destination!=destination:
		fail("Wayfinder did not preserve destination while choosing trail turn")
		return
	if not guided.detail.contains("trade trail") or not guided.detail.contains("destination"):
		fail("Trail guidance is not readable")
		return
	var local:=Wayfinder.trail_guide({"p":origin+Vector3(40,0,20),"line":"Nearby clue"},frame,me)
	if local.get("trail",false) or local.p!=origin+Vector3(40,0,20):
		fail("Nearby adventure was incorrectly routed")
		return
	var hostile:=Wayfinder.trail_guide({"p":destination,"line":"Hunt","hostile":true},frame,me)
	if hostile.get("trail",false) or hostile.p!=destination:
		fail("Moving hostile was incorrectly routed")
		return
	print("PASS: long overland objective follows one authored trail turn, preserves final destination, leaves nearby and hostile goals exact")
	quit()
