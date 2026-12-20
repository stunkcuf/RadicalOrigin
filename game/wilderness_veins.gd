extends RefCounted
## Local commission deposits with private harvest claims. Locations are deterministic; the
## authority alone grants materials/sets personal depletion. Only nearby eligible
## heroes get art updates, with no global resource pins.
const Land=preload("res://eldryth_land.gd")
const Camps=preload("res://frontier_camps.gd")
const Fixed=preload("res://trail_commissions.gd")
const GRID=88.
const RANGE=86.
const FEATURE=370171
const REST=1200
const MAX=9

static func cell(p:Vector3)->Vector2i: return Vector2i(floori(p.x/GRID),floori(p.z/GRID))

static func point(c:Vector2i)->Vector3:
	var salt:=posmod(c.x*234467+c.y*992779+1951,104729)
	return Vector3((c.x+.5)*GRID+float(salt%29-14),0,(c.y+.5)*GRID+float((salt/29)%29-14))

static func valid(c:Vector2i)->bool:
	var p:=point(c)
	if Land.Wild.Bridge.crossing(p,2.)>=0:return false
	if Land.Wild.edge(p)<55. or p.x<Land.Wild.WEST+5. or p.x>Land.Wild.EAST-5. or p.z<Land.Wild.NORTH+5. or p.z>Land.Wild.SOUTH-5.: return false
	if Land.Sites.nearby(p,100.)>=0 or Camps.nearby(p,52.)>=0 or Fixed.clear(p,16.): return false
	var h:=Land.Wild.height(p)
	if h<.7: return false
	for offset in [Vector3(2,0,0),Vector3(-2,0,0),Vector3(0,0,2),Vector3(0,0,-2)]:
		if absf(Land.Wild.height(p+offset)-h)>1.4: return false
	return true

static func at(p:Vector3)->Variant:
	var c:=cell(p)
	return c if p.distance_squared_to(point(c))<=Fixed.REACH*Fixed.REACH and valid(c) else null

static func nearby(p:Vector3)->Array:
	var c:=cell(p)
	var result:Array=[]
	for x in range(c.x-1,c.x+2):
		for y in range(c.y-1,c.y+2):
			var k:=Vector2i(x,y)
			if p.distance_squared_to(point(k))<=RANGE*RANGE and valid(k): result.append(k)
	return result

static func packet(hero:Dictionary,rest:Dictionary,tick:int)->PackedInt32Array:
	var result:=PackedInt32Array([FEATURE])
	if not Fixed.harvestable(hero): return result
	for c in nearby(hero.p):
		result.append_array(PackedInt32Array([c.x,c.y,int(int(rest.get(c,0))>tick)]))
	return result

static func read(packet_:PackedInt32Array)->Variant:
	if packet_.is_empty() or packet_[0]!=FEATURE or (packet_.size()-1)%3!=0 or packet_.size()>1+3*MAX: return null
	var result:Dictionary={}
	for i in range(1,packet_.size(),3):
		var c:=Vector2i(packet_[i],packet_[i+1])
		if abs(c.x)>400 or abs(c.y)>300 or packet_[i+2] not in [0,1] or result.has(c): return null
		result[c]=bool(packet_[i+2])
	return result

static func hint(p:Dictionary,near:Dictionary)->String:
	if not Fixed.harvestable(p): return ""
	var c:=cell(p.p)
	if not near.has(c) or p.p.distance_to(point(c))>Fixed.REACH: return ""
	return "Vein reforming • keep exploring" if near[c] else "E   Gather Lumenstone • %d/3"%p.ore
