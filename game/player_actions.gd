extends RefCounted
## Action-specific animation selection and original poses for the four
## procedural peoples. PAX uses the existing licensed KayKit clips.
const CLIPS={
	"strike_a":"1H_Melee_Attack_Slice_Diagonal",
	"strike_b":"1H_Melee_Attack_Chop",
	"bolt":"Spellcast_Shoot",
	"resonance":"Spellcast_Raise",
	"recovery":"Spellcast_Raise",
	"earthshatter":"2H_Melee_Attack_Chop",
	"astral":"Spellcast_Raise",
	"shadowstep":"1H_Melee_Attack_Chop",
	"sanctuary":"Block",
	"tonic":"Interact",
	"dodge":"Dodge_Forward",
	"gather":"PickUp",
	"interact":"Interact",
	"sunder":"1H_Melee_Attack_Chop",
	"iron_guard":"Block",
	"frostbind":"Spellcast_Shoot",
	"arc_chain":"Spellcast_Raise",
	"venom":"1H_Melee_Attack_Slice_Diagonal",
	"nightfall":"1H_Melee_Attack_Chop",
	"judgment":"Spellcast_Shoot",
	"dawnfield":"Spellcast_Raise",
	"bulwark_strike":"Block",
	"astral_lance":"Spellcast_Shoot",
	"opening_cut":"1H_Melee_Attack_Slice_Diagonal",
	"radiant_pulse":"Spellcast_Raise"
}

static func clip(kind:String)->String:
	return CLIPS.get(kind,"1H_Melee_Attack_Slice_Diagonal")

static func pose(rig:Node3D,kind:String,phase:float):
	var left:=rig.get_node("ArmL") as Node3D
	var right:=rig.get_node("ArmR") as Node3D
	var leg_l:=rig.get_node("LegL") as Node3D
	var leg_r:=rig.get_node("LegR") as Node3D
	var arc:=sin(phase*PI)
	match kind:
		"bulwark_strike":
			left.rotation=Vector3(-1.8*arc,0,-.32*arc)
			right.rotation=Vector3(-1.08*arc,0,.38*arc)
			rig.rotation.x=.18*arc
			leg_l.rotation.x=.32*arc
		"astral_lance":
			right.rotation=Vector3(-1.78*arc,0,-.14*arc)
			left.rotation=Vector3(-.65*arc,0,-.28*arc)
			rig.rotation.x=.12*arc
		"opening_cut":
			right.rotation=Vector3(-1.55*arc,0,lerpf(1.2,-.9,phase)*arc)
			left.rotation=Vector3(-.35*arc,0,-.42*arc)
			rig.rotation=Vector3(.21*arc,lerpf(.65,-.48,phase)*arc,0)
			rig.position.y-=.11*arc
		"radiant_pulse":
			left.rotation=Vector3(-2.12*arc,0,-.72*arc)
			right.rotation=Vector3(-2.12*arc,0,.72*arc)
			rig.rotation.x=-.08*arc
		"strike_a":
			right.rotation=Vector3(-1.35*arc,0,lerpf(-.95,.85,phase)*arc)
			rig.rotation.y=lerpf(-.4,.45,phase)*arc
			left.rotation.x=-.35*arc
		"strike_b":
			right.rotation=Vector3(-2.5*arc,0,.14*arc)
			left.rotation.x=-.6*arc
			rig.rotation.x=.26*arc
		"bolt":
			right.rotation=Vector3(-1.65*arc,0,-.18*arc)
			left.rotation.x=-.55*arc
		"resonance":
			left.rotation=Vector3(-1.16*arc,0,-1.0*arc)
			right.rotation=Vector3(-1.16*arc,0,1.0*arc)
			rig.position.y+=.15*arc
		"earthshatter":
			right.rotation=Vector3(-2.7*arc,0,.26*arc)
			left.rotation=Vector3(-1.8*arc,0,-.26*arc)
			rig.rotation.x=.41*arc
			rig.position.y-=.15*arc
			leg_l.rotation.x=-.32*arc
			leg_r.rotation.x=.25*arc
		"astral":
			right.rotation=Vector3(-2.35*arc,0,.38*arc)
			left.rotation=Vector3(-1.35*arc,0,-.65*arc)
			rig.position.y+=.16*arc
		"shadowstep":
			right.rotation=Vector3(-.9*arc,0,1.3*arc)
			left.rotation=Vector3(-.4*arc,0,-.9*arc)
			rig.rotation=Vector3(.26*arc,lerpf(-.95,.95,phase)*arc,0)
			rig.position.y-=.13*arc
		"recovery":
			left.rotation=Vector3(-1.55*arc,0,-.25*arc)
			right.rotation=Vector3(-1.55*arc,0,.25*arc)
		"sanctuary":
			left.rotation=Vector3(-1.65*arc,0,-.68*arc)
			right.rotation=Vector3(-.8*arc,0,.74*arc)
			rig.rotation.x=.1*arc
		"tonic":
			right.rotation=Vector3(-1.9*arc,0,-.22*arc)
			left.rotation.x=-.24*arc
		"dodge":
			rig.rotation.x=.65*arc
			rig.position.y-=.30*arc
			leg_l.rotation.x=-.65*arc
			leg_r.rotation.x=.85*arc
			left.rotation.x=.6*arc
			right.rotation.x=.6*arc
		"gather":
			rig.rotation.x=.62*arc
			rig.position.y-=.34*arc
			leg_l.rotation.x=-.42*arc
			leg_r.rotation.x=-.26*arc
			right.rotation.x=-1.32*arc
			left.rotation.x=-.56*arc
		"interact":
			left.rotation.x=-.95*arc

		"sunder":
			right.rotation=Vector3(-2.45*arc,0,-.34*arc)
			left.rotation.x=-.42*arc
			rig.rotation.x=.34*arc
		"iron_guard":
			left.rotation=Vector3(-1.55*arc,0,-.38*arc)
			right.rotation=Vector3(-.8*arc,0,.45*arc)
			rig.position.y-=.12*arc
			leg_l.rotation.x=.28*arc
		"frostbind":
			right.rotation=Vector3(-1.88*arc,0,-.36*arc)
			left.rotation=Vector3(-1.05*arc,0,.15*arc)
		"arc_chain":
			left.rotation=Vector3(-2.15*arc,0,-.55*arc)
			right.rotation=Vector3(-2.1*arc,0,.80*arc)
			rig.rotation.x=-.12*arc
		"venom":
			right.rotation=Vector3(-1.35*arc,0,lerpf(1.25,-.8,phase)*arc)
			rig.rotation.y=lerpf(.60,-.55,phase)*arc
			rig.position.y-=.18*arc
		"nightfall":
			right.rotation=Vector3(-2.55*arc,0,.85*arc)
			left.rotation=Vector3(-1.2*arc,0,-.45*arc)
			rig.rotation=Vector3(.38*arc,lerpf(-.8,.8,phase)*arc,0)
		"judgment":
			right.rotation=Vector3(-2.45*arc,0,.12*arc)
			left.rotation.x=-.8*arc
			rig.rotation.x=-.1*arc
		"dawnfield":
			left.rotation=Vector3(-2.35*arc,0,-.7*arc)
			right.rotation=Vector3(-2.35*arc,0,.7*arc)
			rig.position.y+=.12*arc
