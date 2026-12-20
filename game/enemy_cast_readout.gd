extends RefCounted
## Presentation-only, using the same frozen attack geometry replicated by
## the actual authority. Never predicts a cast, damage, target or immunity.
const Combat=preload("res://enemy_combat.gd")

static func describe(foe:Dictionary,position:Vector3,stale:bool=false)->Dictionary:
	if stale or float(foe.get("hp",0.))<=0. or not position.is_finite(): return {}
	var cast:Dictionary=foe.get("cast",{})
	var seconds:float=float(foe.get("wind",0.))
	if cast.is_empty() or not is_finite(seconds) or seconds<=0.: return {}
	var duration:float=float(cast.get("duration",0.))
	var kind:String=cast.get("kind","")
	if not Combat.ATTACKS.has(kind) or not is_finite(duration) or duration<=0.: return {}
	# The snapshot decoder reconstructs the same frozen center and lane
	# direction as the authority. "Outside" describes this attack only;
	# other foes, immunity, cover and the result are separate concerns.
	var inside:=Combat.contains(cast,position)
	var lane:bool=cast.shape=="lane"
	var hint:="Outside marked area"
	if inside:
		hint="Lane: move sideways" if lane else "Circle: move outside the ring"
	return {"name":Combat.ATTACKS[kind].name,"seconds":seconds,"fraction":clampf(seconds/duration,0.,1.),"inside":inside,"shape":cast.shape,"hint":hint}
