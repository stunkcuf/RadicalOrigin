extends RefCounted
## Heartwood Frontier: original forest trail, stone ward, camp and event art.
## The largest trunks share their exact server collision coordinates.
const F=preload("res://realm_frontier.gd")
const BARK=Color("#71554b")
const MOSS=Color("#536b4c")
const STONE=Color("#64756c")
const GOLD=Color("#e8ce8d")
const GREEN=Color("#a0e5a4")
const RED=Color("#ed815f")
const BLUE=Color("#83dfd0")

static func tree(g:Node,p:Vector3,h:float,seed_:int,solid:bool):
	var n:Node3D=g.node(g.world,p)
	var width:=F.TREE_RADIUS*.86 if solid else .45
	g.cylinder(n,Vector3(0,h*.38,0),width*.48,width,h*.76,BARK.darkened(float(seed_%3)*.06))
	for i in range(4):
		var a:=TAU*float(i)/4+float(seed_)*.63
		var dir:=Vector3(cos(a),0,sin(a))
		var root:Vector3=dir*width*1.35
		g.FactionArt.segment(g,n,Vector3(0,.74,0),root+Vector3(0,.10,0),width*.35,.07,BARK)
		var start:=Vector3(0,h*.5,0)
		var end:=dir*h*.24+Vector3(0,h*.84,0)
		g.FactionArt.segment(g,n,start,end,width*.25,.09,BARK)
		g.FactionArt.ellipsoid(g,n,end,Vector3(h*.25,h*.15,h*.22),MOSS.lightened(.08*i),false)
	g.FactionArt.ellipsoid(g,n,Vector3(0,h*.97,0),Vector3(h*.28,h*.20,h*.24),Color("#78966b"),false)
	if solid:
		for i in range(3):
			var a:=TAU*float(i)/3+seed_
			g.RegionArt.gem(g,n,Vector3(cos(a)*width*.8,.65,sin(a)*width*.8),.10,.32,Color("#aad6a4"),false)

static func create(g:Node)->Dictionary:
	var floor:MeshInstance3D=g.box(g.world,Vector3(0,-.28,0),Vector3(58,.56,66),Color("#687957"))
	g.ground_surface(floor,Color("#687957"),Color("#87956a"),1.65,true)
	# A continuous worn road runs from camp to the Heartwood ward. Forks
	# branch toward the three corrupted territories and their stone cairns.
	g.box(g.world,Vector3(0,.025,9.5),Vector3(4.6,.05,33),Color("#aea88a"))
	for i in range(7):
		for side in [-1,1]:
			var slab:MeshInstance3D=g.box(g.world,Vector3(side*(2+i*1.85),.041,1.8-i*1.45),Vector3(2.1,.08,1.35),Color("#a8ac90").darkened(.04*(i%3)))
			slab.rotation.y=side*.55
	for i in range(F.OBSTACLES.size()):
		tree(g,F.OBSTACLES[i],7.5+float(i%4)*.8,i,true)
	# Foreground trees are collision-matched; distant woods beyond the
	# movement boundary frame the clearing without invisible obstacles.
	for i in range(12):
		var z:float=-28.0+float(i)*5.1
		for side in [-1,1]:
			tree(g,Vector3(side*(29.7+float(i%2)*1.4),0,z),8.4+float(i%3),i+side+17,false)
	for i in range(9):
		tree(g,Vector3(-27+float(i)*6.4,0,-33.5),8.0+float(i%3)*1.4,40+i,false)
	# Moss, fern tufts, glowing mushrooms and flat boundary stones.
	for i in range(44):
		var x:float=(-1 if i%2==0 else 1)*(5.5+float((i*7)%21))
		var z:float=-28+float((i*13)%47)
		var p:=Vector3(x,.03,z)
		if F.OBSTACLES.any(func(v):return p.distance_to(v)<1.8) or F.HOMES.any(func(v):return p.distance_to(v)<2.8): continue
		for j in range(3):
			var blade:MeshInstance3D=g.box(g.world,p+Vector3((j-1)*.18,.19,0),Vector3(.075,.36+.08*j,.10),MOSS.lightened(.12*(j%2)))
			blade.rotation.z=(j-1)*.47
		if i%4==0: g.RegionArt.gem(g,g.world,p+Vector3(.28,.25,.12),.11,.38,BLUE,false)
	# Safe arrival camp with physical visual boundary, resting platform,
	# return beacon and watch shelter outside the event's attack space.
	g.box(g.world,Vector3(0,.03,25.4),Vector3(20,.06,10.8),Color("#869781"))
	for i in range(10):
		g.box(g.world,Vector3(-24.5+i*5.45,.060,F.SAFE_Z),Vector3(4.2,.055,.12),BLUE,true)
	var camp:Node3D=g.node(g.world,F.CAMP)
	g.ring(camp,Vector3(0,.1,0),F.CAMP_REACH,BLUE)
	for side in [-1,1]:
		g.cylinder(camp,Vector3(side*2.7,1.65,-.8),.32,.55,3.3,STONE)
		g.RegionArt.gem(g,camp,Vector3(side*2.7,3.48,-.8),.27,.80,BLUE)
	g.box(camp,Vector3(0,3.16,-.8),Vector3(6.1,.37,.55),Color("#9b875e"))
	g.floating(camp,Vector3(0,4.03,0),"Waystation • E return",BLUE).pixel_size=.0048
	for side in [-1,1]:
		var tent:Node3D=g.node(g.world,Vector3(side*8.6,0,27.2))
		for x in [-1.5,1.5]:
			for z in [-1.1,1.1]: g.cylinder(tent,Vector3(x,.98,z),.10,.18,1.96,BARK)
		for x in [-1,1]:
			var roof:MeshInstance3D=g.box(tent,Vector3(x*.84,2.15,0),Vector3(1.95,.12,2.8),Color("#c4c6a1"))
			roof.rotation.z=x*-.48
	var guide:Node3D=g.FactionArt.create(g,Vector3(-6,0,24),3,"Cleric",0,1)
	guide.rotation.y=PI*.65
	g.floating(guide,Vector3(0,3.4,0),"Trailkeeper Lira • Safe camp",BLUE).pixel_size=.005
	# Central original living ward: illuminated amber-green resonance crystal,
	# concentric engraved stone platforms, a named warden and state pillars.
	var heart:Node3D=g.node(g.world,F.HEART)
	g.cylinder(heart,Vector3(0,.12,0),4.0,4.15,.24,STONE)
	g.cylinder(heart,Vector3(0,.25,0),2.70,2.95,.25,Color("#91a48d"))
	for i in range(8):
		var a:=TAU*float(i)/8
		var p:=Vector3(cos(a)*3.35,.27,sin(a)*3.35)
		var mark:MeshInstance3D=g.box(heart,p,Vector3(.34,.08,.86),GOLD)
		mark.rotation.y=-a
	var states:Array=[]
	for color in [GREEN,RED,Color("#ec9a64"),GOLD,Color("#87979f")]:
		var state:Node3D=g.node(heart,Vector3.ZERO)
		g.RegionArt.gem(g,state,Vector3(0,1.60,0),.52,2.2,color)
		g.ring(state,Vector3(0,.41,0),2.6,color)
		for side in [-1,1]:
			g.RegionArt.gem(g,state,Vector3(side*2.3,.78,0),.20,.82,color)
		state.visible=states.is_empty()
		states.append(state)
	var label:Label3D=g.floating(heart,Vector3(0,3.35,0),"Heartwood ward",GOLD)
	label.pixel_size=.006
	var warden:Node3D=g.licensed_actor(F.WARDEN,"Mage",1.10)
	warden.rotation.y=PI*.24
	var warden_label:Label3D=g.floating(warden,Vector3(0,3.10,0),"Warden Elowen • !",GOLD)
	warden_label.pixel_size=.0053
	g.ring(g.world,F.WARDEN+Vector3(0,.115,0),F.USE_REACH,GOLD)
	for i in range(F.HOMES.size()):
		var cairn:Node3D=g.node(g.world,F.HOMES[i]+Vector3(0,0,-2.2))
		g.cylinder(cairn,Vector3(0,.12,0),.85,1.05,.24,STONE)
		g.RegionArt.gem(g,cairn,Vector3(0,.69,0),.23,1.03,Color("#bc9e72"),false)
	return {"states":states,"label":label,"warden":warden,"warden_label":warden_label,"guide":guide}

static func update(g:Node,art:Dictionary,frame:Dictionary):
	if art.is_empty(): return
	var state:int=frame.frontier_state
	for i in range(art.states.size()): art.states[i].visible=i==state
	art.label.text=["Ward • ready","Briar corruption","Colossus awakens","Grove restored","Ward recovering"][state]
	art.warden_label.text="Warden Elowen • "+("!" if state==F.READY else "Defend the grove" if F.active(state) else "Reforming")
	art.warden_label.modulate=GOLD if state==F.READY else BLUE
	g.animate_actor(art.warden,false,false)
	g.animate_actor(art.guide,false,false)

static func insignia(g:Node,parent:Node3D)->Node3D:
	var n:Node3D=g.node(parent,Vector3(-.68,1.65,-.22))
	n.name="HeartwoodInsignia"
	g.RegionArt.gem(g,n,Vector3.ZERO,.12,.36,GREEN)
	g.ring(n,Vector3(0,-.12,0),.19,GOLD)
	return n
