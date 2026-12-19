extends RefCounted
## Private, bounded, transient hunt salvage. Only earned contents become
## durable via the existing realm supply transaction. Never a client item ID.
const FEATURE=370201
const S=preload("res://realm_supplies.gd")
const Land=preload("res://eldryth_land.gd")
const LIMIT=6
const REACH=3.0
const RANGE=48.0
const REST=1800 # 90 seconds at 20 ticks/s
const RESIN=1

static func eligible(foe:Dictionary)->bool:
	# Only resin-bearing forest creatures, not every enemy or story boss.
	return not foe.has("chapter") and foe.profile.id=="forest"

static func point(p:Vector3)->Vector3:
	return Vector3(roundf(p.x*10.)*.1,0,roundf(p.z*10.)*.1)

static func prune(cache:Dictionary,tick:int):
	for id in cache.keys():
		if tick>=int(cache[id].expires): cache.erase(id)

static func award(cache:Dictionary,foe:Dictionary,tick:int)->bool:
	prune(cache,tick)
	var id:int=foe.id
	if not eligible(foe) or cache.has(id) or cache.size()>=LIMIT: return false
	cache[id]={"p":point(foe.p),"expires":tick+REST}
	return true

static func nearest(p:Vector3,cache:Dictionary)->int:
	var result:=0
	var best:=REACH*REACH
	for id in cache:
		var d:=p.distance_squared_to(cache[id].p)
		if d<=best and (d<best or result==0 or int(id)<result):
			result=id
			best=d
	return result

static func packet(p:Vector3,cache:Dictionary,tick:int,outdoors:bool)->PackedInt32Array:
	var raw:=PackedInt32Array([FEATURE])
	if not outdoors: return raw
	for id in cache:
		var drop:Dictionary=cache[id]
		if tick>=int(drop.expires) or p.distance_squared_to(drop.p)>RANGE*RANGE: continue
		raw.append_array(PackedInt32Array([id,roundi(drop.p.x*10.),roundi(drop.p.z*10.)]))
	return raw

static func read(raw:PackedInt32Array)->Variant:
	# Null distinguishes unrelated or malformed packets from an empty view.
	if raw.is_empty() or raw[0]!=FEATURE or (raw.size()-1)%3!=0 or raw.size()>1+LIMIT*3: return null
	var drops:Dictionary={}
	for i in range(1,raw.size(),3):
		var id:=raw[i]
		var p:=Vector3(float(raw[i+1])*.1,0,float(raw[i+2])*.1)
		if id<=0 or drops.has(id) or p.x<Land.Wild.WEST or p.x>Land.Wild.EAST or p.z<Land.Wild.NORTH or p.z>Land.Wild.SOUTH: return null
		drops[id]={"p":p}
	return drops

static func hint(p:Vector3,cache:Dictionary,stock:Array)->String:
	if nearest(p,cache)==0 or not S.valid(stock): return ""
	return "Resin pouch full" if stock[RESIN]>=S.LIMITS[RESIN] else "E   Recover Sunresin  •  Personal salvage"

static func create(g,p:Vector3,height:Callable)->Dictionary:
	var at:=p
	at.y=float(height.call(at))
	var root:Node3D=g.node(g.world,at)
	var body:Node3D=g.node(root,Vector3.ZERO)
	# A fractured bark casing with three translucent amber deposits.
	var bark:=Color("#564333")
	for i in range(4):
		var angle:=float(i)*TAU/4.
		var piece:MeshInstance3D=g.box(body,Vector3(cos(angle)*.38,.17,sin(angle)*.38),Vector3(.30,.27,.55),bark)
		piece.rotation.y=-angle
	for i in range(3):
		var gem:MeshInstance3D=g.ball(body,Vector3((i-1)*.22,.28+float(i%2)*.18,.03),.20,S.COLORS[RESIN],true)
		gem.scale=Vector3(.75,1.2,.75)
	g.cylinder(root,Vector3(0,.055,0),.58,.58,.045,Color("#e8b66e"),true)
	var light:=OmniLight3D.new()
	root.add_child(light)
	light.position.y=.75
	light.light_color=Color("#f9c26b")
	light.light_energy=.8
	light.omni_range=2.6
	var label:Label3D=g.floating(root,Vector3(0,1.35,0),"Sunresin salvage",S.COLORS[RESIN])
	return {"root":root,"label":label}
