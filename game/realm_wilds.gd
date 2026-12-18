extends RefCounted
## Ashglass Verge: original field kit using server-owned site positions.
## Large solid obstacles share trial_sim pillar coordinates; other props are
## low ground decoration or outside the movement boundary.
const Sim=preload("res://trial_sim.gd")
const AtlasArt=preload("res://realm_atlas_art.gd")
const ASH=Color("#514957")
const BASALT=Color("#353545")
const BRASS=Color("#b89a70")
const EMBER=Color("#df8674")
const GOLD=Color("#fad181")
const LIGHT=Color("#86e6cd")

static func create(g:Node3D)->Dictionary:
	var floor:MeshInstance3D=g.box(g.world,Vector3(0,-.35,0),Vector3(40,.7,38),ASH)
	g.ground_surface(floor,ASH,Color("#7e6471"),1.2)
	# Beyond the movement boundary, irregular basalt outcrops create the
	# silhouette of a volcanic ravine rather than an enclosed arena wall.
	for side in [-1,1]:
		for i in range(9):
			var z:float=-21.0+i*5.2
			var h:float=5.0+float((i*7+side+9)%5)*1.7
			var rock:Node3D=g.node(g.world,Vector3(side*(19.0+.7*(i%3)),0,z))
			rock.rotation.y=i*.48
			var column:MeshInstance3D=g.cylinder(rock,Vector3(0,h*.5-1,0),1.45+(i%3)*.4,2.6,h,BASALT.lightened(.035*(i%4)))
			column.rotation.z=.10*side
			if i%2==0: g.RegionArt.gem(g,rock,Vector3(-side*1.9,.9,1.0),.48,2.0,EMBER)
	for i in range(8):
		var x:float=-18+i*5.2
		var h:float=7.0+float((i*3)%5)*1.8
		g.cylinder(g.world,Vector3(x,h*.5-1,-23),2.0,3.1,h,BASALT.lightened(.03*(i%3)))
	# A fractured, low causeway marks the path out from the party spawn.
	for i in range(15):
		var z:float=16.0-i*2.35
		var p:Vector3=Vector3(sin(i*.8)*.58,.025,z)
		var slab:MeshInstance3D=g.box(g.world,p,Vector3(3.5+(i%3)*.33,.05,1.85),Color("#80727a").darkened(.06*(i%3)))
		slab.rotation.y=sin(i*.63)*.13
	# Four terrain obstacles match the simulation collision radius exactly.
	for i in range(Sim.PILLARS.size()):
		var p:Vector3=Sim.PILLARS[i]
		var ruin:Node3D=g.node(g.world,p)
		g.cylinder(ruin,Vector3(0,.24,0),1.04,1.04,.48,BASALT)
		var stem:MeshInstance3D=g.cylinder(ruin,Vector3(0,1.7,0),.50,.88,3.1,BASALT.lightened(.13))
		stem.rotation.z=.08*(-1 if i%2==0 else 1)
		g.ring(ruin,Vector3(0,1.15,0),.79,BRASS)
		g.RegionArt.gem(g,ruin,Vector3(.15,3.3,0),.53,1.8,EMBER)
		for j in range(3):
			var angle:=TAU*j/3+i
			g.RegionArt.gem(g,ruin,Vector3(cos(angle)*.67,.54,sin(angle)*.67),.16,.65,Color("#8c586a"),false)
	# Scorched vegetation and small decorative chips never impede movement.
	for i in range(30):
		var x:float=(-1 if i%2==0 else 1)*(4.0+float((i*7)%11))
		var z:float=-17.0+float((i*13)%34)
		var p:=Vector3(x,.03,z)
		if Sim.WILD_SITES.any(func(site):return site.distance_to(p)<2.8): continue
		var tuft:Node3D=g.node(g.world,p)
		for j in range(3):
			var blade:MeshInstance3D=g.box(tuft,Vector3((j-1)*.18,.16,0),Vector3(.055,.32+.07*j,.06),Color("#ad7872"))
			blade.rotation.z=(j-1)*.30
	var camp:Node3D=g.node(g.world,Sim.WILD_CAMP)
	for side in [-1,1]:
		g.cylinder(camp,Vector3(side*3.4,.73,0),.20,.30,1.46,BASALT)
		g.RegionArt.gem(g,camp,Vector3(side*3.4,1.60,0),.20,.58,LIGHT)
	g.ring(camp,Vector3(0,.08,0),Sim.WILD_RETREAT_REACH,LIGHT)
	g.floating(camp,Vector3(0,2.25,0),"Walk south • E for town",LIGHT).pixel_size=.0048
	# Original arrival arch marks the individual return point.
	for side in [-1,1]:
		g.box(camp,Vector3(side*2.8,.20,.55),Vector3(.86,.40,.86),BASALT)
		g.RegionArt.gem(g,camp,Vector3(side*2.8,3.10,.55),.30,5.90,LIGHT)
	g.box(camp,Vector3(0,6.2,.55),Vector3(6.1,.20,.28),BRASS)
	for i in range(5): g.box(camp,Vector3((i-2)*.70,6.34,.55),Vector3(.20,.16,.29),LIGHT,true)
	# Each signal has three authoritative visual states: guarded, available,
	# and restored. The player can recover them in any order.
	var signals:Array=[]
	for i in range(Sim.WILD_SITES.size()):
		var n:Node3D=g.node(g.world,Sim.WILD_SITES[i])
		g.cylinder(n,Vector3(0,.12,0),1.38,1.6,.24,BASALT)
		g.cylinder(n,Vector3(0,.43,0),.66,.85,.55,BRASS)
		for j in range(3):
			var a:=TAU*j/3
			var arm:MeshInstance3D=g.box(n,Vector3(cos(a)*.97,.55,sin(a)*.97),Vector3(.50,.95,.26),BASALT.lightened(.18))
			arm.rotation.y=-a
		var states:Array=[]
		for color in [EMBER,GOLD,LIGHT]:
			var state:Node3D=g.node(n,Vector3.ZERO)
			g.RegionArt.gem(g,state,Vector3(0,1.62,0),.44,1.34,color)
			g.ring(state,Vector3(0,.09,0),Sim.USE_REACH,color)
			g.ring(state,Vector3(0,1.08,0),.71,color)
			if color==LIGHT:
				g.cylinder(state,Vector3(0,3.05,0),.10,.18,3.0,color,true)
				g.ring(state,Vector3(0,2.6,0),.82,color)
			state.visible=states.is_empty()
			states.append(state)
		var label:Label3D=g.floating(n,Vector3(0,2.9,0),Sim.WILD_NAMES[i],EMBER)
		label.pixel_size=.0055
		signals.append({"states":states,"label":label})
	return {"signals":signals,"atlas":AtlasArt.scout(g)}

static func update(g:Node,art:Dictionary,frame:Dictionary,who:int):
	if art.is_empty(): return
	var me:Dictionary=frame.players.get(who,{})
	if not me.is_empty(): AtlasArt.update_field(g,art.atlas,me.atlas,frame.phase)
	for i in range(art.signals.size()):
		var item:Dictionary=art.signals[i]
		var stage:=2 if (int(frame.wild_attuned)&(1<<i))!=0 else 1 if (int(frame.wild_defeated)&(1<<i))!=0 else 0
		for j in range(item.states.size()): item.states[j].visible=j==stage
		item.label.text=Sim.WILD_NAMES[i]+[" • guarded"," • attune"," • restored"][stage]
		item.label.modulate=[EMBER,GOLD,LIGHT][stage]
