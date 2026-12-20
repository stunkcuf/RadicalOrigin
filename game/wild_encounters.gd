extends RefCounted
## Optional open-world encounters. No level gate or interaction is needed.
## Reuses the three existing wire species and the existing durable hunt reward.
## Sites are deliberately separated so each local view sees at most one hunt.
const Champions=preload("res://realm_champions.gd")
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
# Roaming sentries make the long stretches between camps places to explore,
# not corridors. Their territories never cross a hearth or another hunt.
const PATROL_HOMES=[
	Vector3(270,0,-410),Vector3(-35,0,-785),Vector3(-435,0,-965),
	Vector3(385,0,-1740),Vector3(-1070,0,-1680),Vector3(880,0,-3150),
	# Append-only IDs: protect established encounters and recovery behavior.
	Vector3(-50,0,-310),Vector3(360,0,-780)
]
const PATROL_NAMES=["Dustwake Rootling","Glasswind Stalker","Brassbound Scout",
	"Moonvale Howler","Timberback Wanderer","Northreach Breaker",
	"Bellroad Forager","Reedlight Watcher"]
# The previous client decoder permits three species/variants in the surface
# realm. Reuse those rows so fallback clients never lose their entire snapshot.
const PATROL_REGION=[1,3,5,3,1,5,1,3]
const PATROL_VARIANT=[0,1,1,1,0,1,0,1]
const PATROL_CASTS=[["root","spores"],["charge","howl"],["hammer","quake"],
	["howl","charge"],["spores","root"],["quake","hammer"],["spores","root"],["charge","howl"]]
const PATROL_HEALTH=[112.,152.,192.,240.,305.,380.,126.,208.]
const PATROL_POWER=[13.,18.,22.,26.,30.,37.,14.,20.]
const PATROL_SPAN=[Vector2(16,5),Vector2(18,7),Vector2(12,15),
	Vector2(16,12),Vector2(19,6),Vector2(8,19),Vector2(9,6),Vector2(9,6)]
const ROADSIDE_FIRST=6 # the first six original IDs never move
const PATROL_SPAWN=48.
const PATROL_DESPAWN=72.
const PATROL_LEASH=33.
const PATROL_AGGRO=10.
const PATROL_REST=1800 # 90 seconds; the existing one-Aether hunt reward.

static func patrol_site(remote:int)->bool: return remote>=HOMES.size()
static func patrol_index(p:Vector3,radius:=PATROL_LEASH+2.)->int:
	p.y=0
	for i in range(PATROL_HOMES.size()):
		if p.distance_squared_to(PATROL_HOMES[i])<=radius*radius: return i
	return -1

static func patrol_target(i:int,tick:int)->Vector3:
	# Wide elliptical patrol, shared by all players. Alternate directions
	# and phases so the sentries do not move in mechanical unison.
	var angle:=float(tick)*.0045*(1. if i%2==0 else -1.)+float(i)*1.31
	var span:Vector2=PATROL_SPAN[i]
	return PATROL_HOMES[i]+Vector3(cos(angle)*span.x,0,sin(angle)*span.y)

static func patrol_attack(e:Dictionary,distance:float)->String:
	var patterns:Array=PATROL_CASTS[e.patrol]
	var first:String=patterns[posmod(int(e.sequence),2)]
	var second:String=patterns[posmod(int(e.sequence)+1,2)]
	var attacks:Dictionary=preload("res://enemy_combat.gd").ATTACKS
	return second if distance>float(attacks[first].range) and distance<=float(attacks[second].range) else first

static func index(p:Vector3,radius:=18.)->int:
	p.y=0
	for i in range(HOMES.size()):
		if p.distance_squared_to(HOMES[i])<=radius*radius: return i
	return -1

static func foe_name(e:Dictionary)->String:
	if e.has("chapter"): return ""
	var champion:=Champions.index(e)
	if champion>=0: return Champions.NAMES[champion]
	var patrol:=patrol_index(e.p)
	if patrol>=0: return PATROL_NAMES[patrol]
	var i:=index(e.p)
	if i<0: return ""
	return NAMES[i]

static func roaming(e:Dictionary)->bool:
	return not e.has("chapter") and patrol_index(e.p)>=0

static func adorn(g:Node,root:Node3D,e:Dictionary):
	# Original narrow scout crests distinguish roaming adversaries from
	# stationary guardians. They stay attached to the animated body.
	var i:=patrol_index(e.p)
	if i<0 or not root.has_node("EncounterRig"): return
	var rig:Node3D=root.get_node("EncounterRig")
	var tint:Color=[Color("#f5cc82"),Color("#e9867e"),Color("#83d9e6"),
		Color("#bbb1fa"),Color("#b7db89"),Color("#f2a06b"),Color("#e4ce7a"),Color("#8fd9f2")][i]
	var h:float=e.profile.plate-.52
	for side in [-1.,1.]:
		var blade:Node3D=g.RegionArt.gem(g,rig,Vector3(side*.38,h,.19),.14,.65,tint)
		blade.rotation.z=-side*.32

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
	# Two broken travel shelters tell a small environmental story near the
	# new patrols. No loot chest or quest marker: the patrol is the optional
	# activity; the road remains outside its entire combat territory.
	for i in range(ROADSIDE_FIRST,PATROL_HOMES.size()):
		var p:Vector3=PATROL_HOMES[i]+Vector3(-7,0,4)
		var n:Node3D=g.node(g.world,p+Vector3.UP*float(sample.call(p)))
		n.name="RoadsideShelter"+str(i)
		var timber:=Color("#75634c")
		var metal:=Color("#8c9ea1")
		var cloth:=Color("#d4c17b") if i==ROADSIDE_FIRST else Color("#6cbccf")
		for side in [-1.,1.]:
			var post:Node3D=g.cylinder(n,Vector3(side*2.2,1.15,0),.12,.19,2.3,timber)
			post.rotation.z=side*.13
			g.box(n,Vector3(side*2.2,.18,0),Vector3(.62,.36,.68),Color("#4c5351"))
		var bar:Node3D=g.box(n,Vector3(0,2.15,0),Vector3(4.6,.16,.19),metal)
		bar.rotation.z=.09
		var sail:Node3D=g.box(n,Vector3(-.7,1.95,.15),Vector3(2.35,.08,1.75),cloth)
		sail.rotation.x=.29
		sail.rotation.z=.12
		for j in range(3):
			var crate:Node3D=g.box(n,Vector3(-1.55+j*.8,.35,1.25),Vector3(.68,.70,.65),timber.darkened(.12*j))
			crate.rotation.y=.3*j
		g.box(n,Vector3(1.9,.22,1.20),Vector3(.70,.16,1.3),metal).rotation.y=.55
		for child in n.find_children("*","GeometryInstance3D",true,false):
			child.visibility_range_end=110.
		nodes.append(n)
	return nodes
