extends RefCounted
## Original procedural art kits for the seven Eldryth regions.
## These structures are independent of campaign objective and save identifiers.
const THEMES = [
	{"settlement":"Tidewatch Refuge","wall":"#b7a38a","trim":"#503f34","roof":"#38667a","light":"#ffc576","ground":"#a89a72","shade":"#746e4d","paving":"#a6a092","sky":"#366c89","horizon":"#abc5c5","sun":"#ffe2a7","mist":"#9aadb0","density":0.005,"name":"coastal"},
	{"settlement":"Gaia's Crown","wall":"#c0ad88","trim":"#493d27","roof":"#366b43","light":"#ffe1a1","ground":"#5f7946","shade":"#374f35","paving":"#8f9477","sky":"#315e75","horizon":"#b1c6a2","sun":"#ffe2b0","mist":"#9bb4a2","density":0.008,"name":"forest"},
	{"settlement":"Relayhaven","wall":"#48596c","trim":"#26313e","roof":"#788da4","light":"#69eaff","ground":"#65717f","shade":"#34424f","paving":"#858e95","sky":"#243c63","horizon":"#8c9fb7","sun":"#d6e5ff","mist":"#8598a9","density":0.006,"name":"relay"},
	{"settlement":"Ashen Court","wall":"#50414f","trim":"#251f2b","roof":"#74475e","light":"#ff8995","ground":"#514756","shade":"#322e3c","paving":"#79646d","sky":"#383553","horizon":"#b47f98","sun":"#ffd0ba","mist":"#95798f","density":0.009,"name":"dusk"},
	{"settlement":"Luminara","wall":"#d1c8d9","trim":"#72728f","roof":"#7466b3","light":"#d4a9ff","ground":"#897b9e","shade":"#584a72","paving":"#b4a8c1","sky":"#504c90","horizon":"#dac4ec","sun":"#f0ddff","mist":"#a798c4","density":0.006,"name":"astral"},
	{"settlement":"Stonewake Bastion","wall":"#af8d62","trim":"#614d39","roof":"#6c8647","light":"#d4ec8c","ground":"#847a51","shade":"#574f37","paving":"#af9c75","sky":"#466d75","horizon":"#e3c49d","sun":"#ffdda0","mist":"#bea987","density":0.006,"name":"primal"},
	{"settlement":"Order's Threshold","wall":"#718295","trim":"#29384a","roof":"#c1b8a3","light":"#a7fff5","ground":"#596b7d","shade":"#293c4e","paving":"#879cad","sky":"#243752","horizon":"#89b3c4","sun":"#effbff","mist":"#829fae","density":0.006,"name":"order"}
]

static func palette(index:int)->Dictionary:
	return THEMES[clampi(index,0,THEMES.size()-1)]

static func color(index:int,key:String)->Color:
	return Color(palette(index)[key])

static func roof(g:Node3D,parent:Node3D,pos:Vector3,size:Vector3,col:Color):
	var m:=PrismMesh.new()
	m.size=size
	return g.mesh(parent,m,pos,col)

static func gem(g:Node3D,parent:Node3D,pos:Vector3,r:float,height:float,col:Color,glow:=true):
	var center:Node3D=g.node(parent,pos)
	g.cylinder(center,Vector3(0,0,0),0.0,r,height*.56,col,glow)
	g.cylinder(center,Vector3(0,-height*.55,0),r,0.0,height*.55,col.darkened(.12),glow)
	return center

static func trim_band(g:Node3D,parent:Node3D,y:float,width:float,depth:float,col:Color):
	g.box(parent,Vector3(0,y,0),Vector3(width,.16,depth),col)

static func building(g:Node3D,index:int,p:Vector3,variant:int,angle:float,scale_factor:=1.0):
	var hub:Node3D=g.node(g.world,p)
	hub.rotation.y=angle
	hub.scale=Vector3.ONE*scale_factor
	var stone:=color(index,"wall")
	var trim:=color(index,"trim")
	var accent:=color(index,"roof")
	var glow:=color(index,"light")
	var w:=5.4+float(variant%2)*.8
	var d:=4.8
	var h:=3.35+float(variant%3)*.44
	# A raised foundation anchors all buildings on the settlement's usable ground.
	g.box(hub,Vector3(0,.2,0),Vector3(w+.55,.4,d+.55),trim.lightened(.12))
	g.box(hub,Vector3(0,h*.5+.4,0),Vector3(w,h,d),stone)
	var front:float=d*.5+.035
	g.box(hub,Vector3(0,1.5,front),Vector3(1.45,2.45,.12),trim.darkened(.55))
	trim_band(g,hub,.52,w+.12,d+.12,trim)
	trim_band(g,hub,h+.36,w+.3,d+.3,trim)
	# Facade decoration faces the street. All openings are visual, not enterable rooms.
	for side in [-1,1]:
		g.box(hub,Vector3(side*(w*.5-.26),h*.5+.38,front),Vector3(.34,h,.22),trim)
		g.box(hub,Vector3(side*1.63,2.35,front+.07),Vector3(.94,1.15,.08),trim)
		g.box(hub,Vector3(side*1.63,2.35,front+.12),Vector3(.71,.83,.045),glow,true)
		g.box(hub,Vector3(side*1.63,2.35,front+.16),Vector3(.07,.86,.055),trim)
		g.box(hub,Vector3(side*1.63,2.35,front+.16),Vector3(.73,.07,.055),trim)
		g.box(hub,Vector3(side*.81,1.65,front+.1),Vector3(.16,2.7,.21),stone.lightened(.22))
		match index:
			0,1:
				g.box(hub,Vector3(side*(w*.5-.52),.95,front+.1),Vector3(.52,1.30,.22),trim)
				var brace:Node3D=g.box(hub,Vector3(side*(w*.5-.80),h*.72,front+.14),Vector3(.18,1.4,.18),trim)
				brace.rotation.z=side*.62
			2,6:
				g.box(hub,Vector3(side*(w*.5+.11),h*.56,0),Vector3(.37,h*.96,d*.82),accent)
				g.box(hub,Vector3(side*(w*.5+.33),h*.70,front-.3),Vector3(.13,h*.50,.16),glow,true)
			3:
				g.cylinder(hub,Vector3(side*(w*.5-.20),h*.62,front+.27),.18,.34,h*1.12,trim)
				g.cylinder(hub,Vector3(side*(w*.5-.20),h*1.27,front+.27),0,.39,1.15,accent)
			4:
				g.cylinder(hub,Vector3(side*(w*.5-.30),h*.60,front+.18),.18,.32,h*.95,stone.lightened(.13))
				gem(g,hub,Vector3(side*(w*.5-.30),h+1.12,front+.18),.28,.65,glow)
			5:
				g.box(hub,Vector3(side*(w*.5-.24),1.8,front+.21),Vector3(.61,2.9,.70),trim.lightened(.18))
				g.box(hub,Vector3(side*(w*.5-.24),3.1,front+.26),Vector3(.85,.34,.88),accent)
	# Architecture-specific roof silhouette.
	match index:
		0:
			roof(g,hub,Vector3(0,h+1.22,0),Vector3(w+.74,1.75,d+.75),accent)
			g.box(hub,Vector3(0,h+2.08,0),Vector3(.17,.14,d+.9),trim)
			g.box(hub,Vector3(-w*.31,h+1.8,-.65),Vector3(.65,1.65,.65),stone.darkened(.18))
		1:
			roof(g,hub,Vector3(0,h+1.82,0),Vector3(w+1.0,2.90,d+.95),accent)
			g.cylinder(hub,Vector3(0,h+3.36,0),0,.27,.8,glow)
			g.box(hub,Vector3(0,h+.44,front+.36),Vector3(w+.5,.17,.85),trim)
		2:
			g.box(hub,Vector3(0,h+.70,0),Vector3(w+.5,.62,d+.5),accent)
			g.box(hub,Vector3(0,h+1.4,0),Vector3(w*.72,.82,d*.72),stone.darkened(.22))
			for x in [-1.4,1.4]:
				g.cylinder(hub,Vector3(x,h+2.1,0),.36,.56,1.2,trim)
				g.cylinder(hub,Vector3(x,h+2.65,0),.28,.28,.20,glow,true)
			g.box(hub,Vector3(0,h+1.25,front-.25),Vector3(w*.76,.12,.16),glow,true)
		3:
			roof(g,hub,Vector3(0,h+2.12,0),Vector3(w+.35,3.45,d+.34),accent)
			for x in [-w*.35,w*.35]:
				g.cylinder(hub,Vector3(x,h+2.15,-.5),.27,.46,2.75,trim)
				g.cylinder(hub,Vector3(x,h+4.1,-.5),0,.39,1.2,accent)
			gem(g,hub,Vector3(0,h+1.65,front+.3),.31,.83,glow)
		4:
			g.cylinder(hub,Vector3(0,h+.62,0),w*.47,w*.57,.42,stone)
			g.cylinder(hub,Vector3(0,h+1.29,0),w*.31,w*.51,1.02,accent)
			g.cylinder(hub,Vector3(0,h+2.03,0),.40,w*.32,.74,stone)
			gem(g,hub,Vector3(0,h+3.08,0),.57,1.5,glow)
			trim_band(g,hub,h+.44,w+.68,d+.68,accent)
		5:
			for j in range(3):
				g.box(hub,Vector3(0,h+.68+float(j)*.44,0),Vector3(w+.50-j*.95,.44,d+.50-j*.86),stone.lightened(.06*j))
			for x in [-1.3,1.3]:
				g.cylinder(hub,Vector3(x,h+2.21,0),.38,.59,.82,accent)
			gem(g,hub,Vector3(0,h+2.66,0),.42,1.02,glow)
		6:
			g.box(hub,Vector3(0,h+.66,0),Vector3(w+.44,.54,d+.44),accent)
			g.cylinder(hub,Vector3(0,h+1.53,0),w*.27,w*.48,1.2,stone)
			g.cylinder(hub,Vector3(0,h+2.52,0),.54,w*.27,.95,trim)
			gem(g,hub,Vector3(0,h+3.51,0),.46,1.35,glow)
	var obstacle_radius:float=maxf(w,d)*.60*scale_factor
	g.obstacles.append(Vector3(p.x,obstacle_radius,p.z))
	hub.set_meta("art_kit",palette(index).name)
	return hub

static func banner(g:Node3D,index:int,p:Vector3,scale_factor:=1.0):
	var root:Node3D=g.node(g.world,p)
	root.scale=Vector3.ONE*scale_factor
	var trim:=color(index,"trim")
	var glow:=color(index,"light")
	var cloth:=color(index,"roof").lightened(.09)
	g.cylinder(root,Vector3(0,1.74,0),.07,.13,3.5,trim)
	g.box(root,Vector3(0,3.16,0),Vector3(1.28,.10,.10),trim)
	g.box(root,Vector3(0,2.47,.045),Vector3(1.03,1.32,.065),cloth)
	g.box(root,Vector3(0,2.91,.10),Vector3(.94,.09,.035),glow)
	g.box(root,Vector3(0,1.98,.10),Vector3(.94,.09,.035),glow)
	var mark:Node3D=g.box(root,Vector3(0,2.47,.108),Vector3(.39,.39,.044),glow)
	mark.rotation.z=PI/4
	g.cylinder(root,Vector3(0,.12,0),.34,.42,.24,trim)
	g.obstacles.append(Vector3(p.x,.30*scale_factor,p.z))

static func community_landmark(g:Node3D,index:int):
	# A culturally specific landmark draws the eye off the main quest road.
	var n:Node3D=g.node(g.world,Vector3(-11.5,0,31.0))
	var wall:=color(index,"wall")
	var trim:=color(index,"trim")
	var glow:=color(index,"light")
	var cap:=color(index,"roof")
	g.cylinder(n,Vector3(0,.15,0),1.72,1.90,.30,trim)
	match index:
		0: # Coastal signal tower.
			g.cylinder(n,Vector3(0,2.0,0),.73,1.15,3.7,wall)
			for j in range(3):
				g.cylinder(n,Vector3(0,.8+j*1.10,0),.9-j*.09,.98-j*.09,.19,trim)
			g.cylinder(n,Vector3(0,3.90,0),1.02,1.05,.25,trim)
			for j in range(4):
				var a:=TAU*j/4
				g.cylinder(n,Vector3(cos(a)*.66,4.40,sin(a)*.66),.12,.12,.95,trim)
			gem(g,n,Vector3(0,4.57,0),.35,.65,glow)
			g.cylinder(n,Vector3(0,5.32,0),0,1.12,1.20,cap)
		1: # A warden's ancient grove.
			g.cylinder(n,Vector3(0,2.4,0),.40,.64,4.7,trim)
			g.tree(n,6.3,cap)
			for j in range(5):
				var a:=TAU*j/5
				g.cylinder(n,Vector3(cos(a)*1.21,.58,sin(a)*1.21),.18,.30,.82,wall)
				gem(g,n,Vector3(cos(a)*1.21,1.16,sin(a)*1.21),.13,.37,glow,false)
		2: # Rotating-array silhouette around the relay's core.
			g.cylinder(n,Vector3(0,1.6,0),.58,.89,2.9,wall)
			g.cylinder(n,Vector3(0,3.14,0),1.05,.73,.40,trim)
			gem(g,n,Vector3(0,4.20,0),.55,1.25,glow)
			for i in range(3):
				var ring:Node3D=g.ring(n,Vector3(0,3.9,0),1.32+float(i)*.12,glow)
				ring.rotation=Vector3(PI*.36,TAU*i/3,PI*.27)
		3: # Remembrance monument, with paired antler-like finials.
			for side in [-1,1]:
				var column:Node3D=g.cylinder(n,Vector3(side*.88,1.95,0),.35,.54,3.65,wall)
				column.rotation.z=-side*.20
				var horn:Node3D=g.cylinder(n,Vector3(side*1.18,4.02,0),0,.38,1.62,trim.lightened(.31))
				horn.rotation.z=side*.40
			gem(g,n,Vector3(0,3.12,0),.44,1.65,glow)
		4: # Astral crystal and lit plinth.
			g.cylinder(n,Vector3(0,.7,0),1.22,1.55,.82,wall)
			for j in range(3):
				var a:=TAU*j/3
				gem(g,n,Vector3(cos(a)*.93,2.15,sin(a)*.93),.27,.92,glow)
			gem(g,n,Vector3(0,4.20,0),.73,2.50,glow)
			var ring:Node3D=g.ring(n,Vector3(0,3.50,0),1.25,glow)
			ring.rotation.z=.23
		5: # Buggane rune-stones arranged around the spirit well.
			for j in range(3):
				var a:=TAU*j/3
				var q:=Vector3(cos(a)*1.12,0,sin(a)*1.12)
				g.box(n,q+Vector3(0,1.8,0),Vector3(.66,3.2,.78),wall)
				g.box(n,q+Vector3(0,2.14,-.42),Vector3(.25,.85,.08),glow,true)
				g.cylinder(n,q+Vector3(0,3.67,0),0,.48,.8,trim)
			gem(g,n,Vector3(0,2.64,0),.39,1.25,glow)
		6: # Ordered ring-spire.
			g.cylinder(n,Vector3(0,2.09,0),.47,1.01,3.9,wall)
			for j in range(4):
				g.ring(n,Vector3(0,1.1+j*.76,0),1.13-j*.12,glow)
			gem(g,n,Vector3(0,4.76,0),.40,1.4,glow)
	g.obstacles.append(Vector3(n.position.x,1.96,n.position.z))
	n.set_meta("community_landmark",index)

static func settlement(g:Node3D,index:int):
	# Keep the central road and existing NPC coordinates clear.
	for side in [-1,1]:
		for i in range(3):
			var p:=Vector3(side*(17.0+float(i%2)*2.0),0,27.0+float(i)*12.0)
			building(g,index,p,i, -side*PI/2,1.14 if i==0 else 1.0)
		for i in range(2):
			var p:=Vector3(side*30.0,0,33.0+float(i)*14.0)
			building(g,index,p,i+1,-side*PI/2,1.18)
		banner(g,index,Vector3(side*7.4,0,24.8),.83)
		banner(g,index,Vector3(side*11.5,0,51),.95)
	community_landmark(g,index)
	var name_plate:Label3D=g.floating(g.world,Vector3(0,4.8,48),palette(index).settlement,color(index,"light"))
	name_plate.visibility_range_end=18
	name_plate.fixed_size=true
	name_plate.visibility_range_begin=6.0
	name_plate.pixel_size=.00072

static func fortification(g:Node3D,index:int)->Array[Node3D]:
	var lamps:Array[Node3D]=[]
	var wall:=color(index,"wall")
	var trim:=color(index,"trim")
	var roof_col:=color(index,"roof")
	var glow:=color(index,"light")
	for side in [-1,1]:
		for i in range(2):
			var x:float=side*(4.9+i*2.4)
			var p:=Vector3(x,0,g.SAFE_EDGE)
			g.box(g.world,p+Vector3(0,1.05,0),Vector3(2.4,2.1,.47),wall.darkened(.17))
			g.box(g.world,p+Vector3(0,2.07,0),Vector3(2.46,.22,.66),trim)
			g.box(g.world,p+Vector3(0,.40,0),Vector3(2.4,.21,.60),trim.lightened(.13))
			g.box(g.world,p+Vector3(0,1.24,.26),Vector3(.20,1.7,.14),trim.lightened(.06))
			if i%2==0:
				if index==2 or index==6:
					g.box(g.world,p+Vector3(0,1.52,.35),Vector3(.16,.7,.10),glow,true)
				elif index==4:
					gem(g,g.world,p+Vector3(0,2.63,0),.20,.55,glow)
				else:
					g.box(g.world,p+Vector3(0,2.38,0),Vector3(.55,.49,.72),wall.lightened(.06))
			g.obstacles.append(Vector3(x,1.14,g.SAFE_EDGE))
		var pier:Node3D=g.node(g.world,Vector3(side*3.65,0,g.SAFE_EDGE))
		g.box(pier,Vector3(0,1.66,0),Vector3(.75,3.32,.96),wall)
		g.box(pier,Vector3(0,.22,0),Vector3(1.02,.44,1.15),trim)
		g.box(pier,Vector3(0,3.25,0),Vector3(1.04,.27,1.12),trim)
		g.cylinder(pier,Vector3(0,3.77,0),.01,.64,1.02,roof_col)
		gem(g,pier,Vector3(0,3.05,.61),.14,.37,glow)
		g.obstacles.append(Vector3(side*3.65,.55,g.SAFE_EDGE))
	# No overhead crossbar: the third-person camera can pass through the gate.
	var plaque:Node3D=g.box(g.world,Vector3(-3.65,2.73,g.SAFE_EDGE+.55),Vector3(1.72,.44,.10),trim)
	var road_sign:Label3D=g.floating(plaque,Vector3(0,0,.07),"WILDERNESS",glow)
	road_sign.billboard=BaseMaterial3D.BILLBOARD_DISABLED
	road_sign.double_sided=false
	road_sign.pixel_size=.0017
	road_sign.visibility_range_end=26
	var plaza:MeshInstance3D=g.box(g.world,Vector3(0,.005,39),Vector3(14,.10,19),color(index,"paving"))
	g.ground_surface(plaza,color(index,"paving"),trim.lightened(.24),1.7,true)
	for side in [-1,1]:
		for z in [28,36,44,52]:
			var lamp:Node3D=g.node(g.world,Vector3(side*5.9,0,z))
			lamps.append(lamp)
			g.cylinder(lamp,Vector3(0,.14,0),.27,.35,.28,trim)
			g.cylinder(lamp,Vector3(0,1.20,0),.09,.13,2.25,trim)
			g.box(lamp,Vector3(0,2.41,0),Vector3(.31,.42,.31),glow,true)
			g.cylinder(lamp,Vector3(0,2.72,0),0,.42,.34,roof_col)
			g.obstacles.append(Vector3(side*5.9,.25,z))
	return lamps

static func ridge(g:Node3D,seed_value:int,p:Vector3,scale_v:Vector3,col:Color):
	# Irregular faceted mountain silhouette with multi-level rings.
	var rng:=RandomNumberGenerator.new()
	rng.seed=seed_value
	var tool:=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings:Array=[]
	for level in range(3):
		var values:Array[Vector3]=[]
		for i in range(9):
			var a:=TAU*float(i)/9.0
			var radius:=1.0-float(level)*.35
			values.append(Vector3(cos(a)*radius*rng.randf_range(.84,1.15),float(level)*.43+rng.randf_range(-.06,.08),sin(a)*radius*rng.randf_range(.84,1.15)))
		rings.append(values)
	for j in range(2):
		for i in range(9):
			var next:=(i+1)%9
			var a:Vector3=rings[j][i]
			var b:Vector3=rings[j][next]
			var c:Vector3=rings[j+1][i]
			var d:Vector3=rings[j+1][next]
			for v in [a,c,b,b,c,d]: tool.add_vertex(v)
	var summit:=Vector3(rng.randf_range(-.16,.16),1.14,rng.randf_range(-.18,.18))
	for i in range(9):
		for v in [rings[2][i],summit,rings[2][(i+1)%9]]: tool.add_vertex(v)
	tool.generate_normals()
	var shape:=tool.commit()
	var mesh:MeshInstance3D=g.mesh(g.world,shape,p,col)
	mesh.scale=scale_v
	return mesh

static func vista(g:Node3D,index:int):
	var t:=palette(index)
	var base:=color(index,"shade")
	for i in range(7):
		var z:float=-64+float(i)*19.0
		# The coast remains open on the east in the introductory region.
		for side in [-1,1]:
			if index==0 and side==1 and i>=2: continue
			var height:float=13+float((i*7+index*3)%9)*1.5
			ridge(g,1001+index*100+i*3+side,Vector3(side*(67+float(i%2)*11),-1,z),Vector3(16.0,height,18.0),base.darkened(.14))
	for i in range(7):
		var x:float=-81.0+i*27
		ridge(g,2001+index*100+i,Vector3(x,-2,-100-float(i%2)*12),Vector3(22,18+float((i+index)%4)*6,17),base.darkened(.25))
	# Enlarged original citadel and regional gate silhouettes at the northern horizon.
	var landmark:Node3D=g.node(g.world,Vector3(0,0,-78))
	var wall:=color(index,"wall")
	var trim:=color(index,"trim")
	var glow:=color(index,"light")
	for i in range(4):
		g.cylinder(landmark,Vector3(0,.7+float(i)*.95,0),10.5-i*1.7,11.0-i*1.7,.95,trim.lightened(.04*i))
	for i in range(6):
		var a:=TAU*float(i)/6
		var p:=Vector3(cos(a)*7.2,0,sin(a)*7.2)
		var h:=9.0+float(i%3)*2.2
		g.cylinder(landmark,p+Vector3(0,2.8+h*.5,0),.95,1.65,h,wall)
		g.cylinder(landmark,p+Vector3(0,2.8+h,0),1.34,1.34,.35,trim)
		g.cylinder(landmark,p+Vector3(0,2.8+h+1.25,0),0,1.15,2.5,color(index,"roof"))
		for side in [-1,1]:
			g.box(landmark,p+Vector3(side*.58,3.0+h*.52,1.0),Vector3(.18,h*.53,.16),glow,true)
	g.cylinder(landmark,Vector3(0,9.5,0),2.1,3.5,13.0,wall)
	g.cylinder(landmark,Vector3(0,16.1,0),2.55,2.55,.55,trim)
	g.cylinder(landmark,Vector3(0,18.0,0),.55,2.55,3.8,color(index,"roof"))
	gem(g,landmark,Vector3(0,21.5,0),.65,2.0,glow)
	g.beam=g.cylinder(landmark,Vector3(0,48,0),.36,.72,58,Color("#b9faff"),true)
	for i in range(3):
		g.ring(landmark,Vector3(0,5.3+float(i)*4.2,0),5.2-float(i)*.7,glow)

static func ecology(g:Node3D,index:int,n:Node3D,h:float,i:int,p:Vector3):
	var col:=color(index,"ground")
	match index:
		0:
			if i%3==0: g.tree(n,h*.95,Color("#758b51"))
			else: g.prop("rock_single_A" if i%2 else "rock_single_C",n,Vector3.ZERO,h*1.15,g.rng.randf_range(0,TAU))
		1:
			if i%4==0:
				g.tree(n,h*1.45+1.1,Color("#3b7648"))
			else:
				g.prop("tree_single_A" if i%3 else "tree_single_B",n,Vector3.ZERO,h*1.85,g.rng.randf_range(0,TAU))
		2,6:
			var metal:=color(index,"trim")
			var glow:=color(index,"light")
			g.box(n,Vector3(0,.2,0),Vector3(1.65,.4,1.65),metal)
			g.cylinder(n,Vector3(0,h*.52+.2,0),.47,.74,h,metal.lightened(.14))
			for side in [-1,1]:
				g.box(n,Vector3(side*.47,h*.55,.48),Vector3(.14,h*.68,.12),glow,true)
				var fin:Node3D=g.box(n,Vector3(side*.78,h*.48,0),Vector3(.28,h*.62,.83),metal.darkened(.16))
				fin.rotation.z=-side*.10
			g.cylinder(n,Vector3(0,h+.31,0),.62,.62,.23,color(index,"roof"))
			gem(g,n,Vector3(0,h+.88,0),.27,.71,glow)
		3:
			if i%3==0:
				g.cylinder(n,Vector3(0,h*.43,0),.08,.25,h*.86,Color("#392e35"))
				for j in range(3):
					var branch:Node3D=g.cylinder(n,Vector3(cos(j*2.1)*.37,h*.66,sin(j*2.1)*.37),.025,.12,h*.48,Color("#49383d"))
					branch.rotation=Vector3(sin(j*2.1)*.65,0,cos(j*2.1)*.65)
			else:
				g.stone(n,Vector3(0,h*.33,0),h*.64,Color("#3d394a"),Vector3(.68,1.05,.72))
		4:
			var glow:=color(index,"light")
			g.cylinder(n,Vector3(0,h*.42,0),.11,.27,h*.84,Color("#7a7394"))
			for j in range(3):
				var a:=float(j)*TAU/3
				gem(g,n,Vector3(cos(a)*h*.24,h*.82,sin(a)*h*.24),h*.17,h*.48,glow.lightened(.1*j),false)
			gem(g,n,Vector3(0,h*1.16,0),h*.18,h*.65,glow,true)
		5:
			if i%3==0:
				g.tree(n,h*.82+1.1,Color("#687e3f"))
			else:
				for j in range(3):
					g.box(n,Vector3(0,.32+float(j)*.58,0),Vector3(h*.58-j*.13,.58,h*.54-j*.13),color(index,"wall").darkened(j*.09))
				gem(g,n,Vector3(0,2.6,0),.20,.51,color(index,"light"),false)
	g.obstacles.append(Vector3(p.x,maxf(.78,h*.30),p.z))
