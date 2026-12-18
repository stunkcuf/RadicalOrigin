extends RefCounted
## Original Eldryth transit device: a common ancient ring with local stonework.
const POS=Vector3(-3,0,50.8)
const ARRIVAL=Vector3(0,0,48.2)
const COLOR=Color("#d8abff")

static func create(g:Node3D,index:int)->Node3D:
	var root:Node3D=g.node(g.world,POS)
	root.set_meta("waystone_region",index)
	var trim:Color=g.RegionArt.color(index,"trim")
	var stone:Color=g.RegionArt.color(index,"wall")
	var accent:Color=g.RegionArt.color(index,"light")
	g.cylinder(root,Vector3(0,.09,0),2.0,2.20,.18,trim)
	g.cylinder(root,Vector3(0,.26,0),1.62,1.75,.20,stone)
	g.ring(root,Vector3(0,.40,0),1.73,COLOR)
	g.cylinder(root,Vector3(0,.57,0),.58,.85,.45,trim)
	for side in [-1,1]:
		var column:Node3D=g.box(root,Vector3(side*1.16,1.68,0),Vector3(.44,2.62,.56),stone)
		column.rotation.z=-side*.18
		g.box(root,Vector3(side*1.06,1.24,-.32),Vector3(.13,.94,.07),accent,true)
		g.cylinder(root,Vector3(side*1.36,2.92,0),0,.34,.72,trim)
	var orbit:Node3D=g.node(root,Vector3(0,2.36,0))
	orbit.name="Orbit"
	var outer:Node3D=g.ring(orbit,Vector3.ZERO,1.12,COLOR)
	outer.rotation.x=PI/2
	var inner:Node3D=g.ring(orbit,Vector3.ZERO,.86,accent)
	inner.rotation=Vector3(PI*.35,PI*.25,.45)
	var crystal:Node3D=g.RegionArt.gem(g,root,Vector3(0,2.55,0),.38,1.26,COLOR)
	crystal.name="Core"
	for i in range(6):
		var a:float=i*TAU/6
		var tile:Node3D=g.box(root,Vector3(sin(a)*1.45,.41,cos(a)*1.45),Vector3(.31,.07,.23),accent,true)
		tile.rotation.y=a
	g.obstacles.append(Vector3(POS.x,1.47,POS.z))
	var title:Label3D=g.floating(root,Vector3(0,3.77,0),"Waystone",COLOR)
	title.visibility_range_end=23
	title.pixel_size=.0045
	return root
