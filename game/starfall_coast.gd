extends RefCounted
## Starfall Coast. The tidal flats are shallow enough to wade across.
## Ashglass sits level inside the basalt caldera, with a south-facing mouth.
const Sim=preload("res://trial_sim.gd")
const Vista=preload("res://realm_vista.gd")
const JADE=Color("#477f76")
const PEARL=Color("#ecdfbb")
const ROCK=Color("#39465b")
const GOLD=Color("#ca9042")
const LIGHT=Color("#75ffed")
const SHELF=Vector3(-134,0,46)

static func elevation(p:Vector3)->float:
	var q:=p-Sim.VERGE
	var cliff:=smoothstep(0,11,maxf(absf(q.x)-21,absf(q.z+3)-23))
	var shore:=p.distance_to(SHELF)+sin(p.x*.18)*4+cos(p.z*.25)*2
	var hill:=2.8+1.9*sin(.095*p.x+.042*p.z)+1.3*cos(.17*p.z)
	var ramp:=smoothstep(29,46,shore)
	var ridge:=smoothstep(37,69,-p.z)*7.5+smoothstep(161,186,-p.x)*5.5
	var crest:=smoothstep(2,12,absf(p.z-8))*cliff
	return lerpf(-.65,1.1+hill*crest+ridge,ramp)*cliff*smoothstep(6,14,p.distance_to(Sim.PASSES[1]))

static func dye(p:Vector3,y:float)->Color:
	var c:=Color("#dbc488").lerp(Color("#4e9681"),smoothstep(.4,2.5,y))
	c=c.lerp(Color("#577e93"),smoothstep(5,11,y))
	return c.lerp(Color("#76596a"),1.-smoothstep(16,34,p.distance_to(Sim.VERGE)))

# Suspended remnants of an aqueduct. Water pours through the broken channels.
static func island(g:Node,p:Vector3,r:float,falls:bool):
	var base:Node3D=g.node(g.world,p)
	g.cylinder(base,Vector3.DOWN*r*.56,r,.18*r,r*1.12,ROCK)
	g.cylinder(base,Vector3.UP*.18,r*1.04,r,.46,JADE)
	g.cylinder(base,Vector3.DOWN*r*.18,r*.92,r*.86,.28,GOLD)
	for j in range(6):
		var dir:=Vector3(cos(j*1.047),0,sin(j*1.047))
		var h:=r*(.44+.26*(j%3))
		g.cylinder(base,dir*r*.66-Vector3.UP*h*.52,r*.27,.08,h,ROCK.lightened(.05*j))
	if falls:
		for offset in [-1.7,0.,1.7]:
			var start:=p+Vector3(offset,0,r*.98)
			Vista.water(g,Vector3(start.x,p.y*.5-.1,start.z),Vector3(1.67,p.y+.55,.38),true,true)
			g.cylinder(g.world,Vector3(start.x,-.21,start.z),1.55,2.1,.18,Color("#a4fff2"),true)
		for side in [-1,1]:
			var a:=Vector3(side*r*.58,0,0)
			g.cylinder(base,a+Vector3.UP*3,.66,.86,6,PEARL)
			g.cylinder(base,a+Vector3.UP*6,1.,1.,.38,GOLD)
			g.RegionArt.gem(g,base,a+Vector3.UP*8,.82,3.8,LIGHT)
		g.box(base,Vector3.UP*5.5,Vector3(r*1.2,.7,1.6),PEARL)
	else:
		g.RegionArt.gem(g,base,Vector3.UP*r*.68,r*.31,r*1.5,LIGHT)

static func span(g:Node,center:Vector3,r:float,turn:float):
	var parent:Node3D=g.node(g.world,center)
	parent.rotation.y=turn
	for j in range(19):
		var a:=PI*(float(j)+.5)/19.
		var dir:=Vector3(cos(a),sin(a),0)
		var stone:Node3D=g.box(parent,dir*r,Vector3(1.65,r*.171,2.25),PEARL if j%4 else GOLD)
		stone.rotation.z=a
		var strip:Node3D=g.box(parent,dir*(r-.89),Vector3(.18,r*.14,2.32),LIGHT,true)
		strip.rotation.z=a
	g.RegionArt.gem(g,parent,Vector3.UP*(r-2.5),.83,3.5,LIGHT)

static func create(g:Node):
	island(g,Vector3(-145,14,44),6.6,true)
	island(g,Vector3(-157,20,48),3.7,false)
	island(g,Vector3(-115,10,32),3.,false)
	island(g,Vector3(-178,21,-18),5.,false)
	span(g,Vector3(-144,-.4,46),16,.05)
	span(g,Vector3(-112,-.45,43),10,1.42)
	# Low luminous markers punctuate the submerged road. No deep-water trap.
	for j in range(18):
		var pos:=Vector3(-133+sin(j*.41)*5,0,21+j*2.55)
		var slab:Node3D=g.box(g.world,pos+Vector3.DOWN*.34,Vector3(3.9,.16,2.12),Color("#69868e"))
		slab.rotation.y=cos(j*.41)*.51
		if j%3==0:
			for side in [-1,1]:
				var a:=pos+Vector3(side*2.55,.36,0)
				g.cylinder(g.world,a,.21,.35,1.6,ROCK)
				g.RegionArt.gem(g,g.world,a+Vector3.UP*1.1,.28,1.1,LIGHT)
	# Solid visual rim around the server-owned south entrance, leaving a gap.
	for side in [-1,1]:
		for j in range(5):
			var h:=3.5+float((j*3)%5)
			var a:=Sim.VERGE+Vector3(side*(6.+3.22*j),h*.5-1,17.8)
			g.cylinder(g.world,a,1.8,2.45,h,ROCK.lightened(j*.035))
			g.RegionArt.gem(g,g.world,a+Vector3.UP*h*.5,.4,1.5,Color("#ffa365"))
