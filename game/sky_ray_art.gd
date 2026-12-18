extends RefCounted
## Original Cutwater ray. Folded sail facets, luminous ocelli and a jointed tail.
const Event=preload("res://sky_ray.gd")
const INK=Color("#232047")
const SEA=Color("#175686")
const TEAL=Color("#12aab7")
const LIGHT=Color("#85fff3")
const GOLD=Color("#ffc255")
const ROSE=Color("#ff5075")

static func sail(g:Node,parent:Node3D,s:float)->Node3D:
	var wing:Node3D=g.node(parent,Vector3(s*1.7,0,0))
	var ribs:=[
		[0.,0.,4.,-5.9],[2.1,.28,3.5,-6.3],[5.,.86,2.3,-6.],
		[8.,1.18,.35,-5.7],[11.,1.12,-2.2,-5.9],[14.6,1.8,-6.4,-6.5]]
	var chord:=[0.,.062,.16,.48,.76,.91,1.]
	var colors:=[GOLD,INK,SEA,TEAL,SEA,INK]
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(ribs.size()-1):
		for j in range(chord.size()-1):
			st.set_color(colors[j].lightened(.06*(i%2)))
			for k in [0,1,3,0,3,2]:
				var r:Array=ribs[i+k%2]
				var t:float=chord[j+(k>>1)]
				st.add_vertex(Vector3(s*r[0],r[1]+sin(PI*t)*.64,lerpf(r[2],r[3],t)))
	st.generate_normals()
	var mat:=StandardMaterial3D.new()
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo=true
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	st.set_material(mat)
	var n:=MeshInstance3D.new()
	n.mesh=st.commit()
	wing.add_child(n)
	for i in range(1,5):
		var r:Array=ribs[i]
		g.FactionArt.ellipsoid(g,wing,Vector3(s*r[0],r[1]+.48,lerpf(r[2],r[3],.33)),Vector3(.59,.29,.91)*(1.-i*.11),LIGHT,true)
	return wing

static func build(g:Node,b:int,sample:Callable)->Dictionary:
	var root:Node3D=g.node(g.world,Event.center(b))
	var body:Node3D=g.node(root,Vector3.UP*9.)
	g.FactionArt.ellipsoid(g,body,Vector3(0,0,-.7),Vector3(3.9,1.48,6.4),INK)
	g.FactionArt.ellipsoid(g,body,Vector3(0,-.51,.2),Vector3(3.45,1.21,5.46),TEAL)
	g.FactionArt.ellipsoid(g,body,Vector3(0,.52,-.2),Vector3(3.5,1.21,5.44),SEA)
	var wings:Array=[]
	for s in [-1.,1.]:
		wings.append(sail(g,body,s))
		var horn:Node3D=g.node(body,Vector3(s*2.4,.02,5.))
		horn.rotation=Vector3(1.39,.34*s,0)
		g.cylinder(horn,Vector3.ZERO,.22,1.06,4.6,SEA)
		g.cylinder(horn,Vector3.UP*2.54,.03,.28,.87,GOLD,true)
		g.ball(body,Vector3(s*2.54,.04,3.91),.63,INK)
		g.ball(body,Vector3(s*2.64,.05,4.19),.46,GOLD,true)
		g.ball(body,Vector3(s*2.68,.08,4.41),.28,INK)
		for j in range(4):
			var gill:Node3D=g.FactionArt.ellipsoid(g,body,Vector3(s*1.97,-1.28,2.76-j*1.19),Vector3(1.04,.12,.19),LIGHT,true)
			gill.rotation.z=s*.24
			gill.rotation.y=s*-.24
	var tail:Array=[]
	var joint:Node3D=body
	for i in range(8):
		joint=g.node(joint,Vector3(0,0,-5. if i==0 else -1.66))
		var r:=1.07-.116*i
		g.FactionArt.ellipsoid(g,joint,Vector3(0,0,-.8),Vector3(r,.71*r,1.43),SEA if i%2 else TEAL)
		g.ball(joint,Vector3(0,-.64*r,-.84),.18,LIGHT,true)
		tail.append(joint)
	g.RegionArt.gem(g,joint,Vector3(0,0,-1.96),.44,1.7,GOLD)
	var anchors:Array=[]
	for i in range(3):
		var p:=Event.stake(b,i)
		var post:Node3D=g.node(root,p-root.position+Vector3.UP*float(sample.call(p)))
		g.cylinder(post,Vector3.UP*.29,.64,1.14,.94,INK)
		g.cylinder(post,Vector3.UP*.83,.51,.74,.38,SEA)
		var lock:Node3D=g.node(post,Vector3.UP*2.2)
		g.RegionArt.gem(g,lock,Vector3.ZERO,.46,1.79,ROSE)
		var halo:Node3D=g.ring(lock,Vector3.ZERO,.83,GOLD)
		halo.rotation.x=PI*.5
		for side in [-1.,1.]:
			var prong:Node3D=g.cylinder(lock,Vector3(.83*side,-.51,0),.038,.32,2.2,INK)
			prong.rotation.z=side*-.46
		var cord:Node3D=g.cylinder(root,Vector3.ZERO,.045,.096,1.,ROSE,true)
		anchors.append({"post":post,"lock":lock,"cord":cord})
	return {"root":root,"bend":b,"body":body,"wings":wings,"tail":tail,"anchors":anchors}

static func update(g:Node,art:Dictionary,pos:Vector3,word:int,sample:Callable):
	var b:=(word>>3)&3
	var m:=word&7
	var age:=(Event.FLIGHT-(word>>5))*.05 if m==7 else 0.
	var show:=pos.distance_squared_to(Event.center(b))<205.*205. and age<14.
	if art.has("ray") and (art.ray.bend!=b or not show):
		art.ray.root.queue_free()
		art.erase("ray")
	if not show: return
	if not art.has("ray"): art.ray=build(g,b,sample)
	var ray:Dictionary=art.ray
	var t:float=g.clock
	var previous:int=ray.get("mask",m)
	if previous!=m and pos.distance_to(Event.center(b))<Event.BANK_RADIUS:
		if m==0: g.tone(164,.3)
		elif m==7:
			g.tone(880,.34)
			g.tone(659,.42)
		else: g.tone(440 if m in [1,2,4] else 554,.23)
	ray.mask=m
	var body:Node3D=ray.body
	body.position=Vector3(age*age*.78,9.+sin(t*1.65)*.59+age*age*.48,cos(t*.75)*.8+age*2.)
	body.rotation.y=.19*sin(t*.69)+minf(1.57,age*.21)
	body.rotation.x=-minf(.43,age*.13)
	for j in range(2):
		ray.wings[j].rotation.z=(2*j-1)*(.27*sin(t*1.65-.83)+.05)
	for j in range(ray.tail.size()):
		ray.tail[j].rotation.y=.135*sin(t*1.9-j*.49)
		ray.tail[j].rotation.x=.073*cos(t*1.65-j*.62)
	for i in range(3):
		var a:Dictionary=ray.anchors[i]
		var intact:bool=(m&(1<<i))==0
		a.lock.visible=intact
		a.cord.visible=intact
		if not intact: continue
		a.lock.rotation.y=t*.8+i
		var start:Vector3=a.post.position+a.lock.position
		var delta:Vector3=body.position-start
		a.cord.position=start+.5*delta
		a.cord.quaternion=Quaternion(Vector3.UP,delta.normalized())
		a.cord.scale.y=delta.length()
