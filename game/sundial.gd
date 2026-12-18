extends RefCounted
## Optional river discovery. Each bit represents a distinct flower,
## a memory or the permanent fitted soles. No client-provided item IDs.
const SITES=[Vector3(-8,0,-499),Vector3(34,0,-582),Vector3(-82,0,-493),Vector3(-73,0,-571),Vector3(-25,0,-585)]
const DIAL=Vector3(0,0,-569)
const REACH=3.6
const MEMORY=32
const BOOTS=64
const FORGE=10
const RECALL=[
	"You smell salt and lamp oil. A child is tying your boots.",
	"A damaged relay plays a lullaby in your own voice.",
	"Five small hands fit inside the print you left in wet clay.",
	"A feather turns to ash. Someone laughs and calls you home.",
	"The snow keeps two sets of tracks. You remember making both."
]

static func count(bits:int)->int:
	var total:=0
	for i in range(SITES.size()):
		if bits&(1<<i): total+=1
	return total

static func ready(bits:int)->bool:
	return (bits&MEMORY)!=0 and (bits&BOOTS)==0 and count(bits)==2

static func valid(bits:int)->bool:
	return bits>=0 and bits<128 and count(bits)<=2 and ((bits&BOOTS)==0 or bits==MEMORY+BOOTS)

static func available(bits:int,i:int)->bool:
	return i>=0 and i<SITES.size() and (bits&(BOOTS|(1<<i)))==0 and count(bits)<2

static func at(p:Vector3,bits:int)->String:
	if p.z> -475 or p.z< -610: return ""
	if p.distance_to(DIAL)<=REACH and (bits&MEMORY)==0: return "remember"
	for i in range(SITES.size()):
		if p.distance_to(SITES[i])<=REACH and available(bits,i): return "bloom_"+str(i)
	return ""

static func advance(bits:int,op:String)->int:
	if op=="remember" and (bits&MEMORY)==0: return bits|MEMORY
	if op=="riverstride" and ready(bits): return MEMORY|BOOTS
	for i in range(SITES.size()):
		if op=="bloom_"+str(i) and available(bits,i): return bits|(1<<i)
	return -1

static func hint(me:Dictionary)->String:
	var op:=at(me.p,me.glass)
	if op=="remember": return "E   Touch the Sundial  •  A voice calls your name"
	if not op.is_empty(): return "E   Gather sunweave  •  %d / 2"%count(me.glass)
	if me.p.distance_to(DIAL)<10 and me.glass&MEMORY:
		return "J   Read the memory" if not ready(me.glass) else "Return to Renn at the Waystation  •  J"
	return ""

static func next(bits:int)->String:
	if bits&BOOTS: return "Riverstride fitted  •  +35% wilderness speed, less drift"
	if ready(bits): return "Visit Renn’s forge at the Waystation  •  I then 4"
	if bits==0: return "A broken ring stands across the river north of the Waystation."
	if (bits&MEMORY)==0: return "Touch the broken Sundial on the north bank."
	return "Gather two golden blooms along the riverbanks."
