extends RefCounted
## Coordinates are meters in one north-up frame. A campaign scene can rebase
## its actors around the nearest story site without moving anything outdoors.
const Wild=preload("res://continent.gd")
const START=Vector3(121,0,-52)
const CENTER=Vector3(-48,0,0)
const EXTENT=Vector2(360,320)
const Sites=preload("res://settlement_sites.gd")
const SITES=Sites.POINTS
const NAMES=["Shattered Shores","Mystic Forest","Northern Relays","Dusk Wastes","Astral Vale","Island of Light","Sanctum Prime"]
const COLORS=Sites.TINT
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

static func title(p:Vector3,modern:=true)->String:
	var i:=Sites.nearby(p)
	if i>=0: return NAMES[i]
	if Wild.edge(p)>0:
		var local:=Wild.Bridge.name_at(p,modern)
		if local.is_empty():local=Wild.River.name_at(p)
		return local if not local.is_empty() else Wild.NAMES[Wild.province(p)]
	if apron(p)>12.: return "Sunvale Plains"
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

# Give a clue without naming unseen settlements or putting them on the chart.
# The first line is useful even on a save far outside the settled country.
static func trail_hint(p:Vector3,seen:int)->String:
	var best:=INF
	var target:=-1
	for i in range(SITES.size()):
		var d:=Vector2(SITES[i].x-p.x,SITES[i].z-p.z).length()
		if d<=Sites.RADIUS: return ""
		if d>=best: continue
		if (seen&(1<<i))!=0: continue
		best=d
		target=i
	if target<0 or best>8000.: return "Waystation  •  "+bearing(p,Vector3.ZERO)
	var heading:=bearing(p,SITES[target]).get_slice(" ",0)
	return ("Lanterns  •  " if best<430. else "Faint signal  •  ")+heading

static func visits(visited:Array)->int:
	var bits:=0
	for i in visited: bits|=1<<int(i)
	return bits
