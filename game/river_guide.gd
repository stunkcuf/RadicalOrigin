extends RefCounted
## Neri is a local visual guide. The ray, its tethers, the river and personal
## ingredients are still owned by the simulation.
const Event=preload("res://sky_ray.gd")
const Dial=preload("res://sundial.gd")
const Art=preload("res://sky_ray_art.gd")
const HOME=Vector3(0,0,5)
const ROSE=Color("#ff957f")
const PEARL=Color("#fff2b0")
const INDIGO=Color("#44347c")

static func nearby(p:Vector3)->bool:
	return p.distance_squared_to(HOME)<=144.

static func goal(p:Vector3,line:String,detail:String)->Dictionary:
	return {"p":p,"line":line,"detail":detail}

static func rescue(word:int,pos:Vector3)->Dictionary:
	var bend:=(word>>3)&3
	var mask:=word&7
	if mask==7:
		return {"line":"The sky ray is free","detail":"The flock is moving upriver"}
	var post:=Event.stake(bend,Event.closest(bend,mask,pos))
	var near:=pos.distance_to(post)<=Event.REACH
	var count:=0 if not mask else 1 if mask in [1,2,4] else 2
	if pos.distance_to(Event.center(bend))>160. and not mask:
		return goal(post,"Follow Neri to the river","A young sky ray calls for help")
	var detail:="Cut three tethers   •   2 Aether for helpers"
	if mask: detail="%d / 3 cut   •   %d s left   •   Stay near the river"%[count,ceili((word>>5)*.05)]
	return goal(post,"E   Cut the tether" if near else "Reach the next rose crystal",detail)

static func boots(bits:int,pos:Vector3,forge:Vector3,reach:float)->Dictionary:
	if bits&Dial.BOOTS: return {"line":"Riverstride fitted","detail":"T   Return to the main story"}
	if Dial.ready(bits):
		return goal(forge,"E   Open Renn’s forge" if pos.distance_to(forge)<=reach else "Bring sunweave to Renn","4   Fit Riverstride at the forge")
	var detail:="Sunweave   %d / 2   •   "%Dial.count(bits)+("Memory held" if bits&Dial.MEMORY else "Find the Sundial")
	var point:=Dial.DIAL
	var best:=INF if bits&Dial.MEMORY else pos.distance_squared_to(point)
	for i in range(Dial.SITES.size()):
		if not Dial.available(bits,i): continue
		var gap:=pos.distance_squared_to(Dial.SITES[i])
		if gap<best:
			point=Dial.SITES[i]
			best=gap
	var action:="Touch the Sundial" if point==Dial.DIAL else "Gather sunweave"
	return goal(point,("E   " if pos.distance_to(point)<=Dial.REACH else "")+action,detail)

static func hatchling(g:Node)->Dictionary:
	var root:Node3D=g.node(g.world,HOME)
	root.name="Neri"
	var body:Node3D=g.node(root,Vector3.ZERO)
	g.FactionArt.ellipsoid(g,body,Vector3.ZERO,Vector3(.68,.42,.86),INDIGO)
	g.FactionArt.ellipsoid(g,body,Vector3(0,-.12,.12),Vector3(.62,.30,.79),ROSE)
	var wings:Array=[]
	for s in [-1.,1.]:
		var wing:Node3D=Art.sail(g,body,s)
		wing.position.x=s*.42
		wing.scale=Vector3(.113,.20,.129)
		wings.append(wing)
		var eye:=Vector3(s*.33,.065,.69)
		g.ball(body,eye,.165,PEARL,true)
		g.ball(body,eye+Vector3(.025*s,0,.10),.096,Art.INK)
		g.ball(body,eye+Vector3(0,.047,.181),.028,Color.WHITE,true)
		var ear:Node3D=g.RegionArt.gem(g,body,Vector3(s*.50,.31,.3),.106,.49,ROSE)
		ear.rotation.z=-s*.55
	var tail:Array=[]
	var joint:=body
	for i in range(5):
		joint=g.node(joint,Vector3(0,0,-.58 if not i else -.26))
		var radius:=.18-.026*i
		g.FactionArt.ellipsoid(g,joint,Vector3(0,0,-.13),Vector3(radius,radius,.25),INDIGO)
		tail.append(joint)
	g.RegionArt.gem(g,joint,Vector3(0,0,-.4),.12,.44,PEARL)
	var label:Label3D=g.floating(root,Vector3.UP*1.26,"R   Follow Neri",PEARL)
	preload("res://realm_vista.gd").readable_label(label)
	return {"root":root,"body":body,"wings":wings,"tail":tail,"label":label}

static func update(g:Node,art:Dictionary,me:Dictionary,goal_:Dictionary,active:bool,sample:Callable,dt:float):
	var pos:Vector3=me.p
	var tracking:bool=active and goal_.get("p") is Vector3
	var show:bool=me.hp>0 and (tracking or (not active and pos.distance_to(HOME)<38.))
	if not show:
		if art.has("neri"): art.neri.root.hide()
		return
	if not art.has("neri"): art.neri=hatchling(g)
	var n:Dictionary=art.neri
	var root:Node3D=n.root
	var body:Node3D=n.body
	var time:float=g.clock
	var at:=HOME
	var heading:=pos-HOME
	if tracking:
		heading=goal_.p-pos
		var dir:=heading.normalized()
		at=pos+dir*minf(heading.length(),6.7)+Vector3(-dir.z,0,dir.x)*1.8
		if heading.length()<4.: at=goal_.p+Vector3(2,0,.6)
	at.y=2.45+float(sample.call(at))
	var snap:=not root.visible or root.position.distance_to(at)>24.
	root.show()
	root.position=at if snap else root.position.lerp(at,1.-exp(-dt*5.))
	n.label.visible=not active and nearby(pos)
	body.position.y=.22*sin(time*2.5)
	if heading.length()>.12: body.rotation.y=lerp_angle(body.rotation.y,atan2(heading.x,heading.z),1.-exp(-dt*6.))
	body.rotation.x=.1*cos(time*2.5)
	for i in range(2): n.wings[i].rotation.z=(2*i-1)*(.42*sin(time*3.7)+.05)
	for i in range(n.tail.size()): n.tail[i].rotation.y=.18*sin(time*3.7-i*.54)
