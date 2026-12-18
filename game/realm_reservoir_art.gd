extends RefCounted
## Original tidal waterworks; collision-matched columns and floodgate.
const R=preload("res://realm_reservoir.gd")
const STONE=Color("#41596a")
const BRASS=Color("#ad9161")
const COPPER=Color("#637f81")
const WATER=Color("#397f92")
const LIGHT=Color("#6ed9ef")
const GOLD=Color("#efca87")

static func create(g:Node)->Dictionary:
	var floor:MeshInstance3D=g.box(g.world,Vector3(0,-.24,0),Vector3(34,.48,50),STONE)
	g.ground_surface(floor,STONE,Color("#74848a"),1.5,true)
	for side in [-1,1]:
		g.box(g.world,Vector3(side*16.55,1.35,0),Vector3(1.1,2.7,50),STONE)
		g.box(g.world,Vector3(0,1.35,side*24.55),Vector3(34,2.7,1.1),STONE)
		g.box(g.world,Vector3(side*14.7,.035,0),Vector3(2.1,.07,48),WATER)
		g.box(g.world,Vector3(side*13.3,.06,0),Vector3(.15,.12,48),BRASS)
		for z in [-20,-10,0,10,20]:
			g.box(g.world,Vector3(side*16.4,3.15,z),Vector3(1.1,1.0,2.0),COPPER)
			g.RegionArt.gem(g,g.world,Vector3(side*16.35,3.88,z),.22,.70,LIGHT)
	for z in range(-22,24,2):
		g.box(g.world,Vector3(0,.055,z),Vector3(5.8,.11,1.85),Color("#8a9a98").darkened(.04*((z+22)%3)))
	for p in R.COLUMNS:
		var n:Node3D=g.node(g.world,p)
		g.cylinder(n,Vector3(0,.2,0),1.03,1.03,.4,STONE)
		g.cylinder(n,Vector3(0,2,0),.58,.89,3.6,COPPER)
		g.cylinder(n,Vector3(0,3.9,0),.91,.75,.38,BRASS)
		g.RegionArt.gem(g,n,Vector3(0,4.56,0),.26,.9,LIGHT)
	# Flood barrier spans the same entire boundary the server blocks.
	var flood:Node3D=g.node(g.world,Vector3(0,0,R.FLOOD_Z))
	g.box(flood,Vector3(0,5.4,0),Vector3(33,1.0,.9),STONE)
	for side in [-1,1]:
		g.box(flood,Vector3(side*15.7,2.65,0),Vector3(1.0,5.3,1.3),STONE)
	var gate:Node3D=g.node(flood,Vector3.ZERO)
	g.box(gate,Vector3(0,2.6,0),Vector3(32,5.2,.38),COPPER)
	for x in range(-15,16,2):
		g.box(gate,Vector3(x,2.6,.25),Vector3(.24,5.2,.23),BRASS)
	g.box(gate,Vector3(0,2.6,.28),Vector3(32,.24,.2),LIGHT,true)
	var title:Label3D=g.floating(flood,Vector3(0,6.2,0),"Floodgate • sealed",LIGHT)
	title.pixel_size=.0055
	var valves:Array=[]
	for i in range(2):
		var v:Node3D=g.node(g.world,R.VALVES[i])
		g.cylinder(v,Vector3(0,.25,0),.9,1.1,.5,STONE)
		g.cylinder(v,Vector3(0,.85,0),.43,.58,.9,BRASS)
		g.cylinder(v,Vector3(0,1.4,0),.76,.76,.25,COPPER)
		g.ring(v,Vector3(0,1.56,0),.7,BRASS)
		for j in range(4):
			var spoke:MeshInstance3D=g.box(v,Vector3(0,1.6,0),Vector3(1.4,.09,.10),BRASS)
			spoke.rotation.y=PI*j/4
		g.ring(v,Vector3(0,.07,0),R.USE_REACH,GOLD)
		var lit:Node3D=g.node(v,Vector3.ZERO)
		g.RegionArt.gem(g,lit,Vector3(0,1.95,0),.22,.65,LIGHT)
		lit.hide()
		var label:Label3D=g.floating(v,Vector3(0,2.9,0),"Pump "+str(i+1),GOLD)
		label.pixel_size=.0055
		valves.append({"lit":lit,"label":label})
	g.box(g.world,Vector3(0,.065,20),Vector3(22,.12,8),Color("#879d99"))
	g.box(g.world,Vector3(0,.14,R.SAFE_Z),Vector3(32,.06,.16),LIGHT,true)
	g.ring(g.world,R.CAMP+Vector3(0,.17,0),R.CAMP_REACH,LIGHT)
	g.floating(g.world,R.CAMP+Vector3(0,3.1,0),"Waystation • E return",LIGHT).pixel_size=.0052
	var engineer:Node3D=g.FactionArt.create(g,R.ENGINEER,1,"Mage",0)
	var elabel:Label3D=g.floating(engineer,Vector3(0,3.45,0),"Engineer Sola • !",GOLD)
	elabel.pixel_size=.0055
	g.ring(g.world,R.ENGINEER+Vector3(0,.13,0),R.USE_REACH,GOLD)
	# Raised northern tidal core identifies the boss chamber.
	g.cylinder(g.world,R.CHAMPION+Vector3(0,.1,0),4.4,4.7,.2,STONE)
	g.ring(g.world,R.CHAMPION+Vector3(0,.22,0),4.1,LIGHT)
	for side in [-1,1]:
		g.box(g.world,Vector3(side*5,2,-23.8),Vector3(1.5,4,1.0),COPPER)
		g.RegionArt.gem(g,g.world,Vector3(side*5,4.4,-23.8),.48,1.2,LIGHT)
	return {"gate":gate,"title":title,"valves":valves,"engineer":engineer,"elabel":elabel}

static func update(g:Node,art:Dictionary,frame:Dictionary):
	if art.is_empty(): return
	var state:int=frame.reservoir_state
	art.gate.visible=state in [R.READY,R.PUMPS]
	art.title.text="Floodgate • sealed" if art.gate.visible else "Floodgate • open" if state in [R.BOSS,R.VICTORY] else "Pressure lost"
	art.elabel.text="Engineer Sola • !" if state==R.READY else "Engineer Sola"
	g.animate_actor(art.engineer,false,false)
	for i in range(2):
		var v:Dictionary=art.valves[i]
		v.lit.visible=(int(frame.valve_mask)&(1<<i))!=0
		v.label.text="Valve %d • latched"%(i+1) if v.lit.visible else "Valve %d • E"%(i+1) if state==R.PUMPS and frame.guard_mask==3 else "Pump %d • guarded"%(i+1)
		v.label.modulate=LIGHT if v.lit.visible else GOLD

static func medallion(g:Node,parent:Node3D)->Node3D:
	var n:Node3D=g.node(parent,Vector3(.65,1.69,.13))
	n.name="TideglassMedallion"
	g.RegionArt.gem(g,n,Vector3.ZERO,.13,.34,LIGHT)
	var ring:MeshInstance3D=g.ring(n,Vector3.ZERO,.20,BRASS)
	ring.rotation.x=PI*.5
	return n
