extends SceneTree
const W=preload("res://realm_wayfinder.gd")
const S=W.Sim
var checks:=0
var failures:=0
func _initialize():run.call_deferred()
func check(ok:bool,label:String):
	checks+=1
	if not ok:failures+=1;push_error(label)
func traverse(a:Vector3,b:Vector3,label:String,expect_block:=true):
	var sim:=S.new()
	sim.phase="outpost"
	if expect_block:check(not W.walkable_segment(a,b),label+" direct blocked")
	var p:=a
	var turns:=0
	var max_us:=0
	var max_nodes:=0
	var travelled:=0.
	for i in 48:
		if p.distance_to(b)<=S.USE_REACH:break
		var t:=Time.get_ticks_usec()
		var waypoint:=W.local_turn(p,b)
		max_us=maxi(max_us,Time.get_ticks_usec()-t)
		max_nodes=maxi(max_nodes,W.guide_expanded)
		if waypoint.is_finite():turns+=1
		else:
			var gap:=p.distance_to(b)
			waypoint=p.lerp(b,minf(1.,W.GUIDE_LOOK/gap))
		check(W.walkable_segment(p,waypoint),label+" turn clear "+str(i))
		var steps:=maxi(1,ceili(p.distance_to(waypoint)/.35))
		var old:=p
		for j in range(1,steps+1):
			var dest:=p.lerp(waypoint,float(j)/steps)
			var actual:=sim.walk(old,dest-old)
			check(actual.distance_squared_to(dest)<.0001,label+" actual authority step "+str(j))
			travelled+=old.distance_to(actual)
			old=actual
		if old.distance_to(p)<.01:break
		p=old
	check(p.distance_to(b)<=S.USE_REACH,label+" arrived "+str(p)+" -> "+str(b))
	if expect_block:check(turns>0,label+" detour required")
	check(max_nodes<=W.GUIDE_LIMIT,label+" bounded")
	print(label," travelled=",snappedf(travelled,.1)," turns=",turns," max_search_nodes=",max_nodes," max_search_ms=",float(max_us)/1000.," final=",p)
func run():
	var points:Array=S.Land.Sites.POINTS
	for i in points.size():
		var site:Vector3=points[i]
		traverse(site+Vector3(-40,0,39),site+Vector3(40,0,39),"Town "+str(i))
		traverse(site+Vector3(40,0,46),site+Vector3(-40,0,46),"Reverse town "+str(i))
	# Waystation pillars, Ashglass walls and the Capital geometry.
	traverse(Vector3(-17,0,8),Vector3(-7,0,8),"Waystation west pillar")
	traverse(Vector3(12,0,14),Vector3(12,0,2),"Waystation east pillar")
	traverse(S.VERGE+Vector3(-28,0,0),S.VERGE+Vector3(28,0,0),"Verge exterior")
	var capital:Vector3=S.Land.Wild.Capital.CENTER
	traverse(capital+Vector3(-18,0,5),capital+Vector3(18,0,5),"Capital promenade")
	var p:=Vector3(-17,0,8);var goal:=W.dest(Vector3(-7,0,8),"Return")
	goal.detail="Existing objective detail"
	var s:={"phase":"outpost"};var me:={"p":p,"hp":100}
	var captured:=W.collision_guide(goal,s,me)
	check(captured.get("detour",false) and captured.destination==goal.p and captured.detail.contains(goal.detail),"guidance preserves destination/detail")
	check(not goal.has("detour") and goal.p==Vector3(-7,0,8),"source immutable")
	check(W.collision_guide(goal,s,me)==captured,"cache stable on same snapshot")
	check(W.collision_guide(goal,{"phase":"wilds"},me)==goal,"no dungeon alteration")
	check(W.collision_guide(goal,s,{"p":p,"hp":0})==goal,"no downed route")
	for key in ["hostile","dynamic"]:
		var g:=goal.duplicate();g[key]=true
		check(W.collision_guide(g,s,me)==g,"unchanged "+key)
	var fog:=goal.duplicate();fog.approximate=true
	var f:=W.collision_guide(fog,s,me)
	check(f.get("approximate",false) and not W.precision(f,p),"no fog precision ring")
	check(W.collision_guide(goal,s,{"p":goal.p,"hp":100})==goal,"exact interaction preserved")
	check(W.local_turn(Vector3(0,0,0),Vector3(0,0,45))==Vector3.INF,"open road unchanged")
	print("ROUTE QA checks=",checks," failures=",failures)
	quit(0 if failures==0 else 1)
