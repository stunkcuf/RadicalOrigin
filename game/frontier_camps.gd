extends RefCounted
## Small open-air caravan stops; the existing profile and wire layouts stay
## unchanged. Services are enabled only by an explicit authority capability.
const POINTS=[
	Vector3(55,0,-212),Vector3(-190,0,-586),Vector3(84,0,-1014),
	Vector3(500,0,-2480),Vector3(1000,0,-3800),
	Vector3(-1580,0,-2320),Vector3(-2700,0,-2900)
]
const NAMES=["Lenswatch Camp","Windward Camp","Pilgrim’s Rest","Northroad Camp",
	"Longwatch Camp","Westwind Camp","Embertrail Camp"]
const KEEPERS=["Sera","Maro","Iven","Astra","Tor","Lyra","Nim"]
const TINTS=[Color("#69d7cf"),Color("#e3b477"),Color("#bca3f2"),Color("#90c2df"),
	Color("#a9e1fa"),Color("#a5c78b"),Color("#ed9871")]
const COLOR=Color("#82d8c1")
const REST_OFFSET=Vector3(-3.6,0,0)
const FORGE_OFFSET=Vector3(3.8,0,0)
const KEEPER_OFFSET=Vector3(8.5,0,-5.5)
const REACH=2.7
const RANGE=160.
# A separate reliable map message that all previous decoders ignore. No
# changes to RPC names, maps, roster rows, saves, or item identifiers.
const FEATURE=370131
static func feature(packet:PackedInt32Array)->bool:
	return packet.size()==2 and packet[0]==FEATURE and packet[1]==1

static func nearby(p:Vector3,radius:=RANGE)->int:
	p.y=0
	var limit:=radius*radius
	var best:=-1
	for i in range(POINTS.size()):
		var gap:=p.distance_squared_to(POINTS[i])
		if gap<=limit: limit=gap;best=i
	return best

static func station(p:Vector3,offset:Vector3)->int:
	var i:=nearby(p,14.)
	return i if i>=0 and p.distance_squared_to(POINTS[i]+offset)<=REACH*REACH else -1

static func rest(p:Vector3)->int: return station(p,REST_OFFSET)
static func forge(p:Vector3)->int: return station(p,FORGE_OFFSET)
static func keeper(p:Vector3)->int: return station(p,KEEPER_OFFSET)

static func anchor(g:Node,parent:Node3D,origin:Vector3,offset:Vector3,sample:Callable)->Node3D:
	var p:=origin+offset
	p.y=float(sample.call(p))
	return g.node(parent,p-parent.position)

static func art(g:Node,sample:Callable)->Array[Node3D]:
	var camps:Array[Node3D]=[]
	var stone:=Color("#465663")
	var copper:=Color("#b89c6c")
	var wood:=Color("#6d5745")
	for i in range(POINTS.size()):
		var p:Vector3=POINTS[i]
		var tint:Color=TINTS[i]
		var root:Node3D=g.node(g.world,p+Vector3.UP*float(sample.call(p)))
		root.name="FrontierCamp"+str(i)
		root.hide()
		# Two low, open-sided canvas shelters, with individualized local
		# footing. All furnishings are decorative rather than collision traps.
		for s in [-1.,1.]:
			var tent:=anchor(g,root,p,Vector3(s*4.8,0,-4.7),sample)
			g.box(tent,Vector3(0,-.04,0),Vector3(5.4,.18,4.0),wood)
			for z in [-1.75,1.75]:
				for x in [-2.45,2.45]:
					g.cylinder(tent,Vector3(x,1.02,z),.10,.15,2.15,copper)
			var canopy:Node3D=g.node(tent,Vector3.ZERO)
			canopy.name="CampCanopy"
			for side in [-1.,1.]:
				var roof:Node3D=g.box(canopy,Vector3(side*1.29,2.57,0),Vector3(2.87,.12,4.54),tint.darkened(.18 if side<0 else 0.))
				roof.rotation.z=-side*.34
				for j in range(3):
					var stripe:Node3D=g.box(canopy,Vector3(side*1.29,2.65,-1.48+j*1.48),Vector3(2.85,.06,.10),copper)
					stripe.rotation.z=-side*.34
			g.box(canopy,Vector3(0,3.1,0),Vector3(.19,.20,4.68),wood)
			g.box(tent,Vector3(-1.48,.24,.4),Vector3(1.3,.48,1.3),stone)
			g.box(tent,Vector3(-1.48,.51,.4),Vector3(1.38,.09,1.4),copper)
			g.box(tent,Vector3(1.2,.16,.55),Vector3(1.7,.32,.90),tint.darkened(.22))
		# Warm prism hearth, seating, canopy lanterns and a forge facing
		# the open walking aisle. No mesh crosses either interact circle.
		var hearth:=anchor(g,root,p,REST_OFFSET,sample)
		g.cylinder(hearth,Vector3.UP*.12,1.05,1.20,.24,stone)
		for j in range(7):
			var a:=TAU*j/7.
			g.box(hearth,Vector3(cos(a)*.88,.29,sin(a)*.88),Vector3(.43,.37,.48),stone.lightened(.10)).rotation.y=a
		g.RegionArt.gem(g,hearth,Vector3.UP*.72,.28,1.05,Color("#ffc26d"))
		g.RegionArt.gem(g,hearth,Vector3.UP*.61,.15,.82,Color("#fff0ad"))
		g.ring(hearth,Vector3.UP*.08,REACH,tint)
		g.floating(hearth,Vector3.UP*1.95,"Trail hearth",tint).visibility_range_end=28.
		var forge_node:=anchor(g,root,p,FORGE_OFFSET,sample)
		g.box(forge_node,Vector3.UP*.45,Vector3(1.86,.90,1.24),stone)
		g.box(forge_node,Vector3.UP*.99,Vector3(2.16,.18,1.46),copper)
		g.cylinder(forge_node,Vector3.UP*1.2,.51,.64,.27,stone.darkened(.29))
		g.RegionArt.gem(g,forge_node,Vector3.UP*1.55,.33,.72,tint)
		g.ring(forge_node,Vector3.UP*.08,REACH,tint)
		g.floating(forge_node,Vector3.UP*2.36,"Field forge",tint).visibility_range_end=28.
		# Original waymarker — bright enough to be recognizable on approach.
		var beacon:=anchor(g,root,p,Vector3(0,0,-9.0),sample)
		g.cylinder(beacon,Vector3.UP*2.1,.19,.34,4.2,wood)
		g.box(beacon,Vector3.UP*4.2,Vector3(1.30,.16,.84),copper)
		g.RegionArt.gem(g,beacon,Vector3.UP*4.73,.35,.95,tint)
		var pennant:Node3D=g.box(beacon,Vector3(.68,3.27,0),Vector3(1.18,1.04,.06),tint)
		pennant.rotation.z=-.12
		g.floating(beacon,Vector3.UP*5.55,NAMES[i],tint).visibility_range_end=65.
		var keeper_at:=p+KEEPER_OFFSET
		keeper_at.y=float(sample.call(keeper_at))
		var keeper:Node3D=g.FactionArt.create(g,keeper_at,i%5,"Cleric" if i%2==0 else "Warrior")
		keeper.reparent(root,true)
		keeper.rotation.y=PI
		var label:Label3D=g.floating(keeper,Vector3.UP*3.3,KEEPERS[i]+" • Trail keeper",Color("#ecce9d"))
		label.name="TrailKeeperLabel"
		label.visibility_range_end=28.
		for child in root.find_children("*","GeometryInstance3D",true,false):
			if child is not Label3D: child.visibility_range_end=220.
		camps.append(root)
	return camps

static func clear_view(camps:Array,camera:Vector3,focus:Vector3):
	for camp in camps:
		if not camp.visible or camp.global_position.distance_squared_to(focus)>625.: continue
		for cover in camp.find_children("CampCanopy","Node3D",true,false):
			var bounds:=AABB(cover.global_position+Vector3(-2.85,2.0,-2.35),Vector3(5.7,1.25,4.7))
			cover.visible=bounds.intersects_segment(camera,focus)==null
