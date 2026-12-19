extends RefCounted
## Original scenic landmarks, separate from the story and settlements.
## Walkable ruins with shared, renewable field supplies on 3022+ authorities.
const S=preload("res://realm_supplies.gd")
const FEATURE=370223
const REACH=3.0
const REST=3600 # three minutes, shared per landmark
const KINDS=[1,0,2]
const PROVISIONS=["Lens salvage","Windharp medicine","Pilgrim’s provisions"]
const POINTS=[Vector3(84,0,-238),Vector3(-285,0,-446),Vector3(132,0,-1072)]
const NAMES=["Skybreak Lens","Windharp Stones","Pilgrim’s Arch"]
const NOTES=["A broken sky-reader of the Eternal Order","Old wind instruments sing above the vale","A remnant of the forest pilgrimage"]
const TINTS=[Color("#8adfe9"),Color("#eab37a"),Color("#b8a3f8")]
const STONE=Color("#34465a")
const BRASS=Color("#bf9357")
const RANGE=150.

static func nearby(p:Vector3,radius:=RANGE)->int:
	var dist:=radius*radius
	var found:=-1
	for i in range(POINTS.size()):
		var gap:=p.distance_squared_to(POINTS[i])
		if gap<dist:
			dist=gap
			found=i
	return found

static func packet(p:Vector3,rest:Dictionary,tick:int,outdoors:bool)->PackedInt32Array:
	var nearby_mask:=0
	var empty_mask:=0
	if outdoors:
		for i in range(POINTS.size()):
			if p.distance_squared_to(POINTS[i])<=60.*60.:
				nearby_mask|=1<<i
				if int(rest.get(i,0))>tick: empty_mask|=1<<i
	return PackedInt32Array([FEATURE,nearby_mask,empty_mask])

static func read(raw:PackedInt32Array)->Variant:
	if raw.size()!=3 or raw[0]!=FEATURE or raw[1]<0 or raw[1]>7 or raw[2]<0 or raw[2]>7 or raw[2]&~raw[1]: return null
	var view:Dictionary={}
	for i in range(POINTS.size()):
		if raw[1]&(1<<i): view[i]=bool(raw[2]&(1<<i))
	return view

static func hint(p:Vector3,view:Dictionary,stock:Array)->String:
	var i:=nearby(p,REACH)
	if i<0 or not view.has(i) or not S.valid(stock): return ""
	var kind:int=KINDS[i]
	return PROVISIONS[i]+" • Replenishing" if view[i] else S.NAMES[kind]+" pouch full" if stock[kind]>=S.LIMITS[kind] else "E   Recover "+S.NAMES[kind]+" • "+PROVISIONS[i]

static func art(g:Node,sample:Callable)->Array[Node3D]:
	var nodes:Array[Node3D]=[]
	for i in range(POINTS.size()):
		var p:Vector3=POINTS[i]
		var root:Node3D=g.node(g.world,p+Vector3.UP*float(sample.call(p)))
		root.name="WildernessLandmark"+str(i)
		var tint:Color=TINTS[i]
		var relic:Node3D=g.node(root,Vector3.UP*(8.5 if i==0 else 7.5 if i==1 else 9.5))
		relic.name="Relic"
		relic.scale=Vector3.ONE*.68
		match i:
			0: # A suspended, fractured instrument with a luminous core.
				for j in range(18):
					var a:=TAU*j/18.
					if j in [2,3,10,11]: continue
					var radial:=Vector3(cos(a),sin(a),0)
					var slab:Node3D=g.box(relic,radial*7.2,Vector3(.84,2.55,1.5),STONE)
					slab.rotation.z=a
					var plate:Node3D=g.box(relic,radial*6.62,Vector3(.16,1.72,1.1),BRASS)
					plate.rotation.z=a
				var inner:Node3D=g.ring(relic,Vector3.ZERO,4.85,tint)
				inner.rotation.x=PI*.5
				g.RegionArt.gem(g,relic,Vector3.ZERO,1.25,6.4,tint)
			1: # Inverted harp, with floating tuning crystals over the stone posts.
				for j in range(7):
					var x:float=(j-3)*1.64
					var length:float=5.5-absf(j-3)*.83
					g.RegionArt.gem(g,relic,Vector3(x,2.-length*.5,0),.17,length,tint)
					g.ball(relic,Vector3(x,2.3,0),.26,BRASS)
				for s in [-1.,1.]:
					var arm:Node3D=g.box(relic,Vector3(5.7*s,0,0),Vector3(1.1,8,1.5),STONE)
					arm.rotation.z=s*.3
				g.box(relic,Vector3.UP*3,Vector3(10.8,.74,1.3),BRASS)
			2: # Broken arch with floating, violet keystones.
				for s in [-1.,1.]:
					for j in range(4):
						var wedge:Node3D=g.box(relic,Vector3(s*(6.2-j*1.22),float(j)*.91-2,0),Vector3(2.1,1.9,2.2),STONE)
						wedge.rotation.z=-s*(.21+j*.19)
					g.RegionArt.gem(g,relic,Vector3(s*4,2.8,0),.8,3.7,tint).rotation.z=-s*.49
				g.RegionArt.gem(g,relic,Vector3.UP*3.4,1.8,4.4,tint)
		# Low ruins at individually sampled elevations. The centre remains walkable.
		for j in range(6):
			var a:=TAU*j/6.+i*.35
			var offset:=Vector3(cos(a),0,sin(a))*8.8
			var base:=p+offset
			var post:Node3D=g.node(root,offset+Vector3.UP*(float(sample.call(base))-root.position.y))
			var h:=1.5+float((j*7+i)%4)*.72
			g.cylinder(post,Vector3.UP*.25,1.25,1.45,.5,STONE)
			g.cylinder(post,Vector3.UP*h*.5,.56,.82,h,STONE)
			g.cylinder(post,Vector3.UP*h,.73,.78,.23,BRASS)
			if j%2==0: g.RegionArt.gem(g,post,Vector3.UP*(h+.75),.4,1.55,tint)
		var label:Label3D=g.floating(root,Vector3.UP*3.6,NAMES[i],tint)
		label.visibility_range_end=38.
		for child in root.find_children("*","GeometryInstance3D",true,false):
			if child is not Label3D: child.visibility_range_end=420.
		nodes.append(root)
	return nodes

static func animate(nodes:Array,clock:float):
	for i in range(nodes.size()):
		if not is_instance_valid(nodes[i]): continue
		var relic:Node3D=nodes[i].get_node("Relic")
		relic.rotation.y=.21*i+sin(clock*.18+i)*.24
		relic.position.y=(8.5 if i==0 else 7.5 if i==1 else 9.5)+sin(clock*.71+i)*.35
