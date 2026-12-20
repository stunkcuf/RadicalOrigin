extends RefCounted
## Approved Beacon v1: explicit integration-candidate flag. Default production
## behavior is unchanged until a compatible client/authority release is approved.
## All coordinates are world-space metres; authoritative positions remain X/Z.
const CENTER:=Vector3(12500.,0.,-3500.)
const BASE_Y:=24.25
const LEVEL_RADIUS:=26.
const FEATHER_RADIUS:=52.
const PLAZA_RADIUS:=24.
const PROMENADE_Y:=3.10
const PODIUM_RADIUS:=13.2
const RAMP_HALF_WIDTH:=2.4
const CORE_RADIUS:=6.9
static var enabled:bool="--capital-beacon-candidate" in OS.get_cmdline_user_args()

static func distance(p:Vector3)->float:
	return Vector2(p.x-CENTER.x,p.z-CENTER.z).length()

static func weight(p:Vector3)->float:
	if not enabled or absf(p.x-CENTER.x)>FEATHER_RADIUS or absf(p.z-CENTER.z)>FEATHER_RADIUS:return 0.
	return 1.-smoothstep(LEVEL_RADIUS,FEATHER_RADIUS,distance(p))

static func clearing(p:Vector3)->bool:
	return enabled and absf(p.x-CENTER.x)<PLAZA_RADIUS and absf(p.z-CENTER.z)<PLAZA_RADIUS and distance(p)<PLAZA_RADIUS

static func terrain_height(p:Vector3,raw:float)->float:
	return lerpf(raw,BASE_Y,weight(p))

static func ramp(p:Vector2,radius:float)->bool:
	var major:=maxf(absf(p.x),absf(p.y))
	var minor:=minf(absf(p.x),absf(p.y))
	return major>=9.8 and major<=15.1+radius and minor<=RAMP_HALF_WIDTH-radius

static func floor_offset(p:Vector3)->float:
	if not enabled:return 0.
	var q:=Vector2(p.x-CENTER.x,p.z-CENTER.z)
	var r:=q.length()
	if r>15.5:return 0.
	if r<=10.8:return PROMENADE_Y
	if ramp(q,0.):
		var major:=maxf(absf(q.x),absf(q.y))
		var offset:=clampf((14.85-major)/4.05,0.,1.)*PROMENADE_Y
		# The approved model has seven actual stair treads, .435 m each.
		# Follow their upper surfaces instead of allowing feet through a tread.
		for k in range(7):
			if absf(major-(14.3-k*.44))<=.55:offset=maxf(offset,(k+1)*.435)
		if r<=11.25:offset=maxf(offset,2.75)
		return offset
	if r<=11.25:return 2.75
	if r<=12.2:return 2.50
	if r<=PODIUM_RADIUS:return 1.0
	return 0.

static func permitted(p:Vector3,radius:float)->bool:
	if not enabled:return true
	var q:=Vector2(p.x-CENTER.x,p.z-CENTER.z)
	var r:=q.length()
	if r>17.:return true
	var major:=maxf(absf(q.x),absf(q.y))
	var minor:=minf(absf(q.x),absf(q.y))
	# The concrete stair cheek walls and the outer balustrade are solid.
	if major>=9.55-radius and major<=14.85+radius and absf(minor-2.62)<=.30+radius:return false
	if r>=PODIUM_RADIUS+radius:return true
	if r>=10.65-radius and not ramp(q,radius):return false
	if r<CORE_RADIUS+radius:return false
	# Eight swept structural buttresses and eight promenade lamps.
	for k in range(8):
		var th:float=(k+.5)*PI/4.
		var axis:=Vector2(cos(th),sin(th))
		var across:=Vector2(-axis.y,axis.x)
		if absf(q.dot(axis)-7.7)<1.05+radius and absf(q.dot(across))<.90+radius:return false
		if q.distance_to(axis*9.6)<.55+radius:return false
	return true

static func walk(p:Vector3,dest:Vector3,radius:float)->Vector3:
	if not enabled:return dest
	if minf(p.x,dest.x)>CENTER.x+24. or maxf(p.x,dest.x)<CENTER.x-24.:return dest
	if minf(p.z,dest.z)>CENTER.z+24. or maxf(p.z,dest.z)<CENTER.z-24.:return dest
	var steps:=maxi(1,ceili(Vector2(dest.x-p.x,dest.z-p.z).length()/.22))
	var old:=p
	var escaped:=permitted(p,radius)
	for i in range(1,steps+1):
		var at:=p.lerp(dest,float(i)/steps)
		if permitted(at,radius):
			escaped=true
		elif escaped or distance(at)<=distance(old):
			return old
		# Old saves inside newly occupied space may walk out, never deeper in.
		old=at
	return dest
