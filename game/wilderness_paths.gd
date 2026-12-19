extends RefCounted
## Trade trails link settlements, camps and junctions, but never gate travel.
## These are original hand-authored routes, not a quest line.
const ROUTES=[
	[Vector2(188,24),Vector2(188,-15),Vector2(65,-160),Vector2(55,-212),Vector2(-46,-390),Vector2(-96,-491),Vector2(-96,-575),Vector2(-190,-586),Vector2(-85,-780),Vector2(84,-1014),Vector2(30,-1260),Vector2(-96,-1510)],
	[Vector2(-96,-1510),Vector2(-425,-1510),Vector2(-724,-1534),Vector2(-1010,-1600),Vector2(-1180,-1854),Vector2(-1380,-2135),Vector2(-1580,-2320),Vector2(-2180,-2690),Vector2(-2700,-2900),Vector2(-3550,-3240),Vector2(-3980,-3280)],
	[Vector2(-96,-1510),Vector2(315,-1820),Vector2(500,-2480),Vector2(770,-3040),Vector2(1000,-3800),Vector2(1290,-4680),Vector2(2100,-6190)],
	[Vector2(-3980,-3280),Vector2(-4560,-2110),Vector2(-5500,-1030),Vector2(-6220,310),Vector2(-6930,1940)],
	[Vector2(188,24),Vector2(188,67),Vector2(370,580),Vector2(78,1380),Vector2(-670,2290),Vector2(-1210,3570),Vector2(-1100,4590)],
	[Vector2(-1100,4590),Vector2(1200,3910),Vector2(4110,2320),Vector2(6230,770),Vector2(8340,-370),Vector2(10500,-1610)],
	[Vector2(2100,-6190),Vector2(4300,-5440),Vector2(6600,-4200),Vector2(8500,-3000),Vector2(10500,-1610)],
	# Local connectors and optional archaeological spurs. The old long
	# routes stay in place; these join the plaza and actual destinations.
	[Vector2(14,24),Vector2(26,24),Vector2(31,-31),Vector2(55,-92),Vector2(65,-160)],
	[Vector2(26,24),Vector2(82,17),Vector2(134,24),Vector2(188,24)],
	[Vector2(55,-212),Vector2(69,-224),Vector2(84,-238)],
	[Vector2(-46,-390),Vector2(-147,-410),Vector2(-221,-437),Vector2(-285,-446)],
	[Vector2(84,-1014),Vector2(111,-1039),Vector2(132,-1072)],
	# A second northbound route through open river country, joining the
	# two existing optional ruins instead of forcing the Bellstone road.
	[Vector2(84,-238),Vector2(190,-350),Vector2(305,-545),Vector2(400,-740),Vector2(400,-847),Vector2(400,-951),Vector2(300,-1000),Vector2(132,-1072)]
]
const WIDTH=5.
const TILE=128.
static var cells:Dictionary={}
static var indexed:=false

# Find the next useful turn on the connected trade-road graph. This is
# deliberately not a full GPS polyline: the player receives one physical
# trail decision at a time and can still leave the road to explore. Long
# objectives therefore respect bridges and settlements instead of drawing a
# straight compass line through rivers or empty country.
static func next_waypoint(origin:Vector3,target:Vector3,modern:=true)->Vector3:
	var start:=Vector2(origin.x,origin.z)
	var finish:=Vector2(target.x,target.z)
	if start.distance_to(finish)<180.: return target
	var links:Dictionary={}
	for route_index in range(ROUTES.size()):
		if not modern and route_index==ROUTES.size()-1: continue
		var route:Array=ROUTES[route_index]
		for j in range(route.size()-1):
			var a:Vector2=route[j]
			var b:Vector2=route[j+1]
			if not links.has(a): links[a]={}
			if not links.has(b): links[b]={}
			links[a][b]=a.distance_to(b)
			links[b][a]=a.distance_to(b)
	if links.is_empty(): return target
	var first:Vector2=links.keys()[0]
	var last:=first
	for point:Vector2 in links:
		if start.distance_squared_to(point)<start.distance_squared_to(first): first=point
		if finish.distance_squared_to(point)<finish.distance_squared_to(last): last=point
	# A destination far away from every authored trail should remain a free
	# cross-country objective. A lost traveler can be farther from a road: the
	# first breadcrumb then becomes the nearest safe return to the network.
	if finish.distance_to(last)>150.: return target
	var distance:Dictionary={first:0.}
	var previous:Dictionary={}
	var open:Array=[first]
	while not open.is_empty():
		var current:Vector2=open[0]
		for point:Vector2 in open:
			if float(distance.get(point,INF))<float(distance.get(current,INF)): current=point
		open.erase(current)
		if current==last: break
		for neighbor:Vector2 in links[current]:
			var score:float=float(distance[current])+float(links[current][neighbor])
			if score>=float(distance.get(neighbor,INF)): continue
			distance[neighbor]=score
			previous[neighbor]=current
			if not open.has(neighbor): open.append(neighbor)
	if last!=first and not previous.has(last): return target
	var path:Array=[last]
	while path[0]!=first:
		path.push_front(previous[path[0]])
	# Skip a junction already underfoot so the compass always asks for forward
	# motion. Farther turns remain unknown until the traveler reaches this one.
	for point:Vector2 in path:
		if start.distance_to(point)>24.:
			return Vector3(point.x,0,point.y)
	return target

static func index():
	if indexed: return
	indexed=true
	for route_index in ROUTES.size():
		var route:Array=ROUTES[route_index]
		for j in range(route.size()-1):
			var a:Vector2=route[j]
			var b:Vector2=route[j+1]
			var steps:=maxi(1,ceili(a.distance_to(b)/64.))
			var segment:=[a,b,route_index]
			for n in range(steps+1):
				var p:=a.lerp(b,float(n)/steps)
				var key:=Vector2i(floori(p.x/TILE),floori(p.y/TILE))
				for x in range(key.x-1,key.x+2):
					for y in range(key.y-1,key.y+2):
						var cell:=Vector2i(x,y)
						if not cells.has(cell): cells[cell]=[]
						if not cells[cell].has(segment): cells[cell].append(segment)

static func nearest(p:Vector3,limit:=18.,modern:=true)->float:
	var at:=Vector2(p.x,p.z)
	var best:=limit*limit
	index()
	var key:=Vector2i(floori(at.x/TILE),floori(at.y/TILE))
	for segment in cells.get(key,[]):
		if not modern and segment[2]==ROUTES.size()-1: continue
		var a:Vector2=segment[0]
		var b:Vector2=segment[1]
		if at.x<minf(a.x,b.x)-limit or at.x>maxf(a.x,b.x)+limit or at.y<minf(a.y,b.y)-limit or at.y>maxf(a.y,b.y)+limit: continue
		var closest:=Geometry2D.get_closest_point_to_segment(at,a,b)
		best=minf(best,at.distance_squared_to(closest))
	return sqrt(best)

static func nearby(p:Vector3,radius:float,modern:=true)->Array:
	var origin:=Vector2(p.x,p.z)
	var result:Array=[]
	for route_index in ROUTES.size():
		if not modern and route_index==ROUTES.size()-1: continue
		var route:Array=ROUTES[route_index]
		for j in range(route.size()-1):
			var a:Vector2=route[j]
			var b:Vector2=route[j+1]
			var v:=b-a
			var unit:=v.normalized()
			var along:=(origin-a).dot(unit)
			var projected:=a+unit*along
			var remaining:=radius*radius-origin.distance_squared_to(projected)
			if remaining<=0.: continue
			# Sample just the visible segment, not the far endpoint.
			var half:=sqrt(remaining)
			var from:=maxf(0.,along-half)
			var to:=minf(v.length(),along+half)
			if to<=from: continue
			var start:=a+unit*from
			var end:=a+unit*to
			result.append([Vector3(start.x,0,start.y),Vector3(end.x,0,end.y)])
	return result
