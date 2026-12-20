extends RefCounted
## Stable terrain-checked habitats, generated and cached only around travelers.
## Roads have a clear shoulder. Creatures remain optional detours, not gates.
const Land=preload("res://eldryth_land.gd")
const Named=preload("res://wild_encounters.gd")
const Camps=preload("res://frontier_camps.gd")
const Ray=preload("res://sky_ray.gd")
const Relays=preload("res://trail_relays.gd")
const GRID=80.
const SPAWN=90.
const DESPAWN=112.
const LEASH=24.
const AGGRO=9.
const REST=2400
const CAP=40
const REFRESH=10
const CACHE_LIMIT=4096
# Hand-checked clearings in the existing 720 x 640m basin. Keep its
# central plaza, story sites, trails, named hunts and camp services free.
const STARTER=[
	Vector3(17,0,-152),Vector3(-132,0,-114),Vector3(-242,0,-214),
	Vector3(-252,0,-82),Vector3(-82,0,190),Vector3(44,0,238),
	Vector3(235,0,-210),Vector3(-300,0,135)
]
static var cache:Dictionary={}

static func cell(p:Vector3)->Vector2i:
	return Vector2i(floori(p.x/GRID),floori(p.z/GRID))

static func seed_for(k:Vector2i)->int:
	return posmod(k.x*73856093 ^ k.y*19349663 ^ 41729,2147483647)

static func starter(k:Vector2i)->Vector3:
	for p in STARTER:
		if cell(p)==k:return p
	return Vector3.INF

static func safe_shoulder(p:Vector3)->bool:
	if Relays.clear(p): return false
	if Land.Wild.Trails.nearest(p,28.)<28. or Land.Sites.nearby(p,140.)>=0 or Camps.nearby(p,62.)>=0: return false
	# Rescue event is an optional noncombat journey; leave the tether banks
	# and the safe crossing corridor free of roaming attack territories.
	for i in range(Ray.BENDS.size()):
		if p.distance_squared_to(Ray.center(i))<114.*114.: return false
	return true

static func terrain_ok(p:Vector3)->bool:
	var h:=Land.Wild.surface(p)
	if h<.7: return false
	# Small ring validates the whole idle orbit rather than only the spawn.
	for off in [Vector3(7,0,0),Vector3(-7,0,0),Vector3(0,0,7),Vector3(0,0,-7),
		Vector3(5,0,5),Vector3(-5,0,5),Vector3(5,0,-5),Vector3(-5,0,-5)]:
		var other:=Land.Wild.surface(p+off)
		if other<.35 or absf(other-h)>4.8: return false
	return true

static func outer_ok(p:Vector3)->bool:
	return Land.Wild.edge(p)>=48. and p.x>Land.Wild.WEST+48. and p.x<Land.Wild.EAST-48. and p.z>Land.Wild.NORTH+48. and p.z<Land.Wild.SOUTH-48. and safe_shoulder(p) and terrain_ok(p)

static func home(k:Vector2i)->Vector3:
	if cache.has(k):return cache[k]
	var p:=starter(k)
	if not p.is_finite():
		var salt:=seed_for(k)
		var base:=Vector3((k.x+.5)*GRID,0,(k.y+.5)*GRID)
		# Deterministic alternatives keep a single bad rock, river or slope
		# from making an entire cell empty. No position comes from clients.
		for attempt in range(9):
			var angle:=float(salt%6283)*.001+TAU*float(attempt)/8.
			var offset:=Vector3(cos(angle),0,sin(angle))*(0. if attempt==0 else 25.)
			var site:=base+offset
			if outer_ok(site):
				p=site
				break
	if cache.size()>=CACHE_LIMIT: cache.clear()
	cache[k]=p
	return p

static func allowed(p:Vector3,named:Array)->bool:
	if not p.is_finite() or not safe_shoulder(p):return false
	if p not in STARTER and not outer_ok(p):return false
	return separated(p,named)

static func separated(p:Vector3,named:Array)->bool:
	for at in named:
		# Actual territories don't intersect: patrol leash 33m + 24m,
		# plus extra room to walk around them.
		if p.distance_squared_to(at)<76.*76.:return false
	return true

static func candidates(p:Vector3,named:Array)->Dictionary:
	var k:=cell(p)
	var result:Dictionary={}
	for y in range(k.y-2,k.y+3):
		for x in range(k.x-2,k.x+3):
			var key:=Vector2i(x,y)
			var at:=home(key)
			if not at.is_finite() or p.distance_squared_to(at)>SPAWN*SPAWN or not safe_shoulder(at) or not separated(at,named):continue
			result[key]=at
	return result

static func region(k:Vector2i,p:Vector3)->int:
	var province:=Land.Wild.province(p)
	var primary:int=[1,1,1,5,3,1,5,3,3,5,5][province]
	return primary if seed_for(k)%3!=0 else [1,3,5][posmod(k.x+k.y,3)]

static func health(p:Vector3)->float:
	return 118.+float(roundi(clampf(p.length()/100.,0.,17.))*8)

static func power(p:Vector3)->float:
	return 13.+float(roundi(clampf(p.length()/300.,0.,12.)))

static func wander(k:Vector2i,tick:int,centre:Vector3=Vector3.INF)->Vector3:
	var angle:=float(tick)*.005+float(seed_for(k)%63)*.1
	return (home(k) if not centre.is_finite() else centre)+Vector3(cos(angle)*5.,0,sin(angle)*4.)
