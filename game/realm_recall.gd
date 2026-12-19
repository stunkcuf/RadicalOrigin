extends RefCounted
## Server-selected return point. No destination, coordinates or rewards in
## player input. A discovered hearth remains a safe return after relaunch.
const Land=preload("res://eldryth_land.gd")
const ACTION=14
const FEATURE=370161
const BUILD=3017
const WAYSTATION=7
const DANGER=-1
const UNAVAILABLE=-2
const ALREADY=-3
const COMBAT_LOCK=8.
const SAFE_DISTANCE=24.

static func destination(pos:Vector3,towns:int)->int:
	var best:=WAYSTATION
	var distance:=pos.distance_squared_to(Vector3.ZERO)
	for i in range(Land.SITES.size()):
		if not (towns&(1<<i)): continue
		var gap:=pos.distance_squared_to(Land.SITES[i]+Land.Sites.REST)
		if gap<distance:
			best=i
			distance=gap
	return best

static func hearth(site:int,slot:int)->Vector3:
	if site==WAYSTATION: return Vector3(-4.5+float(slot%4)*3.,0,13.+floorf(float(slot)/4.)*2.8)
	return Land.SITES[site]+Land.Sites.REST

static func label(site:int)->String:
	return "Waystation" if site==WAYSTATION else "Tidewatch Refuge" if site==0 else Land.NAMES[site]

static func packet(code:int)->PackedInt32Array: return PackedInt32Array([FEATURE,code])

static func read(value:PackedInt32Array)->bool:
	return value.size()==2 and value[0]==FEATURE and value[1]>=ALREADY and value[1]<=WAYSTATION
