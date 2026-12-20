extends RefCounted
## A voluntary detour to a fixed place. Never follow a recycled peer ID.
## Only accepted surface coordinates can survive a same-hero TLS retry.
const HOME=Vector3(0,0,11)
const OFFER_MS=45000
const MINT=Color("#60ffd9")
const SUN=Color("#ffcf72")
var pending:Dictionary={}
var target:Dictionary={}
var arrived_at:=-1
var lantern:Node3D

func offer(entry:Dictionary,who:int,now:int):
	# Called after Social.valid_event and the zone check.
	if entry.id==who or entry.zone!=0: return
	pending={"p":entry.p,"name":entry.name,"until":now+OFFER_MS}

func offer_home(entry:Dictionary,who:int,now:int):
	if entry.id==who: return
	pending={"p":HOME,"name":entry.name,"until":now+OFFER_MS,"home":true}

func available(now:int)->bool:
	return not pending.is_empty() and now<pending.until

func clear():
	target={}
	arrived_at=-1
	if is_instance_valid(lantern): lantern.queue_free()
	lantern=null

func choose(home:bool,now:int)->bool:
	if not home and not available(now): return false
	home=home or pending.get("home",false)
	clear()
	target={"p":HOME,"name":""} if home else {"p":pending.p,"name":pending.name}
	pending={}
	return true

func scout(p:Vector3):
	clear()
	target={"p":p,"name":"Map pin","scout":true}

func sync(surface:bool,me:Dictionary,now:int):
	if not available(now) or (not surface and not pending.get("home",false)): pending={}
	if target.is_empty(): return
	if not surface:
		arrived_at=-1
		if not target.name.is_empty(): clear()
		return
	if me.is_empty() or me.hp<=0 or me.p.distance_to(target.p)>4.:
		arrived_at=-1
	elif arrived_at<0: arrived_at=now
	elif now-arrived_at>=4000: clear()

func objective()->Dictionary:
	var home:bool=target.name.is_empty()
	var scouting:bool=target.get("scout",false)
	var line:="Meet at the Waystation" if home else "Reach the rally point"
	var note:="South plaza" if home else str(target.name).left(16)+"’s signal"
	if scouting:
		line="Reach your map pin"
		note="Your chosen destination"
	if arrived_at>=0:
		line="Map pin reached" if scouting else "At the Waystation" if home else "Rally point reached"
		note="Resuming your previous route"
	else: note+="   •   H   Cancel"
	return {"p":target.p,"line":line,"detail":note}

func draw_lantern(g,point:Vector3,visible:bool):
	if not visible:
		if is_instance_valid(lantern): lantern.hide()
		return
	if not is_instance_valid(lantern):
		lantern=g.node(g.world,point)
		lantern.name="StarLantern"
		g.ring(lantern,Vector3.UP*.12,2.,MINT)
		g.ring(lantern,Vector3.UP*.15,1.81,SUN)
		var crown:Node3D=g.node(lantern,Vector3.UP*3.25)
		crown.name="Crown"
		g.RegionArt.gem(g,crown,Vector3.ZERO,.34,1.22,MINT)
		for i in range(6):
			var spoke:Node3D=g.node(crown,Vector3.ZERO)
			spoke.rotation.y=TAU*i/6.
			var tip:Node3D=g.RegionArt.gem(g,spoke,Vector3(.68,.02,0),.105,.68,SUN)
			tip.rotation.z=-.52
			g.ball(spoke,Vector3(.52,-.58,0),.065,MINT,true)
		for side in [-1.,1.]:
			var orbit:Node3D=g.ring(crown,Vector3.ZERO,.94,MINT)
			orbit.rotation.z=side*.57
		g.floating(lantern,Vector3.UP*4.74,"Your map pin" if target.get("scout",false) else "Waystation   •   Meet here" if target.name.is_empty() else "Rally point",MINT)
	lantern.show()
	lantern.position=point
	var art:Node3D=lantern.get_node("Crown")
	art.rotation.y=g.clock*.74
	art.position.y=3.25+.16*sin(g.clock*2.8)
