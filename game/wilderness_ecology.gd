extends RefCounted
## Deterministic, locally evaluated habitats. The continent is 48 x 36 km;
## don't allocate tens of thousands of enemies just to make it inhabited.
## Only the server owns active foes, damage, respawn and contributor rewards.
const Land=preload("res://eldryth_land.gd")
const Named=preload("res://wild_encounters.gd")
const Camps=preload("res://frontier_camps.gd")
const GRID=104.
const SPAWN=69.
const DESPAWN=88.
const LEASH=24.
const AGGRO=9.
const REST=2400
const CAP=24
const REFRESH=10

static func cell(p:Vector3)->Vector2i:
	return Vector2i(floori(p.x/GRID),floori(p.z/GRID))

static func seed_for(k:Vector2i)->int:
	return posmod(k.x*73856093 ^ k.y*19349663 ^ 41729,2147483647)

static func home(k:Vector2i)->Vector3:
	var salt:=seed_for(k)
	return Vector3((k.x+.5)*GRID+float(salt%21-10),0,(k.y+.5)*GRID+float((salt/21)%21-10))

static func allowed(p:Vector3,named:Array)->bool:
	if Land.Wild.edge(p)<68. or p.x<Land.Wild.WEST+48. or p.x>Land.Wild.EAST-48. or p.z<Land.Wild.NORTH+48. or p.z>Land.Wild.SOUTH-48.: return false
	if Land.Sites.nearby(p,155.)>=0 or Camps.nearby(p,85.)>=0: return false
	for at in named:
		if p.distance_squared_to(at)<145.*145.: return false
	# Require traversable terrain for roaming. Avoid water and sheer slopes.
	var h:=Land.Wild.height(p)
	if h<.7: return false
	for offset in [Vector3(8,0,0),Vector3(-8,0,0),Vector3(0,0,8),Vector3(0,0,-8)]:
		var other:=Land.Wild.height(p+offset)
		if other<.35 or absf(other-h)>6.: return false
	return true

static func candidates(p:Vector3,named:Array)->Dictionary:
	var k:=cell(p)
	var result:Dictionary={}
	for y in range(k.y-1,k.y+2):
		for x in range(k.x-1,k.x+2):
			var key:=Vector2i(x,y)
			var at:=home(key)
			if p.distance_squared_to(at)>SPAWN*SPAWN or not allowed(at,named): continue
			result[key]=at
	return result

static func region(k:Vector2i,p:Vector3)->int:
	# Rotate three compatible wildlife silhouettes across each biome.
	# Biome influences the dominant species, location salts the individual.
	var province:=Land.Wild.province(p)
	var primary:int=[1,1,1,5,3,1,5,3,3,5,5][province]
	return primary if seed_for(k)%3!=0 else [1,3,5][posmod(k.x+k.y,3)]

static func health(p:Vector3)->float:
	return 118.+float(roundi(clampf(p.length()/100.,0.,17.))*8)

static func power(p:Vector3)->float:
	return 13.+float(roundi(clampf(p.length()/300.,0.,12.)))

static func wander(k:Vector2i,tick:int)->Vector3:
	var angle:=float(tick)*.005+float(seed_for(k)%63)*.1
	return home(k)+Vector3(cos(angle)*6.,0,sin(angle)*4.)
