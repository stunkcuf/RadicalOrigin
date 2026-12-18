extends RefCounted
## Echo Atlas, a personal realm quest. Fixed stage values are persisted:
## 0 unaccepted, 1 accepted, 2..9 chart mask (stage minus 2), 10 completed.
## No client can submit a quest operation; server chooses it from E and range.
const ENTRY=Vector3(-11,0,-14)
const RETURN_POINT=Vector3(0,0,15.5)
const CARTOGRAPHER=Vector3(8,0,-11)
const SCOUT=Vector3(8,0,14)
const POINTS=[Vector3(-6,0,9.8),Vector3(9,0,-10.5),Vector3(3.5,0,-8.0)]
const NAMES=["Briar echo","Ash echo","Obsidian echo"]
const REACH=2.1
const READY=9
const COMPLETE=10
const COLOR=Color("#9ae7dd")

static func mask(stage:int)->int:
	return stage-2 if stage>=2 and stage<=READY else 7 if stage==COMPLETE else 0

static func count(stage:int)->int:
	var bits:=mask(stage)
	return int((bits&1)!=0)+int((bits&2)!=0)+int((bits&4)!=0)

static func can_chart(stage:int,index:int)->bool:
	return stage>=2 and stage<READY and index>=0 and index<POINTS.size() and (mask(stage)&(1<<index))==0

static func advance(stage:int,operation:String)->int:
	if operation=="atlas_accept" and stage==0: return 1
	if operation=="atlas_brief" and stage==1: return 2
	if operation=="atlas_claim" and stage==READY: return COMPLETE
	for i in range(POINTS.size()):
		if operation=="atlas_echo_"+str(i) and can_chart(stage,i):
			return 2+(mask(stage)|(1<<i))
	return -1

static func hub_operation(stage:int,pos:Vector3)->String:
	if pos.distance_to(CARTOGRAPHER)>REACH: return ""
	return "atlas_accept" if stage==0 else "atlas_claim" if stage==READY else ""

static func field_operation(stage:int,pos:Vector3)->String:
	if stage==1 and pos.distance_to(SCOUT)<=REACH: return "atlas_brief"
	for i in range(POINTS.size()):
		if can_chart(stage,i) and pos.distance_to(POINTS[i])<=REACH: return "atlas_echo_"+str(i)
	return ""

static func field_index(pos:Vector3)->int:
	for i in range(POINTS.size()):
		if pos.distance_to(POINTS[i])<=REACH: return i
	return -1

static func target(stage:int,phase:String,pos:Vector3)->Variant:
	if phase=="outpost":
		return CARTOGRAPHER if stage in [0,READY] else ENTRY if stage in range(1,READY) else null
	if phase not in ["wilds","wilds_victory","wilds_defeat"]: return null
	if stage==1 and phase=="wilds": return SCOUT
	if stage>=2 and stage<READY and phase!="wilds_defeat":
		var best:Variant=null
		for i in range(POINTS.size()):
			if can_chart(stage,i) and (best==null or pos.distance_to(POINTS[i])<pos.distance_to(best)): best=POINTS[i]
		return best
	if stage==READY: return RETURN_POINT
	return null

static func objective(stage:int,phase:String)->String:
	if stage==COMPLETE: return "Compass equipped • +8% movement"
	if stage==0: return "Echo Atlas • Find Cartographer Vey" if phase=="outpost" else ""
	if stage==READY: return "Echo Atlas • Return to Vey"
	if phase=="outpost": return "Echo Atlas • Enter Ashglass (W)"
	if phase=="wilds_defeat": return "Echo Atlas • Progress saved"
	if stage==1: return "Echo Atlas • Find Scout Maelin" if phase=="wilds" else "Echo Atlas • Progress saved"
	return "Echo Atlas • Chart echoes %d / 3"%count(stage)

# Direction relative to the same camera yaw used for WASD. Useful when
# a small game window cannot display the minimap.
static func arrow(origin:Vector3,destination:Vector3,yaw:float)->String:
	var diff:=destination-origin
	if diff.length()<REACH: return "◆"
	var forward:=Vector3.FORWARD.rotated(Vector3.UP,yaw)
	var right:=Vector3.RIGHT.rotated(Vector3.UP,yaw)
	var direction:=atan2(diff.dot(right),diff.dot(forward))
	return ["↑","↗","→","↘","↓","↙","←","↖"][posmod(roundi(direction/(PI*.25)),8)]

static func speed(stage:int)->float:
	return 5.6*(1.08 if stage==COMPLETE else 1.0)
