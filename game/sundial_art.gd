extends RefCounted
const Dial=preload("res://sundial.gd")
const GOLD=Color("#ffd676")
const AQUA=Color("#68eeea")
const GRAPE=Color("#5b386d")

static func bloom(g:Node,p:Vector3)->Node3D:
	var n:Node3D=g.node(g.world,p)
	for level in range(3):
		for j in range(7):
			var stalk:Node3D=g.node(n,Vector3.UP*(level*.40+.32))
			stalk.rotation.y=TAU*j/7.+level*.4
			var blade:Node3D=g.node(stalk,Vector3(0,0,-[.83,.58,.36][level]))
			blade.rotation.x=-[1.18,.96,.55][level]
			var c:Color=[Color("#20685c"),Color("#f35d50"),GOLD][level]
			g.FactionArt.ellipsoid(g,blade,Vector3.ZERO,Vector3(.32,.83,.16)*(1.-level*.1),c)
	g.cylinder(n,Vector3.UP*.67,.14,.24,1.5,GRAPE)
	var hearts:Node3D=g.node(n,Vector3.UP*2.)
	hearts.name="Pollen"
	g.RegionArt.gem(g,hearts,Vector3.ZERO,.26,.89,GOLD)
	for i in range(7):
		var a:=float(i)*TAU/7.
		g.ball(hearts,Vector3(sin(a)*.67,.28*sin(a*3.),cos(a)*.67),.049,GOLD,true)
	return n

static func create(g:Node,sample:Callable)->Dictionary:
	var flowers:Array=[]
	for site in Dial.SITES:
		flowers.append(bloom(g,site+Vector3.UP*float(sample.call(site))))
	var n:Node3D=g.node(g.world,Dial.DIAL+Vector3.UP*float(sample.call(Dial.DIAL)))
	for i in range(3):
		g.cylinder(n,Vector3.UP*(.15+i*.28),1.6-i*.3,1.75-i*.3,.3,Color("#33465d"))
		g.ring(n,Vector3.UP*(.27+i*.28),1.58-i*.3,GOLD)
	var iris:Node3D=g.node(n,Vector3.UP*2.)
	g.RegionArt.gem(g,iris,Vector3.ZERO,.42,1.46,AQUA)
	for i in range(2):
		var loop:Node3D=g.ring(iris,Vector3.ZERO,.95+i*.21,AQUA if i==0 else GOLD)
		loop.rotation.x=PI*.5
		loop.rotation.y=i*1.3
	var sky:Node3D=g.node(n,Vector3.ZERO)
	for i in range(16):
		var a:=i*TAU/16.
		g.RegionArt.gem(g,sky,Vector3(3.2*cos(a),.5+i%4*.45,3.2*sin(a)),.098,.36,GOLD)
	return {"flowers":flowers,"iris":iris,"sky":sky}

static func update(art:Dictionary,me:Dictionary,t:float):
	for i in range(Dial.SITES.size()):
		var n:Node3D=art.flowers[i]
		n.visible=me.p.distance_squared_to(Dial.SITES[i])<220.*220. and Dial.available(me.glass,i)
		if n.visible:
			var motes:=n.get_node("Pollen") as Node3D
			motes.position.y=2.+sin(t*2.+i)*.16
			motes.rotation.y=t
	art.iris.rotation.y=sin(t*.76)*1.2
	art.iris.position.y=2.15+sin(t*1.6)*.17
	art.sky.visible=(me.glass&Dial.MEMORY)!=0
	art.sky.rotation.y=t*.36
	art.sky.position.y=.5+.5*sin(t*1.5)

static func stride(g:Node,hero:Node3D,t:float,moving:bool):
	var spark:=hero.get_node_or_null("Riverstride") as Node3D
	if not spark:
		spark=g.node(hero,Vector3.UP*.22)
		spark.name="Riverstride"
		for side in [-1.,1.]:
			for j in range(3):
				var vane:Node3D=g.node(spark,Vector3(side*(.48+.13*j),.09*j,.26+j*.2))
				vane.rotation.x=1.07
				g.RegionArt.gem(g,vane,Vector3.ZERO,.078,.57,GOLD if j==0 else AQUA)
	spark.position.y=.22+sin(t*6.)*.07
	spark.scale=Vector3.ONE*(1. if moving else .72)
