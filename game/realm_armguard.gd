extends RefCounted
## Earned independent armguard, projected only from authoritative lifetime
## expedition/defense counters. No new data or protocol field is required.
const BUILD=3058
const NAMES=["Travel wraps","Ashglass Bracer","Concord Bracer"]
const COLORS=[Color("#687884"),Color("#dfa46f"),Color("#83e4d7")]
const GUARD=[.85,.95,1.05]
const PATH="Rig/ArmL"

static func tier(p:Dictionary)->int:
	if int(p.get("expeditions",0))<1: return 0
	return 2 if int(p.get("heartwood",0))>0 or int(p.get("tidal",0))>0 else 1

static func guard(p:Dictionary)->float:
	return GUARD[tier(p)]

static func requirement(p:Dictionary)->String:
	match tier(p):
		0: return "Complete Ashglass once to earn the Ashglass Bracer."
		1: return "Defend Heartwood or conquer Tideglass to earn the Concord Bracer."
	return "Concord Bracer earned. Your relic, chest and weapon remain independent."

static func route(p:Dictionary)->String:
	return ["ashglass","heartwood",""][tier(p)]

# Original joint-space equipment. The left forearm of all five authored
# peoples is at y=-.25..-.53; the glove begins at -.55. Keep the cuff and
# plates inside that interval, clear of shoulders, glove and weapon grip.
static func equip(g:Node3D,actor:Node3D,rank_:int):
	var arm:=actor.get_node_or_null(PATH) as Node3D
	if arm==null or rank_<0 or rank_>2 or int(arm.get_meta("armguard_tier",-1))==rank_: return
	arm.set_meta("armguard_tier",rank_)
	var old:=arm.get_node_or_null("EarnedArmguard")
	if old!=null: old.free()
	if rank_==0: return
	var cuff:=Node3D.new()
	cuff.name="EarnedArmguard"
	arm.add_child(cuff)
	var color:Color=COLORS[rank_]
	var metal:=Color("#536779") if rank_==2 else Color("#815d48")
	var scale_:float=1.05 if int(actor.get_meta("people",0))==2 else 1.0
	cuff.scale=Vector3(scale_,1.,scale_)
	g.cylinder(cuff,Vector3(0,-.385,.005),.145,.135,.20,metal)
	for y in [-.29,-.48]:
		g.cylinder(cuff,Vector3(0,y,.005),.153,.153,.022,color)
	var plate:MeshInstance3D=g.box(cuff,Vector3(-.147,-.385,.015),Vector3(.055,.155,.135),color)
	plate.rotation.z=-.05
	var inlay:MeshInstance3D=g.box(cuff,Vector3(-.178,-.385,.015),Vector3(.022,.071,.071),color.lightened(.35),rank_==2)
	inlay.rotation.x=PI*.25
	if rank_==2:
		for z in [-.079,.109]:
			g.box(cuff,Vector3(-.162,-.385,z),Vector3(.028,.075,.026),Color("#bce9dc"),true)
