extends RefCounted
## Optional open-world encounters. No level gate or interaction is needed.
## Reuses the three existing wire species and the existing durable hunt reward.
## Sites are deliberately separated so each local view sees at most one hunt.
const HOMES=[
	Vector3(130,0,-264),Vector3(-330,0,-475),Vector3(173,0,-1100),
	Vector3(-230,0,-730),Vector3(250,0,-1424),Vector3(-755,0,-1390),
	Vector3(-1470,0,-2310),Vector3(680,0,-2540)
]
const NAMES=["Skybreak Rootguard","Windharp Howler","Pilgrim’s Breaker",
	"Ridgeback Rootguard","Hollow Howler","Ironbough Colossus","Westwind Revenant","Northroad Colossus"]
const HEALTH=[184.,232.,320.,220.,278.,440.,300.,510.]
const POWER=[18.,22.,32.,22.,27.,46.,28.,46.]
const REGION=[1,3,5,1,3,5,3,5]
const SPAWN=28.
const DESPAWN=44.
const REST=2400 # 120 seconds at 20 ticks/sec; no extra currency for an elite.
const TINT=[Color("#b7c779"),Color("#c9a5ea"),Color("#efaa70")]

static func index(p:Vector3,radius:=18.)->int:
	p.y=0
	for i in range(HOMES.size()):
		if p.distance_squared_to(HOMES[i])<=radius*radius: return i
	return -1

static func foe_name(e:Dictionary)->String:
	if e.has("chapter"): return ""
	var i:=index(e.p)
	if i<0: return ""
	return NAMES[i]

# Remnants of abandoned trail camps. Low outlying props provide environmental
# clues, remain non-solid, and don't promise an active enemy on older hosts.
static func art(g:Node,sample:Callable)->Array[Node3D]:
	var nodes:Array[Node3D]=[]
	for i in range(HOMES.size()):
		var p:Vector3=HOMES[i]
		var n:Node3D=g.node(g.world,p)
		n.name="WildernessTrace"+str(i)
		var tint:Color=TINT[i%3]
		var bronze:=Color("#776c56")
		var rock:=Color("#4c5351")
		for j in range(5):
			var a:=TAU*j/5.+i
			var at:=p+Vector3(cos(a),0,sin(a))*(6.5+float(j%2)*1.6)
			var part:Node3D=g.node(n,at-p+Vector3.UP*float(sample.call(at)))
			part.rotation.y=-a+.4
			var slab:Node3D=g.box(part,Vector3(0,.48,0),Vector3(.95,.96,1.2),rock)
			slab.rotation.z=.19*(-1 if j%2 else 1)
			g.box(part,Vector3(0,.95,0),Vector3(1.12,.15,1.38),bronze)
			if j%2==0:
				var shard:Node3D=g.RegionArt.gem(g,part,Vector3(.24,1.18,0),.24,.55,tint,false)
				shard.rotation.z=.46
			for k in range(2):
				var chip:Node3D=g.box(part,Vector3(-.85+k*.3,.12,.70),Vector3(.52,.22,.43),rock.lightened(.13*k))
				chip.rotation.y=j*.82+k
		# A fallen travel pennant and broken brass frame.
		var at:=p+Vector3(4.1,0,3.2)
		var post:Node3D=g.node(n,at-p+Vector3.UP*float(sample.call(at)))
		var staff:Node3D=g.cylinder(post,Vector3(0,.81,0),.08,.12,1.65,bronze)
		staff.rotation.z=.48
		var cloth:Node3D=g.box(post,Vector3(-.67,1.23,0),Vector3(.81,.52,.045),tint.darkened(.19))
		cloth.rotation.z=.48
		for child in n.find_children("*","GeometryInstance3D",true,false):
			child.visibility_range_end=125.
		nodes.append(n)
	return nodes
