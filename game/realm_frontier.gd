extends RefCounted
## Shared Heartwood Frontier geometry and public-event metadata.
## Points, bounds, safe camp and progress constants are server-owned.
const GATE=Vector3(12,0,-15)
const GATE_REACH=3.25
const CAMP=Vector3(0,0,25)
const CAMP_REACH=4.2
const SAFE_Z=19.0
const HEART=Vector3(0,0,-5)
const WARDEN=Vector3(0,0,-2)
const USE_REACH=3.1
const EXTENT=Vector2(28,32)
const OBSTACLES=[
	Vector3(-15,0,15),Vector3(15,0,15),
	Vector3(-21,0,5),Vector3(21,0,5),
	Vector3(-10,0,2),Vector3(10,0,2),
	Vector3(-20,0,-10),Vector3(20,0,-10),
	Vector3(-17,0,-23),Vector3(17,0,-23),
	Vector3(-6,0,-25),Vector3(6,0,-25)
]
const TREE_RADIUS=1.15
const HOMES=[Vector3(-12,0,-8),Vector3(12,0,-8),Vector3(0,0,-16)]
const CHAMPION=Vector3(0,0,-14)
const EVENT_TIME=115.0
const REFORM=12.0
const READY=0
const SURGE=1
const BOSS=2
const VICTORY=3
const FAILED=4
const MAX_CLEARS=999999
const COLOR=Color("#a7e4a5")

static func safe(pos:Vector3)->bool:
	return pos.z>=SAFE_Z

static func recovery_bonus(clears:int)->int:
	return mini(4,maxi(0,clears))*3

static func champion_profile()->Dictionary:
	return {"id":"heartwood","role":"Heartwood Colossus","attack":"root","speed":2.45,"plate":4.65,"ring":1.60,"variant":0}

static func active(state:int)->bool:
	return state in [SURGE,BOSS]
