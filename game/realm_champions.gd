extends RefCounted
## Optional regional champions. Their existing species/health/location wire
## rows convey identity without changing the recovery protocol or save schema.
const BUILD=3063
const HOMES=[Vector3(160,0,-130),Vector3(-218,0,-354)]
const NAMES=["Amberwake Colossus","Veilthorn Ravager"]
const HEALTH=[336.,384.]
const REGION=[5,3]
const VARIANT=[1,1]
const POWER=[23.,25.]
const SALVAGE=[1,2] # Sunresin, Wayfarer tonic
const PATTERNS=[["hammer","quake"],["charge","howl"]]
const ENRAGED=[["quake","hammer","spores"],["howl","charge","lance"]]
const TINT=[Color("#f4c376"),Color("#c898ef")]
const SPAWN=55.
const DESPAWN=78.
const LEASH=30.
const AGGRO=10.
const REST=3600
const Combat=preload("res://enemy_combat.gd")

static func index(e:Dictionary)->int:
	if e.has("chapter") or not e.has("p"): return -1
	var p:Vector3=e.p
	p.y=0
	for i in range(HOMES.size()):
		if e.get("max_hp",0.)==HEALTH[i] and e.get("profile",{}).get("id","")==Combat.ROSTERS[REGION[i]].id and p.distance_squared_to(HOMES[i])<=pow(LEASH+3.,2): return i
	return -1

static func enraged(e:Dictionary)->bool:
	return e.hp<=e.max_hp*.5

static func attack(e:Dictionary,distance:float)->String:
	var patterns:Array=ENRAGED[e.champion] if enraged(e) else PATTERNS[e.champion]
	var widest:String=patterns[0]
	for offset in range(patterns.size()):
		var candidate:String=patterns[posmod(int(e.sequence)+offset,patterns.size())]
		if distance<=float(Combat.ATTACKS[candidate].range): return candidate
		if Combat.ATTACKS[candidate].range>Combat.ATTACKS[widest].range: widest=candidate
	return widest

static func adorn(g:Node,root:Node3D,e:Dictionary):
	var i:=index(e)
	if i<0 or not root.has_node("EncounterRig"): return
	var rig:Node3D=root.get_node("EncounterRig")
	var crest:Node3D=g.node(rig,Vector3(0,float(e.profile.plate)-.86,.26))
	crest.name="ChampionCrest"
	for j in range(3):
		var shard:Node3D=g.RegionArt.gem(g,crest,Vector3((j-1)*.4,0,0),.17,.82 if j==1 else .58,TINT[i])
		shard.rotation.z=(j-1)*.26
	var fury:Node3D=g.node(crest,Vector3.ZERO)
	fury.name="ChampionFury"
	for side in [-1.,1.]:
		var blade:Node3D=g.RegionArt.gem(g,fury,Vector3(side*.65,-.37,.04),.14,.65,Color("#ff7147"))
		blade.rotation.z=-side*.6
	fury.visible=enraged(e)

static func art(g:Node,sample:Callable)->Array[Node3D]:
	var nodes:Array[Node3D]=[]
	for i in range(HOMES.size()):
		var home:Vector3=HOMES[i]
		var n:Node3D=g.node(g.world,home)
		n.name="ChampionRing"+str(i)
		for j in range(4):
			var a:=TAU*j/4.+.5
			var p:=home+Vector3(cos(a)*8.,0,sin(a)*8.)
			var base:Node3D=g.node(n,p-home+Vector3.UP*float(sample.call(p)))
			base.rotation.y=a
			g.box(base,Vector3(0,.21,0),Vector3(1.45,.42,1.45),Color("#515258"))
			g.box(base,Vector3(0,.95,0),Vector3(.72,1.52,.72),Color("#727479"))
			g.box(base,Vector3(0,1.75,0),Vector3(.88,.18,.88),Color("#9f886a"))
			g.RegionArt.gem(g,base,Vector3(0,2.09,0),.26,.56,TINT[i])
		for child in n.find_children("*","GeometryInstance3D",true,false): child.visibility_range_end=125.
		n.hide()
		nodes.append(n)
	return nodes
