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
