extends RefCounted
## Personal, temporary courier journeys. Only a completed delivery commits the
## existing ordinary hunt-sized reward; no new ledger field or client coordinates.
const BUILD=3061
const FEATURE=370297
const CAPABILITY=370299
const ROUTES=[
	[Vector3(40,0,-90),Vector3(58,0,-154),Vector3(77,0,-180)],
	[Vector3(-10,0,-337),Vector3(-58,0,-400),Vector3(-100,0,-480)]
]
const NAMES=["Sunvale Dispatch","Bellroad Dispatch"]
const POSTS=[["Southroad courier","Sunvale relay","Skybreak receiver"],["Bellroad courier","Trade-road relay","Northbank receiver"]]
const COLORS=[Color("#f4c782"),Color("#87dbcf")]
const REACH=3.
const RANGE=75.
const WINDOW=3600 # three minutes
const REST=3600
const RECEIPT=120
const TICKS=20
const START=0
const CHECKPOINT=1
const DELIVERY=2
const COMPLETE=3

static func interaction(p:Vector3)->Vector2i:
	for i in range(ROUTES.size()):
		for j in range(3):
			if p.distance_squared_to(ROUTES[i][j])<=REACH*REACH:return Vector2i(i,j)
	return Vector2i(-1,-1)

static func current(p:Dictionary,tick:int)->Dictionary:
	var state:Dictionary=p.get("dispatch",{})
	return state if int(state.get("until",0))>tick else {}

static func cancel(p:Dictionary):
	p.erase("dispatch")

static func cooling(p:Dictionary,route_:int,tick:int)->int:
	return maxi(0,int(p.get("dispatch_rest",{}).get(route_,0))-tick)

# Duplicate/incorrect-order interactions never extend the time limit.
static func accept(p:Dictionary,route_:int,tick:int)->bool:
	var existing:=current(p,tick)
	if not existing.is_empty() and existing.stage!=COMPLETE or cooling(p,route_,tick)>0:return false
	p.dispatch={"route":route_,"stage":CHECKPOINT,"until":tick+WINDOW}
	return true

static func checkpoint(p:Dictionary,route_:int,tick:int)->bool:
	var state:=current(p,tick)
	if state.is_empty() or state.route!=route_ or state.stage!=CHECKPOINT:return false
	p.dispatch.stage=DELIVERY
	return true

static func ready(p:Dictionary,route_:int,tick:int)->bool:
	var state:=current(p,tick)
	return not state.is_empty() and state.route==route_ and state.stage==DELIVERY

static func complete(p:Dictionary,route_:int,tick:int):
	p.dispatch={"route":route_,"stage":COMPLETE,"until":tick+RECEIPT}
	if not p.has("dispatch_rest"):p.dispatch_rest={}
	p.dispatch_rest[route_]=tick+REST

static func packet(p:Dictionary,tick:int,outdoors:bool)->PackedInt32Array:
	var state:=current(p,tick) if outdoors and p.hp>0 else {}
	var mask:=0
	if outdoors:
		for i in range(ROUTES.size()):
			if p.p.distance_squared_to(ROUTES[i][START])<=RANGE*RANGE:mask|=1<<i
	var active:=int(state.get("route",-1))+1
	var stage:=int(state.get("stage",0))
	var secs:=ceili(float(maxi(0,int(state.get("until",0))-tick))/TICKS) if active else 0
	return PackedInt32Array([FEATURE,active,stage,secs,mask,ceili(float(cooling(p,0,tick))/TICKS) if mask&1 else 0,ceili(float(cooling(p,1,tick))/TICKS) if mask&2 else 0])

static func read(raw:PackedInt32Array)->Variant:
	if raw.size()!=7 or raw[0]!=FEATURE or raw[1]<0 or raw[1]>ROUTES.size() or raw[2]<0 or raw[2]>COMPLETE or raw[4]<0 or raw[4]>3:return null
	if (raw[1]==0)!=(raw[2]==0) or (raw[2]==0)!=(raw[3]==0) or raw[3]<0 or raw[3]>(RECEIPT/TICKS if raw[2]==COMPLETE else WINDOW/TICKS):return null
	for i in range(2):
		if raw[5+i]<0 or raw[5+i]>REST/TICKS or (raw[5+i]>0 and not (raw[4]&(1<<i))):return null
	return {"route":raw[1]-1,"stage":raw[2],"seconds":raw[3],"near":raw[4],"rests":[raw[5],raw[6]]}

static func objective(view:Dictionary)->Dictionary:
	var stage:int=view.get("stage",0)
	if stage not in [CHECKPOINT,DELIVERY]:return {}
	var route_:int=view.route
	return {"p":ROUTES[route_][stage],"line":"%s • %s • %ds"%[NAMES[route_],POSTS[route_][stage],view.seconds]}

static func hint(p:Vector3,view:Dictionary)->String:
	var hit:=interaction(p)
	var stage:int=view.get("stage",0)
	if stage==COMPLETE:return "Dispatch delivered • reward secured"
	if hit.x<0:return ""
	if hit.y==START and view.get("near",0)&(1<<hit.x):
		if view.rests[hit.x]>0:return "%s • next dispatch in %ds"%[NAMES[hit.x],view.rests[hit.x]]
		if stage==0:return "E   Accept "+NAMES[hit.x]+" • +1 Aether / up to 25 XP"
		return "Dispatch in progress • follow the marked route"
	if view.get("route",-1)==hit.x and stage==hit.y:
		return "E   Stamp dispatch at relay" if stage==CHECKPOINT else "E   Deliver stamped dispatch"
	if view.get("route",-1)==hit.x and stage in [CHECKPOINT,DELIVERY]:return "Visit "+POSTS[hit.x][stage]+" first"
	return ""

static func art(g:Node,sample:Callable)->Array:
	var result:Array=[]
	for i in range(ROUTES.size()):
		var route_art:Array=[]
		for j in range(3):
			var at:Vector3=ROUTES[i][j]
			var base:Node3D=g.node(g.world,at+Vector3.UP*float(sample.call(at)))
			base.name="Dispatch%dPost%d"%[i,j]
			var tint:Color=COLORS[i]
			var dark:=Color("#344854")
			g.cylinder(base,Vector3.UP*.16,.84,1.0,.32,dark)
			g.box(base,Vector3.UP*1.12,Vector3(.36,1.86,.36),dark)
			g.box(base,Vector3.UP*1.92,Vector3(1.2,.64,.30),tint.darkened(.25))
			for side in [-1.,1.]:
				g.box(base,Vector3(side*.40,1.92,-.17),Vector3(.12,.48,.08),tint)
			g.RegionArt.gem(g,base,Vector3.UP*2.46,.22,.58,tint,true)
			var glow:Node3D=g.ring(base,Vector3.UP*.08,REACH,tint)
			glow.name="ObjectiveRing";glow.hide()
			var label:Label3D=g.floating(base,Vector3.UP*3.08,POSTS[i][j],tint)
			label.visibility_range_end=25.
			base.hide();route_art.append(base)
		result.append(route_art)
	return result

static func update(nodes:Array,view:Dictionary):
	for i in range(nodes.size()):
		for j in range(3):
			var n:Node3D=nodes[i][j]
			var active:bool=view.get("route",-1)==i and view.get("stage",0) in [CHECKPOINT,DELIVERY]
			n.visible=(j==START and bool(view.get("near",0)&(1<<i))) or (active and j==int(view.stage))
			n.get_node("ObjectiveRing").visible=active and j==int(view.stage)
