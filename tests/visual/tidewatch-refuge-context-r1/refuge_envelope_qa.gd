extends SceneTree
# Source-only design envelopes. No candidate mounts or live IO.
const Reach=preload("res://reach_art.gd")
const Sim=preload("res://trial_sim.gd")
const Sites=preload("res://settlement_sites.gd")
const Tide=preload("res://tidewatch_sites.gd")
const Contracts=preload("res://field_contracts.gd")
const Waymarks=preload("res://trail_waymarks.gd")
const Land=Sim.Land
const DIRS=[Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]
var checks:=0
var failures:Array=[]
var circles:Array[Vector3]=Sites.tidewatch_obstacles()
func ck(ok:bool,label:String)->void:
	checks+=1
	if not ok and failures.size()<100:failures.append(label)
func xyz(v:Vector3)->Array:return [v.x,v.y,v.z]
func q(p:Vector3)->Vector2:return Vector2(p.x-Tide.SITE.x,p.z-Tide.SITE.z)
func p2(k:Vector2i)->Vector3:return Vector3(k.x,0,k.y)
func clear(p:Vector3,r:float)->bool:return Tide.local_segment(q(p),q(p),r,circles,false)
func walk(a:Vector3,b:Vector3,r:float)->bool:return Sim.static_walk(a,b-a,"outpost",r).is_equal_approx(b)
func gap(p:Vector3,points:Array)->float:
	var best:=9999.
	for a:Vector3 in points:best=minf(best,p.distance_to(a))
	return best
func resource_gap(p:Vector3,kind:Script)->float:
	var at:Vector2i=kind.cell(p)
	var best:=9999.
	for i in range(-1,2):
		for j in range(-1,2):
			var cell:=at+Vector2i(i,j)
			if kind.valid(cell):best=minf(best,p.distance_to(kind.point(cell)))
	return best
func flood(r:float,rect:=Rect2())->Dictionary:
	var start:=Vector2i(188,24)
	var seen:Dictionary={start:0}
	var queue:Array[Vector2i]=[start]
	var head:=0
	var edges:=0
	while head<queue.size():
		var k:=queue[head];head+=1
		for d:Vector2i in DIRS:
			var to:=k+d
			if to.x<145 or to.x>245 or to.y<14 or to.y>90 or seen.has(to):continue
			var a:=p2(k);var b:=p2(to)
			if not clear(b,r):continue
			if not rect.has_area() or Tide.swept_clear(Vector2(a.x,a.z),Vector2(b.x,b.z),rect,r,false):
				edges+=1
				if walk(a,b,r):
					seen[to]=seen[k]+1
					queue.append(to)
	return {"seen":seen,"edges":edges}
func near_grid(seen:Dictionary,p:Vector3,reach:float)->int:
	var best:=99999
	for k:Vector2i in seen:
		if p2(k).distance_to(p)<=reach:best=mini(best,seen[k])
	return -1 if best==99999 else best
func _initialize()->void:
	if "--isolated-refuge-envelope" not in OS.get_cmdline_user_args():quit(2);return
	call_deferred("run")
func run()->void:
	var out:Dictionary={"status":"ISOLATED_SOURCE_ONLY_NO_ART_MOUNT", "town":xyz(Tide.SITE),"current_collision_rects":[],"protected_points":{},"pads":[],"horizon":[],"path_graph":[]}
	var targets:Dictionary={"entrance":Tide.SITE,"rest":Tide.SITE+Sites.REST,"story_guide":Tide.SITE+Sim.Story.GUIDE,"contract_giver":Tide.SITE+Contracts.GIVER_POS,"bench":Tide.SITE+Vector3(Tide.BENCH.x,0,Tide.BENCH.z),"escort_start":Tide.SITE+Contracts.sites(0)[0].p,"signal_tower":Tide.SITE+Vector3(-11.5,0,31),"west_inner_trade_front":Vector3(176,0,63),"east_inner_trade_front":Vector3(200,0,63),"west_outer_trade_front":Vector3(165,0,57),"east_outer_trade_front":Vector3(211,0,57)}
	var protected:Array=[]
	for key in targets:
		out.protected_points[key]=xyz(targets[key])
		protected.append(targets[key])
	for a in Sim.Story.SHARDS+Sim.Story.HOMES:protected.append(Tide.SITE+a)
	var foes:Array=Sim.WildEncounters.HOMES+Sim.WildEncounters.PATROL_HOMES+Sim.Champions.HOMES+Sim.HUNTS+Sim.PASSES
	# Ground-level geometry must stay within existing authority overlap, not the
	# entire pretty roof outline. Existing source boxes are already blocked.
	for i in Tide.BOXES.size():
		var box:Rect2=Tide.BOXES[i]
		var core:=box.grow(-.25)
		var samples:=0
		for ix in range(ceili(core.position.x*4),floori(core.end.x*4)+1):
			for iz in range(ceili(core.position.y*4),floori(core.end.y*4)+1):
				var pos:=Tide.SITE+Vector3(ix*.25,0,iz*.25)
				ck(not clear(pos,.01),"existing core collision %s"%pos)
				ck(not Sites.tidewatch_line_clear(pos,pos),"existing core line %s"%pos)
				ck(absf(Reach.cover_height(pos))<.001,"core flat %s"%pos)
				samples+=1
		out.current_collision_rects.append({"index":i,"world_min":[core.position.x+Tide.SITE.x,core.position.y+Tide.SITE.z],"world_max":[core.end.x+Tide.SITE.x,core.end.y+Tide.SITE.z],"samples":samples})
	# All ground stays open: no new tables, walls, stalls, or blocked paths in
	# these tested pads. This is a placement reservation, not an art approval.
	for center in [Vector3(176,0,63),Vector3(200,0,63),Vector3(165,0,57),Vector3(211,0,57),Vector3(188,0,62),Vector3(188,0,74)]:
		var bad:=0;var bad_wide:=0;var count:=0;var min_y:=9999.;var max_y:=-9999.
		for ix in range(-8,9):
			for iz in range(-8,9):
				var pos:Vector3=center+Vector3(ix*.25,0,iz*.25)
				count+=1
				if not clear(pos,.55):bad+=1
				if not clear(pos,1.1):bad_wide+=1
				var y:=Reach.cover_height(pos);min_y=minf(min_y,y);max_y=maxf(max_y,y)
		out.pads.append({"center":xyz(center),"size_xz":[4,4],"samples":count,"blocked_player":bad,"blocked_wide":bad_wide,"terrain_min":min_y,"terrain_max":max_y,"nearest_protected_nonself":gap(center,protected.filter(func(a):return a!=center))})
	# Exact existing horizon root (237,0,26) has NO gameplay obstacle.
	# Probe proposed *test-only* grounded support rectangles, without altering
	# current Sim. They must not be mistaken for existing collision or art.
	var horizon:=Tide.SITE+Vector3(49,0,2)
	for half in [1.,2.,3.]:
		var rect:=Rect2(Vector2(horizon.x-half,horizon.z-half),Vector2(half*2,half*2))
		var mins:Dictionary={"road":9999.,"protected":9999.,"foe":9999.,"herb":9999.,"vein":9999.}
		var max_y:=-9999.;var min_y:=9999.;var currently_clear:=0;var reserved:=0;var samples:=0
		for ix in range(-int(half*4),int(half*4)+1):
			for iz in range(-int(half*4),int(half*4)+1):
				var p:=horizon+Vector3(ix*.25,0,iz*.25)
				samples+=1
				if clear(p,.55):currently_clear+=1
				var y:=Reach.cover_height(p);min_y=minf(min_y,y);max_y=maxf(max_y,y)
				var road:=minf(Land.Wild.Trails.nearest(p,80.,true),Land.Wild.Trails.nearest(p,80.,false))
				for pair in [["road",road],["protected",gap(p,protected)],["foe",gap(p,foes)],["herb",resource_gap(p,Sim.Herbs)],["vein",resource_gap(p,Sim.Veins)]]:mins[pair[0]]=minf(mins[pair[0]],pair[1])
				if Sim.Camps.nearby(p,22.)>=0 or Sim.FieldJobs.clear(p,7.) or Waymarks.clear(p,18.,true) or Waymarks.clear(p,18.,false) or Sim.Landmarks.nearby(p,8.)>=0 or Land.Wild.Capital.clearing(p) or Land.Wild.Bridge.crossing(p)>=0:reserved+=1
		var crossing:=0;var rejected:=0;var escapes:=0
		for i in 8:
			var dir:=Vector3(cos(i*TAU/8),0,sin(i*TAU/8))
			var a:Vector3=horizon+dir*(half*1.42+2.)
			var b:Vector3=horizon-dir*(half*1.42+2.)
			if walk(a,b,.55):crossing+=1
			if not Tide.swept_clear(Vector2(a.x,a.z),Vector2(b.x,b.z),rect,.55,false):rejected+=1
			var start:Vector3=horizon+dir*(half-.1)
			var end:Vector3=start+dir*.5
			if Tide.swept_clear(Vector2(start.x,start.z),Vector2(end.x,end.z),rect,.55,true):escapes+=1
		ck(crossing==8,"current unblocked horizon crossing")
		ck(rejected==8,"hypothetical support collision crossing")
		out.horizon.append({"half_size":half,"center":xyz(horizon),"current_passable_samples":currently_clear,"samples":samples,"terrain":[min_y,max_y],"min_clearance":mins,"reserved_samples":reserved,"current_crossing_8":crossing,"test_only_rejected_crossing_8":rejected,"diagonal_or_cardinal_escape":escapes})
	for radius in [.55,1.1]:
		var base:=flood(radius)
		var seen:Dictionary=base.seen
		var target_result:Dictionary={}
		for key in targets:
			var reach:=3.5 if key in ["story_guide","contract_giver","signal_tower","bench"] else 2.
			target_result[key]=near_grid(seen,targets[key],reach)
			ck(target_result[key]>=0,"base reachable "+key+" "+str(radius))
		var changes:Array=[]
		for half in [1.,2.,3.]:
			var test:=flood(radius,Rect2(237.-half,26.-half,half*2,half*2))
			var results:Dictionary={}
			for key in targets:
				var reach:=3.5 if key in ["story_guide","contract_giver","signal_tower","bench"] else 2.
				results[key]=near_grid(test.seen,targets[key],reach)
				ck(results[key]==target_result[key],"hypothetical support route parity "+key+" "+str(radius))
			changes.append({"half_size":half,"reachable_cells":test.seen.size(),"removed_cells":seen.size()-test.seen.size(),"target_steps":results})
		out.path_graph.append({"radius":radius,"baseline_reachable_cells":seen.size(),"edges_tested":base.edges,"target_steps":target_result,"hypothetical_support":changes})
	out.checks=checks;out.failures=failures
	var f:=FileAccess.open(OS.get_cmdline_user_args()[-1],FileAccess.WRITE)
	f.store_string(JSON.stringify(out,"\t"));f.close()
	print("refuge envelope source QA ",checks," checks; failures ",failures.size())
	quit(0 if failures.is_empty() else 1)
