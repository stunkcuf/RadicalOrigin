extends RefCounted
## Original short-lived combat meshes. These communicate an ability without
## changing damage, hit geometry, movement or the reward ledger.
static func effect(g:Node3D,p:Vector3,kind:String,duration:float)->Node3D:
	var root:Node3D=g.node(g.world,p)
	root.set_meta("skill_fx",kind)
	g.effects.append({"n":root,"t":duration})
	return root

static func pulse(g:Node3D,root:Node3D,radius:float,c:Color,duration:float,delay:=0.0,height:=.18):
	var r:Node3D=g.ring(root,Vector3(0,height,0),radius,c)
	r.scale=Vector3(.16,.5,.16)
	var t:=r.create_tween()
	if delay>0.0: t.tween_interval(delay)
	t.tween_property(r,"scale",Vector3(1.0,.5,1.0),duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

static func slash(g:Node3D,p:Vector3,yaw:float,c:Color,reverse:=false):
	var root:=effect(g,p,"slash",.25)
	root.rotation.y=yaw
	var surf:=SurfaceTool.new()
	surf.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(16):
		var u:float=float(i)/16.0
		var v:float=float(i+1)/16.0
		var points:Array[Vector3]=[]
		for t in [u,v]:
			var angle:float=lerpf(-1.22,1.22,t)
			var height:float=1.2+lerpf(-.3,.45,t if not reverse else 1.0-t)
			var width:float=.34*sin(t*PI)+.035
			points.append(Vector3(sin(angle)*1.88,height,-cos(angle)*1.88))
			points.append(Vector3(sin(angle)*(1.88-width),height-.09,-cos(angle)*(1.88-width)))
		for j in [0,1,2,1,3,2,2,1,0,2,3,1]: surf.add_vertex(points[j])
	surf.generate_normals()
	var ribbon:MeshInstance3D=g.mesh(root,surf.commit(),Vector3.ZERO,c,true)
	ribbon.scale=Vector3(.75,1,.75)
	ribbon.create_tween().tween_property(ribbon,"scale",Vector3(1.22,1,1.22),.22)

static func bolt(g:Node3D,from:Vector3,to:Vector3,c:Color):
	var root:=effect(g,from,"bolt",.23)
	g.ball(root,Vector3.ZERO,.16,c,true)
	for i in range(1,4):
		var tail:Vector3=(from-to).normalized()*float(i)*.17
		g.ball(root,tail,.12-float(i)*.018,c,true)
	root.create_tween().tween_property(root,"position",to,.18)

static func resonance(g:Node3D,p:Vector3,radius:float):
	var root:=effect(g,p,"resonance",.59)
	pulse(g,root,radius,Color("#78f2ff"),.42)
	pulse(g,root,radius*.86,Color("#cadfff"),.39,.10,.55)
	for i in range(9):
		var a:=float(i)*TAU/9
		var mote:Node3D=g.ball(root,Vector3(sin(a)*.5,.7,cos(a)*.5),.10,Color("#bdf5ff"),true)
		mote.create_tween().tween_property(mote,"position",Vector3(sin(a)*radius*.8,.35,cos(a)*radius*.8),.40)

static func earthshatter(g:Node3D,p:Vector3,radius:float):
	var root:=effect(g,p,"earthshatter",.80)
	pulse(g,root,radius,Color("#ffbd71"),.45)
	pulse(g,root,radius*.65,Color("#fff1ae"),.40,.08,.22)
	for i in range(12):
		var a:=float(i)*TAU/12
		var r:=radius*(.40+.19*float(i%3))
		var pos:=Vector3(sin(a)*r,-.55,cos(a)*r)
		var spine:Node3D=g.cylinder(root,pos,0,.26,.9+float(i%3)*.20,Color("#b67f4b"))
		spine.rotation.z=.30*sin(a)
		var t:=spine.create_tween()
		t.tween_property(spine,"position:y",.42,.16)
		t.tween_interval(.22)
		t.tween_property(spine,"position:y",-.75,.28)

static func astral(g:Node3D,p:Vector3,radius:float):
	var root:=effect(g,p,"astral",.72)
	pulse(g,root,radius,Color("#d8a7ff"),.48)
	var col:=Color("#e6c8ff")
	var shaft:Node3D=g.cylinder(root,Vector3(0,1.5,0),.10,.38,2.7,col,true)
	shaft.create_tween().tween_property(shaft,"scale",Vector3(.12,1,.12),.58)
	for i in range(8):
		var a:=TAU*float(i)/8
		var crystal:Node3D=g.box(root,Vector3(cos(a)*.32,1.4,sin(a)*.32),Vector3(.13,.52,.13),col,true)
		crystal.rotation.z=a
		crystal.create_tween().tween_property(crystal,"position",Vector3(cos(a)*radius*.8,.5,sin(a)*radius*.8),.55)

static func trail(g:Node3D,from:Vector3,to:Vector3,c:Color,kind:String):
	var root:=effect(g,from,kind,.37)
	for i in range(6):
		var t:float=float(i)/5
		var p:Vector3=from.lerp(to,t)-from
		var mote:Node3D=g.ball(root,p+Vector3(0,.72,0),.10+.12*t,c,true)
		mote.scale=Vector3(1.0,2.0,1.0)
		mote.create_tween().tween_property(mote,"scale",Vector3.ONE*.05,.32)

static func restoration(g:Node3D,p:Vector3,kind:String):
	var duration:=1.15 if kind=="sanctuary" else .72
	var root:=effect(g,p,kind,duration)
	var color:=Color("#f5ecac") if kind=="sanctuary" else Color("#a1f5b5")
	pulse(g,root,2.0 if kind=="sanctuary" else 1.35,color,duration*.65)
	for i in range(6):
		var a:=TAU*float(i)/6
		var mote:Node3D=g.ball(root,Vector3(cos(a)*.75,.25,sin(a)*.75),.10,color,true)
		var dest:Vector3=mote.position+Vector3(0,1.8,0)
		mote.create_tween().tween_property(mote,"position",dest,duration*.80)
	if kind=="sanctuary":
		pulse(g,root,1.55,Color("#b6ffcc"),.64,.05,1.1)

static func sunder(g:Node3D,p:Vector3,target:Vector3,yaw:float):
	slash(g,p,yaw,Color("#ffab68"))
	var root:=effect(g,target,"sunder",.48)
	pulse(g,root,1.5,Color("#ffc080"),.38)
	for i in range(7):
		var a:=float(i)*TAU/7
		var spark:Node3D=g.box(root,Vector3(0,1.15,0),Vector3(.08,.36,.08),Color("#ffe3ac"),true)
		spark.rotation.z=a
		spark.create_tween().tween_property(spark,"position",Vector3(sin(a)*1.15,.35,cos(a)*1.15),.40)

static func iron_guard(g:Node3D):
	var root:=effect(g,g.hero.position,"iron_guard",5.0)
	# Keep the shield visually attached to the player while moving.
	root.reparent(g.hero)
	var gold:=Color("#f4ca82")
	pulse(g,root,1.4,gold,.35)
	for i in range(6):
		var a:=float(i)*TAU/6
		var shield:Node3D=g.box(root,Vector3(sin(a)*1.05,1.0,cos(a)*1.05),Vector3(.12,.75,.13),gold,true)
		shield.rotation.z=-.25*sin(a)
		var t:=shield.create_tween().set_loops(5)
		t.tween_property(shield,"position:y",1.5,.50)
		t.tween_property(shield,"position:y",.9,.50)

static func frostbind(g:Node3D,p:Vector3):
	var root:=effect(g,p,"frostbind",.75)
	var ice:=Color("#9be8ff")
	pulse(g,root,1.7,ice,.5)
	for i in range(8):
		var a:=float(i)*TAU/8.0
		var shard:Node3D=g.box(root,Vector3(sin(a)*.8,.20,cos(a)*.8),Vector3(.13,.68,.13),ice,true)
		shard.rotation.z=.25*cos(a)
		shard.create_tween().tween_property(shard,"position:y",1.0,.28).set_trans(Tween.TRANS_BACK)

static func conduit_arc(g:Node3D,from:Vector3,to:Vector3):
	var root:=effect(g,from,"arc_chain",.40)
	var previous:=from
	for i in range(1,6):
		var point:=from.lerp(to,float(i)/5.0)
		if i<5: point.y+=.24 if i%2==0 else -.24
		var delta:=point-previous
		if delta.length()>.02:
			var link:Node3D=g.box(root,(previous+point)*.5-from,Vector3(.085,.085,delta.length()),Color("#b4adff"),true)
			link.look_at(point,Vector3.UP if absf(delta.normalized().y)<.99 else Vector3.RIGHT)
		previous=point
	var burst:Node3D=g.ball(root,to-from,.25,Color("#e5c9ff"),true)
	burst.create_tween().tween_property(burst,"scale",Vector3.ONE*2.2,.27)

static func venom_cut(g:Node3D,p:Vector3,target:Vector3,yaw:float):
	slash(g,p,yaw,Color("#9be77f"),true)
	var root:=effect(g,target,"venom",.62)
	pulse(g,root,1.0,Color("#9be77f"),.46)
	for i in range(6):
		var a:=float(i)*TAU/6
		var mote:Node3D=g.ball(root,Vector3(cos(a)*.25,1.15,sin(a)*.25),.10,Color("#aeef85"),true)
		mote.create_tween().tween_property(mote,"position",Vector3(cos(a)*.85,.28,sin(a)*.85),.52)

static func nightfall(g:Node3D,p:Vector3,target:Vector3,yaw:float):
	slash(g,p,yaw,Color("#b38aff"))
	slash(g,p,yaw+.35,Color("#eee3ff"),true)
	var root:=effect(g,target,"nightfall",.42)
	pulse(g,root,1.6,Color("#b38aff"),.30)
	for i in range(4):
		var a:=float(i)*TAU/4
		g.box(root,Vector3(cos(a)*.6,1.0,sin(a)*.6),Vector3(.10,.85,.10),Color("#c8a8ff"),true).rotation.z=a

static func judgment(g:Node3D,p:Vector3):
	var root:=effect(g,p,"judgment",.75)
	pulse(g,root,1.35,Color("#ffe4a4"),.44)
	var shaft:Node3D=g.cylinder(root,Vector3(0,1.7,0),.12,.18,3.4,Color("#fff1a8"),true)
	shaft.create_tween().tween_property(shaft,"scale",Vector3(.05,1,.05),.60)
	var seal:Node3D=g.ring(root,Vector3(0,1.7,0),.58,Color("#ffe7aa"))
	seal.rotation.x=PI*.5
	seal.create_tween().tween_property(seal,"position:y",.3,.60)

static func dawnfield(g:Node3D,p:Vector3,radius:float):
	var root:=effect(g,p,"dawnfield",4.25)
	g.ring(root,Vector3(0,.14,0),radius,Color("#96f4bf"))
	g.ring(root,Vector3(0,.16,0),radius*.90,Color("#f9e5a2"))
	for i in range(8):
		var a:=float(i)*TAU/8
		g.cylinder(root,Vector3(cos(a)*radius,.32,sin(a)*radius),.055,.09,.6,Color("#a6f3c5"),true)
	dawn_pulse(g,p,radius)

static func dawn_pulse(g:Node3D,p:Vector3,radius:float):
	var root:=effect(g,p,"dawn_pulse",.55)
	pulse(g,root,radius,Color("#d7ffe1"),.50)
	var beacon:Node3D=g.cylinder(root,Vector3(0,1.15,0),.12,.38,2.3,Color("#f3ffe1"),true)
	beacon.create_tween().tween_property(beacon,"scale",Vector3(.08,1,.08),.50)

# Realm alternate signature indicators. These are bounded visual effects,
# selected by the acknowledged snapshot action, never by speculative input.
static func bulwark_strike(g:Node3D,actor:Node3D,target:Vector3,yaw:float):
	var root:=effect(g,actor.position,"bulwark_strike",1.2)
	root.reparent(actor,true)
	var gold:=Color("#ffd18b")
	for i in range(5):
		var a:=TAU*float(i)/5.
		var pane:Node3D=g.box(root,Vector3(sin(a)*.88,1.2,cos(a)*.88),Vector3(.24,.72,.07),gold,true)
		pane.rotation.y=a
		pane.create_tween().tween_property(pane,"scale",Vector3(.1,.1,.1),1.1)
	var impact:=effect(g,target,"bulwark_impact",.32)
	impact.rotation.y=yaw
	pulse(g,impact,.7,gold,.24)

static func astral_lance(g:Node3D,from:Vector3,to:Vector3):
	var root:=effect(g,from,"astral_lance",.34)
	var span:=to-from
	if span.length()>.02:
		var beam:Node3D=g.box(root,span*.5,Vector3(.12,.12,span.length()),Color("#b6edff"),true)
		beam.basis=Basis.looking_at(span.normalized(),Vector3.UP if absf(span.normalized().y)<.98 else Vector3.RIGHT)
		beam.create_tween().tween_property(beam,"scale",Vector3(.06,.06,1),.29)
	var tip:Node3D=g.ball(root,Vector3.ZERO,.21,Color("#e4fcff"),true)
	tip.create_tween().tween_property(tip,"position",span,.15)
	var hit:Node3D=g.ball(root,span,.16,Color("#c6a4ff"),true)
	hit.create_tween().tween_property(hit,"scale",Vector3.ONE*2.4,.2).set_delay(.12)

static func opening_cut(g:Node3D,target:Vector3,yaw:float):
	var root:=effect(g,target,"opening_cut",.36)
	root.rotation.y=yaw
	for i in range(2):
		var mark:Node3D=g.box(root,Vector3(0,1.1,0),Vector3(.075,1.45,.09),Color("#e5b6ff") if i==0 else Color("#af78ed"),true)
		mark.rotation.z=.88 if i==0 else -.88
		mark.create_tween().tween_property(mark,"scale",Vector3(.08,.12,.08),.30)

static func radiant_pulse(g:Node3D,from:Vector3):
	var root:=effect(g,from,"radiant_pulse",.86)
	pulse(g,root,7.5,Color("#8ceeb0"),.58,0.,.15)
	pulse(g,root,1.8,Color("#fff2b0"),.38,.05,.42)
	for i in range(8):
		var a:=TAU*float(i)/8.
		var mote:Node3D=g.ball(root,Vector3(cos(a)*.6,.4,sin(a)*.6),.10,Color("#dcffd7"),true)
		mote.create_tween().tween_property(mote,"position",Vector3(cos(a)*3.,1.5,sin(a)*3.),.68)
