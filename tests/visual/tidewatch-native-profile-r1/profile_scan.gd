extends SceneTree
const Reach=preload("res://reach_art.gd")
const Trace=preload("res://reach_rib_trace.gd")
const Cover=preload("res://ground_cover.gd")
const Sim=preload("res://trial_sim.gd")
const Land=Sim.Land
const Contracts=preload("res://field_contracts.gd")
const Waymarks=preload("res://trail_waymarks.gd")
func vec(p:Vector3)->Array:
	return [p.x,p.y,p.z]
func seg(p:Vector3,a:Vector3,b:Vector3)->float:
	return Vector2(p.x,p.z).distance_to(Geometry2D.get_closest_point_to_segment(Vector2(p.x,p.z),Vector2(a.x,a.z),Vector2(b.x,b.z)))
func gap(p:Vector3, points:Array)->float:
	var v:=9999.
	for a:Vector3 in points:v=minf(v,p.distance_to(a))
	return v
func resource_gap(p:Vector3,kind:Script)->float:
	var at:Vector2i=kind.cell(p)
	var best:=9999.
	for i in range(-1,2):
		for j in range(-1,2):
			best=minf(best,p.distance_to(kind.point(at+Vector2i(i,j))))
	return best
func _initialize()->void:
	if "--isolated-local-qa" not in OS.get_cmdline_user_args():
		quit(2);return
	call_deferred("run")
func run()->void:
	var town:Vector3=Land.SITES[0]
	var quests:Array=[town+Sim.Story.GUIDE,town+Land.Sites.REST,town+Contracts.GIVER_POS]
	for a in Sim.Story.SHARDS+Sim.Story.HOMES:quests.append(town+a)
	for a in Contracts.sites(0):quests.append(town+a.p)
	var foes:Array=Sim.WildEncounters.HOMES+Sim.WildEncounters.PATROL_HOMES+Sim.Champions.HOMES+Sim.HUNTS+Sim.PASSES
	var trace:Dictionary=Trace.vegetation()
	var scatter:Array=[]
	for k in range(4):
		for e in trace.batch[k]:
			var p:Vector3=e[0]
			if p.x<25 or p.x>262 or p.z< -66 or p.z>106:continue
			if k<2 and trace.plan.skip[k].has(p):continue
			var s:Vector3=e[1]
			scatter.append([k,vec(p),vec(s)])
	var roots:Array=[]
	for item in trace.plan.roots:
		var p:Vector3=item.root
		var r:=0.
		for m in trace.plan.kit[item.variant]:
			for surface in range(m.get_surface_count()):
				for v:Vector3 in m.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]:
					r=maxf(r,Vector2(v.x,v.z).length())
		roots.append([vec(p),(r+.16)*item.scale,item.variant])
	var cover_rows:Array=[]
	for modern in [true,false]:
		var sample:=func(p):return Reach.cover_height(p,modern)
		for i in range(1,12):
			for j in range(-3,6):
				var key:=Vector2i(i,j)
				var places:=Cover.sites(key,sample,modern)
				for site in Cover.east_shoulder(key,sample,modern):
					if places.all(func(old):return (site[0] as Vector3).distance_squared_to(old[0])>=.64):places.append(site)
				places.append_array(Cover.turn_sites(key,sample,modern))
				for site in places:cover_rows.append([modern,vec(site[0]),site[1],site[2]])
	var results:Array=[]
	for x in range(32,257):
		for z in range(-56,99):
			var p:=Vector3(x,0,z)
			var road:=minf(Land.Wild.Trails.nearest(p,80.,true),Land.Wild.Trails.nearest(p,80.,false))
			var arrival:=seg(p,Land.START,town)
			var q:=gap(p,quests)
			var enemy:=gap(p,foes)
			var y:=Reach.cover_height(p)-.045
			var yp:=Reach.cover_height(p,false)-.045
			var nonreserved:=Sim.Camps.nearby(p,22.)<0 and not Sim.FieldJobs.clear(p,7.) and not Waymarks.clear(p,18.,true) and not Waymarks.clear(p,18.,false) and Sim.Landmarks.nearby(p,8.)<0 and not Land.Wild.Capital.clearing(p) and Land.Wild.Bridge.crossing(p)<0
			var herb:=resource_gap(p,Sim.Herbs)
			var vein:=resource_gap(p,Sim.Veins)
			var escort:=seg(p,town+Contracts.GIVER_POS,town+Contracts.sites(0)[0].p)
			var normal:=Vector3(Reach.cover_height(p-Vector3.RIGHT)-Reach.cover_height(p+Vector3.RIGHT),2.,Reach.cover_height(p-Vector3.BACK)-Reach.cover_height(p+Vector3.BACK)).normalized()
			var slope:=rad_to_deg(acos(normal.y))
			results.append([x,z,y,slope,road,arrival,q,enemy,herb,vein,escort,p.distance_to(town),p.distance_to(Land.START),absf(y-yp),nonreserved])
	var out:=FileAccess.open("user://broad_profile_scan.json",FileAccess.WRITE)
	out.store_string(JSON.stringify({"source":"3255 + exact combined HOLD source; isolated diagnostic, not rendering","scan":results,"macro":roots,"scatter":scatter,"cover":cover_rows,"quests":quests.map(vec),"foes":foes.map(vec)}))
	out.close()
	print("PROFILE_SCAN ",results.size()," usable centers before envelope, macro ",roots.size()," retained scatter ",scatter.size()," cover rows ",cover_rows.size()," output ",ProjectSettings.globalize_path("user://broad_profile_scan.json"))
	quit()
