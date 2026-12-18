extends RefCounted
## Tideglass Reservoir. Coordinates and mechanics shared by authority and art.
const GATE=Vector3(-13,0,0)
const GATE_REACH=3.0
const CAMP=Vector3(0,0,20)
const CAMP_REACH=3.8
const SAFE_Z=16.0
const ENGINEER=Vector3(0,0,12)
const USE_REACH=2.8
const EXTENT=Vector2(16,24)
const FLOOD_Z=-5.0
const VALVES=[Vector3(-10,0,4),Vector3(10,0,4)]
const HOMES=[Vector3(-10,0,0),Vector3(10,0,0)]
const CHAMPION=Vector3(0,0,-16)
const COLUMNS=[Vector3(-13,0,-12),Vector3(13,0,-12),Vector3(-13,0,12),Vector3(13,0,12)]
const READY=0
const PUMPS=1
const BOSS=2
const VICTORY=3
const FAILED=4
const EVENT_TIME=135.0
const VALVE_TIME=9.0
const RESULT_TIME=12.0
const MAX_CLEARS=999999
const COLOR=Color("#6ed9ef")

static func safe(p:Vector3)->bool:
	return p.z>=SAFE_Z

static func active(state:int)->bool:
	return state in [PUMPS,BOSS]

static func admitted(state:int)->bool:
	return state in [READY,PUMPS]

static func result(state:int)->bool:
	return state in [VICTORY,FAILED]

static func valve_index(pos:Vector3)->int:
	for i in range(VALVES.size()):
		if pos.distance_to(VALVES[i])<=USE_REACH: return i
	return -1

static func dodge_bonus(clears:int)->float:
	return float(mini(4,maxi(0,clears)))*.10

static func champion_profile()->Dictionary:
	return {"id":"tideglass","role":"Tideglass Custodian","attack":"vault_lance","speed":2.6,"plate":4.85,"ring":1.72,"variant":0}
