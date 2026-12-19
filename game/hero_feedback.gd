extends RefCounted
## Local presentation only. No replicated fields, targets or save data.
const CreatureFeedback=preload("res://creature_feedback.gd")

static func mark_local(hero:Node3D):
	var overlay:=ShaderMaterial.new()
	overlay.shader=preload("res://hero_echo.gdshader")
	# Attach before adding indicators, badges and equipment effects.
	for part in hero.find_children("*","MeshInstance3D",true,false):
		if part.material_overlay==null and not part.mesh is TorusMesh:
			part.material_overlay=overlay

static func health_delta(previous:Vector2,current:Vector2)->int:
	if previous.y<=0 or not is_equal_approx(previous.y,current.y): return 0
	return roundi(current.x-previous.x)

static func sample(g:Node,n:Node3D,current:Vector2,foe:bool):
	var delta:=health_delta(n.get_meta("shown_hp",Vector2.ZERO),current)
	n.set_meta("shown_hp",current)
	if delta==0 or (not foe and delta>0 and delta<3): return
	if foe and delta<0: CreatureFeedback.hit(g,n)
	show_change(g,n,delta,foe)

static func show_change(g:Node,n:Node3D,delta:int,foe:bool):
	if delta==0: return
	var tint:=Color("#8dffbd") if delta>0 else Color("#ffdd99") if foe else Color("#ff817a")
	var number:Label3D=g.floating(g.world,n.position+Vector3(.56,2.16,0),("%+d"%delta),tint)
	number.name="HealthChange"
	number.fixed_size=true
	number.pixel_size=.00114
	number.outline_size=10
	number.no_depth_test=true
	var tween:=number.create_tween().set_parallel()
	tween.tween_property(number,"position",number.position+Vector3(.25,1.08,0),.76).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(number,"modulate:a",0.0,.38).set_delay(.38)
	tween.tween_property(number,"outline_modulate:a",0.0,.38).set_delay(.38)
	tween.chain().tween_callback(number.queue_free)
