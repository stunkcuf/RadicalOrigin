extends RefCounted
## Original cartography station, portable field instrument and echo pylons.
## Meshes authored here use fixed server positions; quest cues are personal.
const Atlas=preload("res://realm_atlas.gd")
const BRASS=Color("#ceac72")
const STONE=Color("#405962")
const TEAL=Color("#93e3d6")
const GOLD=Color("#f3cc84")
const DIM=Color("#a6b7bf")

static func cartographer(g:Node)->Dictionary:
	var p:Vector3=Atlas.CARTOGRAPHER
	var n:Node3D=g.node(g.world,p)
	# A small cartography table with brass map edges and glowing topographic lines.
	var desk:Node3D=g.node(n,Vector3(1.65,0,1.0))
	for x in [-.76,.76]:
		for z in [-.48,.48]:
			g.cylinder(desk,Vector3(x,.43,z),.085,.12,.86,STONE)
	g.box(desk,Vector3(0,.9,0),Vector3(1.95,.15,1.28),BRASS)
	g.box(desk,Vector3(0,.99,0),Vector3(1.71,.035,1.05),Color("#233e4a"))
	for i in range(4):
		var line:MeshInstance3D=g.box(desk,Vector3(-.55+float(i)*.36,1.02,0),Vector3(.035,.02,.93),TEAL,true)
		line.rotation.y=.18*(-1 if i%2==0 else 1)
	for z in [-.31,.04,.37]:
		g.box(desk,Vector3(0,1.025,z),Vector3(1.40,.02,.033),TEAL,true)
	for x in [-.58,.05,.62]: g.RegionArt.gem(g,desk,Vector3(x,1.09,-.2),.065,.20,GOLD)
	# Twin arch struts stand behind the NPC and leave the survey ring open.
	for x in [-2.1,2.1]:
		g.cylinder(n,Vector3(x,1.6,-1.4),.12,.19,3.2,STONE)
		g.RegionArt.gem(g,n,Vector3(x,3.3,-1.4),.22,.62,TEAL)
	g.box(n,Vector3(0,3.05,-1.4),Vector3(4.6,.28,.45),BRASS)
	g.box(n,Vector3(0,2.88,-1.36),Vector3(3.5,.12,.24),TEAL,true)
	var actor:Node3D=g.FactionArt.create(g,p,1,"Mage",1,1)
	actor.rotation.y=PI*.25
	var label:Label3D=g.floating(actor,Vector3(0,3.35,0),"Cartographer Vey",GOLD)
	label.pixel_size=.005
	var ring:Node3D=g.ring(n,Vector3(0,.11,0),Atlas.REACH,GOLD)
	return {"actor":actor,"label":label,"ring":ring}

static func scout(g:Node)->Dictionary:
	var p:Vector3=Atlas.SCOUT
	var n:Node3D=g.node(g.world,p)
	# The Mitpal survey scout has a tripod and directional resonance receiver.
	var radio:Node3D=g.node(n,Vector3(1.65,0,.6))
	for i in range(3):
		var a:=TAU*float(i)/3
		g.FactionArt.segment(g,radio,Vector3(cos(a)*.55,.06,sin(a)*.55),Vector3(0,1.10,0),.058,.055,STONE)
	g.cylinder(radio,Vector3(0,1.15,0),.22,.25,.23,BRASS)
	g.RegionArt.gem(g,radio,Vector3(0,1.55,0),.22,.66,TEAL)
	g.ring(radio,Vector3(0,1.38,0),.42,TEAL)
	g.ring(radio,Vector3(0,1.91,0),.65,BRASS)
	var actor:Node3D=g.FactionArt.create(g,p,2,"Rogue",0,1)
	actor.rotation.y=PI*.54
	var label:Label3D=g.floating(actor,Vector3(0,3.5,0),"Scout Maelin",GOLD)
	label.pixel_size=.005
	var ring:Node3D=g.ring(n,Vector3(0,.11,0),Atlas.REACH,GOLD)
	var echoes:Array=[]
	for i in range(Atlas.POINTS.size()):
		var marker:Node3D=g.node(g.world,Atlas.POINTS[i])
		g.cylinder(marker,Vector3(0,.14,0),.48,.64,.28,STONE)
		g.cylinder(marker,Vector3(0,.59,0),.18,.32,.63,BRASS)
		# A compact triangular receiver distinguishes a survey from a tall signal.
		for j in range(3):
			var a:=TAU*float(j)/3
			var arm:MeshInstance3D=g.box(marker,Vector3(cos(a)*.40,.61,sin(a)*.40),Vector3(.10,.56,.10),STONE)
			arm.rotation.z=.20
		var active:Node3D=g.node(marker,Vector3.ZERO)
		g.RegionArt.gem(g,active,Vector3(0,1.11,0),.20,.64,TEAL)
		g.ring(active,Vector3(0,.075,0),Atlas.REACH,GOLD)
		var saved:Node3D=g.node(marker,Vector3.ZERO)
		g.RegionArt.gem(g,saved,Vector3(0,1.11,0),.16,.48,Color("#71978e"))
		g.ring(saved,Vector3(0,.08,0),.66,DIM)
		var plate:Label3D=g.floating(marker,Vector3(0,1.95,0),Atlas.NAMES[i],TEAL)
		plate.pixel_size=.0048
		echoes.append({"available":active,"saved":saved,"label":plate})
	return {"actor":actor,"label":label,"ring":ring,"echoes":echoes}

static func update_hub(g:Node,art:Dictionary,stage:int):
	if art.is_empty(): return
	g.animate_actor(art.actor,false,false)
	art.label.text="Cartographer Vey • "+("!" if stage==0 else "?" if stage==Atlas.READY else "Echo Atlas")
	art.label.modulate=GOLD if stage in [0,Atlas.READY] else DIM
	art.ring.visible=stage in [0,Atlas.READY]

static func update_field(g:Node,art:Dictionary,stage:int,phase:String):
	if art.is_empty(): return
	g.animate_actor(art.actor,false,false)
	art.label.text="Scout Maelin • "+("!" if stage==1 else "Survey")
	art.label.modulate=GOLD if stage==1 else DIM
	art.ring.visible=stage==1 and phase=="wilds"
	for i in range(art.echoes.size()):
		var item:Dictionary=art.echoes[i]
		var can:bool=Atlas.can_chart(stage,i) and phase!="wilds_defeat"
		var recorded:bool=(Atlas.mask(stage)&(1<<i))!=0
		item.available.visible=can
		item.saved.visible=not can
		item.label.text=Atlas.NAMES[i]+(" • chart" if can else " • recorded" if recorded else "")
		item.label.modulate=GOLD if can else DIM
		item.label.visible=can or (stage>=2 and stage<Atlas.COMPLETE and recorded)

static func compass(g:Node,parent:Node3D)->Node3D:
	# Original floating equipment badge: brass dial, three etched ticks and
	# cyan needle. Kept apart from the crown/rank and Pathfinder crystals.
	var n:Node3D=g.node(parent,Vector3(.72,1.65,-.22))
	n.name="WayfinderCompass"
	g.cylinder(n,Vector3.ZERO,.16,.16,.065,BRASS)
	g.cylinder(n,Vector3(0,.045,0),.135,.135,.025,STONE)
	g.box(n,Vector3(0,.07,-.022),Vector3(.035,.025,.22),TEAL,true)
	g.box(n,Vector3(0,.07,.08),Vector3(.025,.025,.05),GOLD,true)
	n.rotation.x=PI*.42
	return n
