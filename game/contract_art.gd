extends RefCounted
## Original regional field equipment and memorials. Colors indicate an optional
## objective rather than a main-story fragment (gold).
const R=preload("res://region_art.gd")
const F=preload("res://faction_art.gd")
const COL=Color("#a9c7ff")

static func make(g:Node3D,index:int,id:int,p:Vector3)->Node3D:
	var n:Node3D=g.node(g.world,p)
	var col:=COL
	var trim:=R.color(index,"trim")
	var wall:=R.color(index,"wall")
	match index:
		1:
			# Seedling cradled by carved roots and stone ward.
			g.cylinder(n,Vector3(0,.14,0),.88,1.05,.28,wall)
			g.cylinder(n,Vector3(0,.65,0),.34,.59,.84,trim)
			R.gem(g,n,Vector3(0,1.16,0),.30,.75,Color("#8ee3a0"),true)
			for j in range(4):
				var a:=TAU*j/4.0
				F.segment(g,n,Vector3(cos(a)*.74,.30,sin(a)*.74),Vector3(cos(a)*.33,1.36,sin(a)*.33),.12,.055,Color("#74604a"))
				F.ellipsoid(g,n,Vector3(cos(a)*.56,1.18,sin(a)*.56),Vector3(.18,.10,.26),Color("#5c9a61"))
		2:
			# Relay terminals: three circuit-specific luminous glyphs.
			g.box(n,Vector3(0,.14,0),Vector3(1.45,.28,1.25),trim)
			g.box(n,Vector3(0,.94,0),Vector3(.94,1.45,.75),wall)
			var screen:Node3D=g.box(n,Vector3(0,1.60,.10),Vector3(1.02,.42,.86),trim)
			screen.rotation.x=-.28
			g.box(screen,Vector3(0,.225,0),Vector3(.82,.045,.60),col,true)
			for j in range(id+1):
				g.box(n,Vector3(-.27+j*.26,1.10,.40),Vector3(.16,.25,.06),col,true)
			for side in [-1,1]:
				g.box(n,Vector3(side*.53,.91,0),Vector3(.14,.98,.64),trim.lightened(.22))
		3:
			# Ancient remembrance standing stones with name tablets.
			g.cylinder(n,Vector3(0,.14,0),.85,1.0,.28,trim)
			g.box(n,Vector3(0,1.0,0),Vector3(.76,1.72,.65),wall)
			g.cylinder(n,Vector3(0,2.03,0),0,.53,.42,trim)
			g.box(n,Vector3(0,1.20,.36),Vector3(.50,.70,.08),trim.lightened(.28))
			for j in range(3):
				g.box(n,Vector3(0,1.40-j*.18,.415),Vector3(.31-j*.045,.054,.035),col,true)
			R.gem(g,n,Vector3(0,2.38,0),.15,.47,R.color(index,"light"),true)
		4,6:
			# Defense objective: a levitating core above a radial capacitor platform.
			g.cylinder(n,Vector3(0,.15,0),1.43,1.53,.30,trim)
			g.cylinder(n,Vector3(0,.58,0),.84,1.19,.58,wall)
			var crystal:Node3D=R.gem(g,n,Vector3(0,2.00,0),.47,1.63,col,true)
			for j in range(3):
				var a:=TAU*j/3.0
				g.cylinder(n,Vector3(cos(a)*1.10,1.04,sin(a)*1.10),.15,.24,1.65,wall)
				R.gem(g,n,Vector3(cos(a)*1.10,1.99,sin(a)*1.10),.15,.52,col,true)
			var orbit:Node3D=g.ring(n,Vector3(0,1.87,0),.99,col)
			orbit.rotation=Vector3(.38,0,.28)
			n.set_meta("contract_spin",crystal)
		5:
			# Stone aid post with provision shelves and rune sign.
			g.box(n,Vector3(0,.17,0),Vector3(2.0,.34,1.35),trim)
			for x in [-.75,.75]:
				g.box(n,Vector3(x,.92,0),Vector3(.19,1.6,1.10),wall)
			g.box(n,Vector3(0,.86,0),Vector3(1.72,.17,1.04),Color("#8b6e4d"))
			for x in [-.42,.42]:
				g.box(n,Vector3(x,1.10,.03),Vector3(.58,.34,.62),Color("#bb9671"))
				g.box(n,Vector3(x,1.10,.36),Vector3(.10,.35,.04),trim)
			g.box(n,Vector3(0,1.68,0),Vector3(2.04,.18,1.40),wall)
			R.gem(g,n,Vector3(0,1.96,0),.17,.48,col,true)
	n.set_meta("contract_site",id)
	return n
