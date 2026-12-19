extends RefCounted
## Session-only navigation. Never infer a character's identity from a display
## name, write to their survey, or retain a last-known position across zones.
const MINT=Color("#65ffd0")
var peer:=0
var manual:=false
var beacon:Node3D

func reset():
	peer=0
	manual=false
	if is_instance_valid(beacon): beacon.queue_free()
	beacon=null

func sync(roster:Dictionary,who:int):
	if not roster.has(who):
		reset()
		return
	if peer and not roster.has(peer):
		peer=0
		manual=true # don't silently redirect to a different player
	if peer==0 and not manual and roster.size()==2:
		for id in roster:
			if id!=who: peer=id

func choose(id:int,roster:Dictionary,who:int):
	if id==who or not roster.has(id): return
	manual=true
	peer=0 if peer==id else id

func cycle(roster:Dictionary,who:int):
	var ids:=roster.keys()
	ids.erase(who)
	if ids.is_empty(): return
	ids.sort()
	var index:=ids.find(peer)+1
	peer=ids[index] if index<ids.size() else 0
	manual=true

static func facing(origin:Vector3,target:Vector3,previous:float)->float:
	var delta:=target-origin
	if delta.length_squared()<.01: return previous
	return atan2(-delta.x,-delta.z)

static func metres(distance:float)->String:
	return "%.1f km"%(distance/1000.) if distance>=1000. else "%d m"%roundi(distance)

# Single floating twin-star over the chosen avatar, separate from the rig
# so it stays upright through knockdowns and follows terrain interpolation.
func update(g,roster:Dictionary,actors:Dictionary,who:int,stalled:bool):
	if stalled or not peer or not roster.has(peer) or not roster.has(who) or not actors.has(peer) or roster[peer].p.distance_to(roster[who].p)>58.:
		if is_instance_valid(beacon): beacon.hide()
		return
	if not is_instance_valid(beacon):
		beacon=g.node(g.world,Vector3.ZERO)
		beacon.name="TwinStar"
		var backing:Node3D=g.cylinder(beacon,Vector3(0,0,-.16),.52,.52,.065,Color("#0d2437"))
		backing.rotation.x=PI*.5
		var halo:Node3D=g.ring(beacon,Vector3(0,0,-.13),.51,Color("#1baf96"))
		halo.rotation.x=PI*.5
		for side in [-1,1]:
			var wing:Node3D=g.node(beacon,Vector3(side*.22,0,0))
			wing.rotation.z=-side*.72
			g.RegionArt.gem(g,wing,Vector3.ZERO,.104,.39,MINT)
			g.RegionArt.gem(g,wing,Vector3(side*.176,.16,0),.063,.24,Color("#c9fff1"))
		g.RegionArt.gem(g,beacon,Vector3(0,-.18,0),.085,.27,Color("#fcdb94"))
	beacon.show()
	var down:bool=roster[peer].hp<=0
	beacon.position=actors[peer].position+Vector3.UP*((2.0 if down else 4.20)+.078*sin(g.clock*3.))
	beacon.rotation.y=g.cam.rotation.y
	beacon.scale=Vector3.ONE*clampf(g.cam.global_position.distance_to(beacon.global_position)*.06,1.,2.1)
