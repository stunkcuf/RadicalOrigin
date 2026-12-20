extends SceneTree
const W=preload("res://realm_wayfinder.gd")
const S=W.Sim.Story

func _initialize():
	if not "--isolated-local-qa" in OS.get_cmdline_user_args() or not OS.get_environment("XDG_DATA_HOME").contains("route-test-"):
		push_error("Isolated route test required")
		quit(2)
		return
	var book:=S.EMPTY.duplicate()
	var frame:={"realm":true,"phase":"outpost","story":book,"towns":1}
	var a:Vector3=S.Land.SITES[0]
	var b:Vector3=S.Land.SITES[1]
	var goal:=W.story_route(frame,a)
	assert(goal.chapter==0 and goal.p==a+S.GUIDE)
	assert(W.story_route(frame,b,goal.chapter,goal.p).chapter==0)
	assert(W.story_route(frame,b).chapter==1) # explicit retrack
	book[0]=1 # previously discovered a memory before speaking to the guide
	assert(W.story_route(frame,a,0).p==a+S.GUIDE)
	book[0]=S.TALK
	goal=W.story_route(frame,a+S.SHARDS[0],0)
	assert(goal.p==a+S.SHARDS[0])
	var far:Vector3=a+S.SHARDS[1]
	assert(W.story_route(frame,far,0,goal.p).p==goal.p)
	assert(not W.precision(goal,far))
	assert(W.precision(goal,goal.p))
	book[0]|=1
	var next:=W.story_route(frame,far,0,goal.p)
	assert(next.p!=goal.p and next.p==far)
	book[0]=S.complete(0)|S.TALK
	assert(W.story_route(frame,far,0,next.p).p==a+S.GUIDE)
	book[0]|=S.CLAIM
	goal=W.story_route(frame,b,0,a+S.GUIDE)
	assert(goal.chapter==1 and goal.approximate and not W.precision(goal,a))
	var road:=W.trail_guide(goal,frame,{"p":a,"hp":100})
	assert(road.get("destination",road.p)==b)
	assert(not W.precision(road,a))
	assert(W.bearing_hint(Vector3.ZERO,Vector3(0,0,-2000))=="N • 2.0 km")
	assert(W.bearing_hint(Vector3.ZERO,Vector3(-20,0,0))=="W • 20 m")
	print("PASS: stable chosen chapter and clue, explicit retrack, authoritative credit advances, unknown clue and road are broad, cardinal distance")
	quit()
