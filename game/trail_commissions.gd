extends RefCounted
## The same Waystation commission ledger can be used on the continuous trail.
## Separate capability packet carries only the receiving hero’s depletion mask on 3072+ (legacy shared mask otherwise). No schema,
## existing map/roster layout, identity or item changes.
const Camps=preload("res://frontier_camps.gd")
const OFFSETS=[Vector3(-36,0,-21),Vector3(5,0,40),Vector3(-10,0,-48)]
const COUNT=21
const ALL=(1<<COUNT)-1
const FEATURE=370141
const COOLDOWN=1200 # 60 seconds at 20 authority ticks per second.
const COLOR=Color("#a4dfbc")
const REACH=2.7

static func point(i:int)->Vector3: return Camps.POINTS[i/3]+OFFSETS[i%3]
static func at(p:Vector3)->int:
	for i in range(COUNT):
		if p.distance_squared_to(point(i))<=REACH*REACH: return i
	return -1

static func packet(mask:int)->PackedInt32Array: return PackedInt32Array([FEATURE,mask])
static func read(packet_:PackedInt32Array)->int:
	return packet_[1] if packet_.size()==2 and packet_[0]==FEATURE and packet_[1]>=0 and packet_[1]<=ALL else -1

static func harvestable(p:Dictionary)->bool:
	return p.commission_active and p.ore<3 and p.seal==0

static func craftable(p:Dictionary)->bool:
	return p.commission_active and p.ore==3 and p.seal==0

static func hint(p:Dictionary,mask:int)->String:
	var keeper:=Camps.keeper(p.p)
	if keeper>=0:
		var name_:String=Camps.KEEPERS[keeper]
		if not p.commission_active: return "E   "+name_+" • Accept Lumen Commission"
		if p.seal==1: return "E   "+name_+" • Deliver Conduit Seal"
		return name_+" • Gather 3 Lumenstone and forge a seal"
	if craftable(p) and Camps.forge(p.p)>=0: return "E   Forge Conduit Seal • 3 Lumenstone"
	var index:=at(p.p)
	if index<0: return ""
	if not harvestable(p): return ""
	return "Reforming • try another vein" if mask&(1<<index) else "E   Gather Lumenstone • %d/3"%p.ore

static func clear(p:Vector3,radius:float)->bool:
	p.y=0
	for i in range(COUNT):
		if p.distance_squared_to(point(i))<radius*radius: return true
	return false

static func deposit(g:Node,point_:Vector3,sample:Callable,seed:int)->Dictionary:
	var p:=point_
	p.y=float(sample.call(p))
	var root:Node3D=g.node(g.world,p)
	root.hide()
	var crystals:Node3D=g.node(root,Vector3.ZERO)
	var stone:=Color("#4e6266")
	for j in range(5):
		var angle:=TAU*j/5.+seed*.63
		var offset:=Vector3(cos(angle)*.7,0,sin(angle)*.7)
		var rock:Node3D=g.box(root,offset+Vector3.UP*.15,Vector3(.88,.43,.72),stone.lightened(.05*(j%3)))
		rock.rotation.y=angle
		var gem:Node3D=g.RegionArt.gem(g,crystals,offset+Vector3.UP*(.35+.16*(j%3)),.30+.08*(j%2),.65+.24*(j%3),COLOR)
		gem.rotation.z=.18*cos(angle)
	g.ring(root,Vector3.UP*.06,REACH,COLOR.darkened(.2))
	var label:Label3D=g.floating(root,Vector3.UP*1.8,"Lumenstone vein",COLOR)
	label.visibility_range_end=18.
	for child in root.find_children("*","GeometryInstance3D",true,false):
		if child is not Label3D: child.visibility_range_end=100.
	return {"root":root,"crystals":crystals,"label":label}

static func art(g:Node,sample:Callable)->Array:
	var deposits:Array=[]
	for i in range(COUNT): deposits.append(deposit(g,point(i),sample,i))
	return deposits

static func update(deposits:Array,mask:int):
	for i in range(deposits.size()):
		var item:Dictionary=deposits[i]
		item.root.visible=mask>=0
		var available:=mask>=0 and not (mask&(1<<i))
		item.crystals.visible=available
		item.label.text="Lumenstone vein" if available else "Vein reforming"
		item.label.modulate=COLOR if available else Color("#9eabb0")
