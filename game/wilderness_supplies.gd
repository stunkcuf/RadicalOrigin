extends RefCounted
## Independent wild plants and pitch. Nearby nodes carry personal depletion.
const S=preload("res://realm_supplies.gd")
const Land=preload("res://eldryth_land.gd")
const Camps=preload("res://frontier_camps.gd")
const Fixed=preload("res://trail_commissions.gd")
const Veins=preload("res://wilderness_veins.gd")
const GRID=60.
const RANGE=58.
const REACH=2.8
const REST=900
const MAX=9
const STARTERS={Vector2i(-1,0):Vector3(-26,0,25),Vector2i(0,0):Vector3(27,0,28),Vector2i(0,-1):Vector3(27,0,-31),Vector2i(-1,-1):Vector3(-28,0,-33)}

# Same legacy cell coordinate function, newly enabled dry, walkable
# basin clearings. Older clients render the exact same points if a 3024
# authority advertises them; no new item, packet or persisted ID.
const BASIN_GROVES=[
	Vector2i(0,-3),Vector2i(1,-3),Vector2i(0,-5),Vector2i(1,-5),
	Vector2i(-1,-3),Vector2i(-2,-4),Vector2i(-3,-3),Vector2i(-4,-3),
	Vector2i(-5,-4),Vector2i(-6,-2),Vector2i(-5,0),Vector2i(-4,2),
	Vector2i(-2,3),Vector2i(-1,3),Vector2i(0,3),Vector2i(1,3),
	Vector2i(3,2),Vector2i(4,2),Vector2i(4,4),Vector2i(2,-2)
]

static func cell(p:Vector3)->Vector2i: return Vector2i(floori(p.x/GRID),floori(p.z/GRID))

static func point(c:Vector2i)->Vector3:
	if STARTERS.has(c): return STARTERS[c]
	var salt:=posmod(c.x*93419+c.y*21929+5249,65521)
	return Vector3((c.x+.5)*GRID+float(salt%23-11),0,(c.y+.5)*GRID+float((salt/23)%23-11))

static func kind(c:Vector2i)->int: return posmod(c.x+c.y,2)

static func valid(c:Vector2i)->bool:
	if STARTERS.has(c) or c in BASIN_GROVES: return true
	var p:=point(c)
	if Land.Wild.Bridge.crossing(p,2.)>=0:return false
	if Land.Wild.edge(p)<55. or p.x<Land.Wild.WEST+5 or p.x>Land.Wild.EAST-5 or p.z<Land.Wild.NORTH+5 or p.z>Land.Wild.SOUTH-5: return false
	if Land.Sites.nearby(p,90.)>=0 or Camps.nearby(p,38.)>=0 or Fixed.clear(p,16.): return false
	if p.distance_to(Veins.point(Veins.cell(p)))<10.: return false
	var h:=Land.Wild.height(p)
	if h<.8: return false
	for offset in [Vector3(2,0,0),Vector3(-2,0,0),Vector3(0,0,2),Vector3(0,0,-2)]:
		if absf(Land.Wild.height(p+offset)-h)>1.2: return false
	return true

static func at(p:Vector3)->Variant:
	var c:=cell(p)
	return c if p.distance_squared_to(point(c))<=REACH*REACH and valid(c) else null

static func packet(hero:Dictionary,rest:Dictionary,tick:int,outdoors:bool)->PackedInt32Array:
	var stock:Array=hero.get("supplies",S.EMPTY)
	var result:=PackedInt32Array([S.FEATURE,int(stock[0]),int(stock[1]),int(stock[2])])
	if not outdoors: return result
	var c:=cell(hero.p)
	for x in range(c.x-1,c.x+2):
		for y in range(c.y-1,c.y+2):
			var k:=Vector2i(x,y)
			if hero.p.distance_squared_to(point(k))<=RANGE*RANGE and valid(k):
				result.append_array(PackedInt32Array([x,y,int(int(rest.get(k,0))>tick)]))
	return result

static func read(raw:PackedInt32Array)->Dictionary:
	if raw.size()<4 or raw[0]!=S.FEATURE or (raw.size()-4)%3!=0 or raw.size()>4+MAX*3: return {}
	var stock:Array=[raw[1],raw[2],raw[3]]
	if not S.valid(stock): return {}
	var nodes:Dictionary={}
	for i in range(4,raw.size(),3):
		var c:=Vector2i(raw[i],raw[i+1])
		if abs(c.x)>600 or abs(c.y)>400 or raw[i+2] not in [0,1] or nodes.has(c): return {}
		nodes[c]=bool(raw[i+2])
	return {"stock":stock,"nodes":nodes}

static func hint(p:Vector3,nodes:Dictionary,stock:Array)->String:
	var c:=cell(p)
	if not nodes.has(c) or p.distance_to(point(c))>REACH: return ""
	return "Gathered • grows back" if nodes[c] else "Pouch full" if stock[kind(c)]>=S.LIMITS[kind(c)] else "E   Gather "+S.NAMES[kind(c)]

static func create(g,c:Vector2i,height:Callable)->Dictionary:
	var at:=point(c)
	at.y=float(height.call(at))
	var root:Node3D=g.node(g.world,at)
	var plant:Node3D=g.node(root,Vector3.ZERO)
	var color:Color=S.COLORS[kind(c)]
	if kind(c)==0:
		for i in range(5):
			var angle:float=i*TAU/5.
			var offset:=Vector3(cos(angle)*.24,0,sin(angle)*.24)
			g.cylinder(plant,offset+Vector3(0,.38,0),.025,.04,.76,Color("#497c45"))
			var leaf:MeshInstance3D=g.ball(plant,offset*1.6+Vector3(0,.48+float(i%2)*.2,0),.25,color)
			leaf.scale=Vector3(.48,.33,1.4)
			leaf.rotation=Vector3(.44,angle,0)
		# Broad fronds and five small yellow blooms provide a different
		# silhouette from the resin-bearing woody plant.
		for j in range(5):
			var angle:=TAU*j/5.
			var off:=Vector3(cos(angle)*.20,.86+(j%2)*.05,sin(angle)*.20)
			g.ball(plant,off,.10,Color("#f7e3a1"),true)
		g.ball(plant,Vector3(0,.94,0),.14,Color("#f8c657"),true)
	else:
		g.cylinder(plant,Vector3(0,.27,0),.26,.38,.54,Color("#6d4e38"))
		for j in range(3):
			var branch:Node3D=g.cylinder(plant,Vector3((j-1)*.16,.54,.02),.045,.095,.69,Color("#795a42"))
			branch.rotation.z=(1-j)*.60
		g.ball(plant,Vector3(.05,.77,-.1),.22,Color("#a6bb67"))
		for i in range(3):
			var resin:MeshInstance3D=g.ball(plant,Vector3((i-1)*.18,.48+float(i%2)*.19,.18),.18,color,true)
			resin.scale=Vector3(.72,1.35,.75)
	var label:=Label3D.new()
	root.add_child(label)
	label.position.y=1.35
	label.font_size=38
	label.pixel_size=.0045
	label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate=color
	label.text=S.NAMES[kind(c)]
	return {"root":root,"plant":plant,"label":label}
