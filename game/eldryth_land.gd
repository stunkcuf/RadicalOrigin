extends RefCounted
## Coordinates are meters in one north-up frame. A campaign scene can rebase
## its actors around the nearest story site without moving anything outdoors.
const Wild=preload("res://continent.gd")
const START=Vector3(121,0,-52)
const CENTER=Vector3(-48,0,0)
const EXTENT=Vector2(360,320)
const SITES=[Vector3(188,0,24),Vector3(145,0,-155),Vector3(0,0,-216),Vector3(-191,0,-172),Vector3(-303,0,46),Vector3(-123,0,198),Vector3(68,0,201)]
const NAMES=["Shattered Shores","Mystic Forest","Northern Relays","Dusk Wastes","Astral Vale","Island of Light","Sanctum Prime"]
const COLORS=[Color("#dfa967"),Color("#688840"),Color("#8abbbf"),Color("#90525d"),Color("#ac84c1"),Color("#bdb55a"),Color("#7086a1")]
const LEAVES=[Color("#6d9b62"),Color("#36a079"),Color("#87e7ff"),Color("#ec6754"),Color("#ecaae3"),Color("#edb932"),Color("#95eee1")]

static func nearest(p:Vector3,current:=-1)->int:
	var dist:=INF
	var best:=0
	p.y=0
	for i in range(SITES.size()):
		var d:=p.distance_to(SITES[i])-(8. if i==current else 0.)
		if d<dist:
			best=i
			dist=d
	return best

static func bound(p:Vector3)->Vector3:
	return Vector3(clampf(p.x,Wild.WEST+.6,Wild.EAST-.6),0,clampf(p.z,Wild.NORTH+.6,Wild.SOUTH-.6))

static func apron(p:Vector3)->float:
	return maxf(absf(p.x-CENTER.x)-144.,absf(p.z)-88.)

static func title(p:Vector3)->String:
	if Wild.edge(p)>0:
		var local:=Wild.River.name_at(p)
		return local if not local.is_empty() else Wild.NAMES[Wild.province(p)]
	if apron(p)>12.: return NAMES[nearest(p)]
	return "Starfall Coast" if p.x< -88 else "Windreach"

static func relief(p:Vector3,index:int)->float:
	var q:Vector3=p-SITES[index]
	var edge:=maxf(absf(q.x)-51.,absf(q.z)-58.)
	if edge<=0: return 0.
	var ridge:=sin(p.x*.036+cos(p.z*.046)*1.4)+cos(.061*p.z-.013*p.x)
	var h:=7.+5.5*ridge+1.7*sin(.121*p.z+.079*p.x)
	return smoothstep(0,29,edge)*maxf(.05,h)

static func bearing(p:Vector3,target:Vector3)->String:
	var d:=target-p
	var heading:String=["N","NE","E","SE","S","SW","W","NW"][posmod(roundi(atan2(d.x,-d.z)/(PI*.25)),8)]
	return "%s  %d m"%[heading,roundi(Vector2(d.x,d.z).length())]
