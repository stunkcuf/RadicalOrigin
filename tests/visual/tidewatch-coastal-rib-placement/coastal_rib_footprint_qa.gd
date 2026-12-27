extends SceneTree
const Reach=preload("res://reach_art.gd")
const Sim=preload("res://trial_sim.gd")
const Land=Sim.Land
const Contracts=preload("res://field_contracts.gd")
const Waymarks=preload("res://trail_waymarks.gd")
# Disk is entire allowable footprint incl. silhouette overhang, not merely root.
const SITES=[[118,32,1.5],[119,4,1.7],[67,6,1.0]]
var checks:=0
var errors:Array=[]
func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:errors.append(label)
func v(p:Vector3)->Array:return [p.x,p.y,p.z]
func seg(p:Vector3,a:Vector3,b:Vector3)->float:
	return Vector2(p.x,p.z).distance_to(Geometry2D.get_closest_point_to_segment(Vector2(p.x,p.z),Vector2(a.x,a.z),Vector2(b.x,b.z)))
func gap(p:Vector3, points:Array)->float:
	var best:=9999.
	for a:Vector3 in points:best=minf(best,p.distance_to(a))
	return best
func resource_gap(p:Vector3,kind:Script)->float:
	var at:Vector2i=kind.cell(p)
	var best:=9999.
	for i in range(-1,2):
		for j in range(-1,2):
			# Conservatively exclude inactive points too.
			best=minf(best,p.distance_to(kind.point(at+Vector2i(i,j))))
	return best
func _initialize()->void:
	if "--isolated-local-qa" not in OS.get_cmdline_user_args():quit(2);return
	call_deferred("run")
func run()->void:
	var town:Vector3=Land.SITES[0]
	var quests:Array=[town+Sim.Story.GUIDE,town+Land.Sites.REST,town+Contracts.GIVER_POS]
	for a in Sim.Story.SHARDS+Sim.Story.HOMES:quests.append(town+a)
	for a in Contracts.sites(0):quests.append(town+a.p)
	var foes:Array=Sim.WildEncounters.HOMES+Sim.WildEncounters.PATROL_HOMES+Sim.Champions.HOMES+Sim.HUNTS+Sim.PASSES
	var results:Array=[]
	for site in SITES:
		var root:=Vector3(site[0],0,site[1])
		var radius:float=site[2]
		var points:Array[Vector3]=[root]
		var rings:=ceili(radius/.2)
		for ring in range(1,rings+1):
			var r:=radius*ring/rings
			var sides:=maxi(16,ceili(TAU*r/.2))
			for i in range(sides):
				var angle:=TAU*i/sides
				points.append(root+Vector3(cos(angle)*r,0,sin(angle)*r))
		var mins:Dictionary={"road":INF,"arrival":INF,"quest_anchor":INF,"hunt_pass_foe":INF,"herbs":INF,"veins":INF,"town_center":INF,"escort_corridor":INF,"start":INF,"height":INF}
		var ymax:=-INF
		var mode_error:=0.
		for p in points:
			var road:=minf(Land.Wild.Trails.nearest(p,80.,true),Land.Wild.Trails.nearest(p,80.,false))
			var arrival:=seg(p,Land.START,town)
			var quest:=gap(p,quests)
			var foe:=gap(p,foes)
			var herb:=resource_gap(p,Sim.Herbs)
			var vein:=resource_gap(p,Sim.Veins)
			var escort:=seg(p,town+Contracts.GIVER_POS,town+Contracts.sites(0)[0].p)
			var height:=Reach.cover_height(p)-.045
			mode_error=maxf(mode_error,absf(height-(Reach.cover_height(p,false)-.045)))
			for a in [["road",road],["arrival",arrival],["quest_anchor",quest],["hunt_pass_foe",foe],["herbs",herb],["veins",vein],["town_center",p.distance_to(town)],["escort_corridor",escort],["start",p.distance_to(Land.START)],["height",height]]:
				mins[a[0]]=minf(mins[a[0]],a[1])
			ymax=maxf(ymax,height)
			check(road>=8.25 and arrival>=10 and quest>=12 and foe>=12 and herb>=4.5 and vein>=5 and escort>=8 and p.distance_to(town)>=48 and p.distance_to(Land.START)>=14 and height>=.35,"clearance "+str(p))
			check(Sim.Camps.nearby(p,22.)<0 and not Sim.FieldJobs.clear(p,7.) and not Waymarks.clear(p,18.,true) and not Waymarks.clear(p,18.,false) and Sim.Landmarks.nearby(p,8.)<0 and not Land.Wild.Capital.clearing(p) and Land.Wild.Bridge.crossing(p)<0,"reserved "+str(p))
		var sweeps:=0
		for i in range(8):
			var direction:=Vector3(cos(i*TAU/8),0,sin(i*TAU/8))
			var from:=root-direction*(radius+.8)
			var to:=root+direction*(radius+.8)
			var dest:=Sim.static_walk(from,to-from,"outpost",.55)
			check(dest.distance_to(to)<.001,"authoritative walk "+str(site)+" "+str(i))
			if dest.distance_to(to)<.001:sweeps+=1
		check(mode_error<.015,"crossing mode height")
		# Terrain anchors provide actual surface heights for Art's own mesh authoring.
		var anchors:Array=[]
		for i in range(16):
			var angle:=TAU*i/16
			var p:=root+Vector3(cos(angle)*radius,0,sin(angle)*radius)
			anchors.append([p.x,Reach.cover_height(p)-.045,p.z])
		results.append({"center":v(root+Vector3.UP*(Reach.cover_height(root)-.045)),"radius_m":radius,"samples":points.size(),"min_clearance_m":mins,"max_height_m":ymax,"crossing_mode_height_delta_m":mode_error,"baseline_walk_through_sweeps":sweeps,"rim_anchors":anchors})
	var data:= {"checks":checks,"errors":errors,"sites":results,"status":"PLACEMENT WIP ONLY: baseline walk-through allowed, not collision approval"}
	var out:=FileAccess.open("user://coastal_rib_footprint_qa.json",FileAccess.WRITE)
	out.store_string(JSON.stringify(data));out.close()
	print("RIB_FOOTPRINT ",checks-errors.size(),"/",checks," errors ",errors.size()," ",JSON.stringify(results.map(func(a):return [a.center,a.radius_m,a.min_clearance_m,a.baseline_walk_through_sweeps])))
	if not errors.is_empty():print(errors.slice(0,10))
	quit(0 if errors.is_empty() else 1)
