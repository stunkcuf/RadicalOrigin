extends RefCounted
## Optional targeted attack intents. Existing RPC argument and snapshot layouts
## stay unchanged; older authorities never receive these reserved codes.
const BUILD=3018
const BASE=1000000000
const MAX_ID=500000000
const SELECT_RANGE=32.0

static func encode(skill:int,id:int)->int:
	return BASE+id*2+skill-1 if skill in [1,2] and id>0 and id<=MAX_ID else 0

static func decode(code:int)->Vector2i:
	if code<BASE+2 or code>BASE+MAX_ID*2+1: return Vector2i.ZERO
	return Vector2i(1+(code-BASE)%2,(code-BASE)>>1)

static func skill(code:int)->int:
	var decoded:=decode(code)
	return decoded.x if decoded.x else code

static func reach(style:int,ability:int)->float:
	if ability==1: return 3.4 if style in [0,2] else 10.2
	return 4.8 if style==0 else 3.8 if style==2 else 10.2

static func ordered(foes:Dictionary,origin:Vector3)->Array:
	var result:=foes.values().filter(func(e): return e.hp>0 and origin.distance_to(e.p)<=SELECT_RANGE)
	result.sort_custom(func(a,b):
		var da:=origin.distance_squared_to(a.p)
		var db:=origin.distance_squared_to(b.p)
		return a.id<b.id if is_equal_approx(da,db) else da<db)
	return result

static func threat(maximum:float)->String:
	# Realm has encounter health, not enemy experience levels yet.
	return "Elite" if maximum>=320 else "Formidable" if maximum>=160 else "Standard"

static func name_for(e:Dictionary,phase:String)->String:
	if e.has("chapter"): return preload("res://lore.gd").REGIONS[e.chapter].enemy
	var wild_name:=preload("res://wild_encounters.gd").foe_name(e) if phase=="outpost" else ""
	if not wild_name.is_empty(): return wild_name
	if phase=="outpost" and e.profile.id=="mitpal" and e.p.distance_to(Vector3(6,0,55))<28.: return "Cinder Crown"
	if phase=="wilds": return "Ashglass "+e.profile.role
	return e.profile.role
