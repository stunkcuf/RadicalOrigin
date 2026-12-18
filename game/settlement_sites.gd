extends RefCounted
## Stable story IDs, independent of terrain tiles and discovery order.
const OLD=[Vector3(188,0,24),Vector3(145,0,-155),Vector3(0,0,-216),Vector3(-191,0,-172),Vector3(-303,0,46),Vector3(-123,0,198),Vector3(68,0,201)]
const POINTS=[Vector3(188,0,24),Vector3(-96,0,-1550),Vector3(2100,0,-6230),Vector3(-3980,0,-3320),Vector3(-6930,0,1900),Vector3(-1100,0,4550),Vector3(10500,0,-1650)]
const TINT=[Color("#dfa967"),Color("#688840"),Color("#8abbbf"),Color("#90525d"),Color("#ac84c1"),Color("#bdb55a"),Color("#7086a1")]
const RADIUS=96.
const REST=Vector3(0,0,43)

static func nearby(p:Vector3,radius:=RADIUS)->int:
	for i in range(POINTS.size()):
		var dx:float=p.x-POINTS[i].x
		if absf(dx)>radius: continue
		var dz:float=p.z-POINTS[i].z
		if dx*dx+dz*dz<=radius*radius: return i
	return -1

static func clearing(p:Vector3)->float:
	var i:=nearby(p,164.)
	if i<=0: return 0.
	var q:Vector3=p-POINTS[i]
	return 1.-smoothstep(0.,46.,maxf(absf(q.x)-55.,absf(q.z)-64.))

static func hearth(p:Vector3)->bool:
	var i:=nearby(p)
	return i>=0 and p.distance_squared_to(POINTS[i]+REST)<=16.
