extends SceneTree
const S=preload("res://trial_sim.gd")
const W=preload("res://realm_wayfinder.gd")
const T=preload("res://wilderness_paths.gd")
func _initialize():
	var from:Vector3=S.Land.SITES[2]+S.Story.GUIDE
	var target:Vector3=S.Land.SITES[3]+S.Story.GUIDE
	var p:=from
	var prev:=p
	for n in range(40000):
		if p.distance_to(target)<2.:
			print("ARRIVE ",n," ",p);quit();return
		var g:=W.trail_guide(W.dest(target,"route"),{"phase":"outpost"},{"p":p,"hp":100})
		var goal:=W.collision_guide(g,{"phase":"outpost"},{"p":p,"hp":100})
		var d:Vector3=goal.p-p
		p=S.static_walk(p,d.normalized()*minf(.65,d.length()),"outpost")
		if n%1000==0 or (n%100==0 and p.distance_to(prev)<2.):
			print(n," p=",p," turn=",g.p," local=",goal.p," gap=",p.distance_to(target)," seg clear=",W.walkable_segment(p,g.p));prev=p
	print("FAIL ",p)
	quit(1)
