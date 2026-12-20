extends RefCounted
## Optional targeted attack intents. Existing RPC argument and snapshot layouts
## stay unchanged; older authorities never receive these reserved codes.
const BUILD=3018
const COVER_BUILD=3037
const BASE=1000000000
const MAX_ID=500000000
# Negative range is disjoint from the legacy two-skill positive encoding.
# The same signed RPC field can transport it without a wire-layout change.
const ALT_BASE=-1000000000
const ALT_SKILL=preload("res://realm_combat_kit.gd").ALTERNATE
const SELECT_RANGE=32.0
const NAMEPLATE_RANGE=24.0
const NAMEPLATE_LIMIT=6

static func encode(skill:int,id:int)->int:
	if skill==ALT_SKILL and id>0 and id<=MAX_ID: return ALT_BASE-id
	return BASE+id*2+skill-1 if skill in [1,2] and id>0 and id<=MAX_ID else 0

static func decode(code:int)->Vector2i:
	if code<ALT_BASE and code>=ALT_BASE-MAX_ID: return Vector2i(ALT_SKILL,ALT_BASE-code)
	if code<BASE+2 or code>BASE+MAX_ID*2+1: return Vector2i.ZERO
	return Vector2i(1+(code-BASE)%2,(code-BASE)>>1)

static func skill(code:int)->int:
	var decoded:=decode(code)
	return decoded.x if decoded.x else code

static func reach(style:int,ability:int)->float:
	if ability==1: return 3.4 if style in [0,2] else 10.2
	if ability==ALT_SKILL:
		return 4.8 if style==0 else 13.2 if style==1 else 3.8 if style==2 else 7.5
	return 4.8 if style==0 else 3.8 if style==2 else 10.2

static func ordered(foes:Dictionary,origin:Vector3)->Array:
	var result:=foes.values().filter(func(e): return e.hp>0 and origin.distance_to(e.p)<=SELECT_RANGE)
	result.sort_custom(func(a,b):
		var da:=origin.distance_squared_to(a.p)
		var db:=origin.distance_squared_to(b.p)
		return a.id<b.id if is_equal_approx(da,db) else da<db)
	return result

# Close-range identity is presentation over the same bounded enemy snapshot.
# Keep the selected creature first, then the nearest visible threats. This
# never discovers a global spawn, chooses an attack or changes authority state.
static func nameplates(foes:Dictionary,origin:Vector3,selected_id:=0)->Array:
	var result:=foes.values().filter(func(e):
		if float(e.get("hp",0))<=0: return false
		var distance:float=origin.distance_to(e.p)
		return distance<=NAMEPLATE_RANGE or (int(e.id)==selected_id and distance<=SELECT_RANGE))
	result.sort_custom(func(a,b):
		var a_selected:bool=int(a.id)==selected_id
		var b_selected:bool=int(b.id)==selected_id
		if a_selected!=b_selected: return a_selected
		var da:=origin.distance_squared_to(a.p)
		var db:=origin.distance_squared_to(b.p)
		return int(a.id)<int(b.id) if is_equal_approx(da,db) else da<db)
	return result.slice(0,NAMEPLATE_LIMIT)

static func threat(maximum:float)->String:
	# Realm has encounter health, not enemy experience levels yet.
	return "Elite" if maximum>=320 else "Formidable" if maximum>=160 else "Standard"

static func threat_color(maximum:float)->Color:
	return Color("#df78ae") if maximum>=320 else Color("#eea071") if maximum>=160 else Color("#f0cf83")

# The authority has a compact XZ collision model rather than rendering or
# trusting a client physics ray. Reject a targeted skill when a solid,
# collision-matched circle crosses the cast segment.
static func clear_line(origin:Vector3,target:Vector3,obstacles:Array,radius:float)->bool:
	if radius<=0 or not origin.is_finite() or not target.is_finite(): return false
	var a:=Vector2(origin.x,origin.z)
	var b:=Vector2(target.x,target.z)
	if a.is_equal_approx(b): return true
	for obstacle in obstacles:
		if not obstacle is Vector3 or not obstacle.is_finite(): return false
		var point:=Vector2(obstacle.x,obstacle.z)
		var nearest:=Geometry2D.get_closest_point_to_segment(point,a,b)
		if point.distance_to(nearest)<radius: return false
	return true

static func name_for(e:Dictionary,phase:String)->String:
	if e.has("chapter"): return preload("res://lore.gd").REGIONS[e.chapter].enemy
	var wild_name:=preload("res://wild_encounters.gd").foe_name(e) if phase=="outpost" else ""
	if not wild_name.is_empty(): return wild_name
	if phase=="outpost" and e.profile.id=="mitpal" and e.p.distance_to(Vector3(6,0,55))<28.: return "Cinder Crown"
	if phase=="wilds": return "Ashglass "+e.profile.role
	return e.profile.role
