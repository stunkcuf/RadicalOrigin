extends SceneTree
## Presentation QA: original PCM, visible reactions and cleanup metadata.

const Feedback=preload("res://creature_feedback.gd")
var g:Node

func fail(reason:String):
	push_error(reason)
	quit(2)

func _initialize(): call_deferred("run")

func run():
	if not "--isolated-local-qa" in OS.get_cmdline_user_args(): fail("Isolation required");return
	var species:=["forest","dusk","relay","shore","astral","mitpal"]
	var signatures:Dictionary={}
	for kind in species:
		for event in ["hit","warn","defeat"]:
			var stream:=Feedback.stream_for(kind,event)
			if stream.mix_rate!=22050 or stream.data.size()<10000: fail("Missing PCM "+kind+":"+event);return
			var signature:=hash(stream.data)
			if signatures.has(signature): fail("Duplicate voice "+kind+":"+event);return
			signatures[signature]=true
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	var profile:Dictionary={"id":"relay","variant":0,"plate":2.1,"ring":1.0}
	var n:Node3D=g.EnemyArt.create(g,Vector3.ZERO,profile)
	Feedback.warn(g,n)
	Feedback.hit(g,n)
	if not n.has_meta("creature_warn_until") or not n.has_meta("creature_hurt_until"): fail("Reaction metadata");return
	g.EnemyArt.animate(n,g.clock,"wind",.5)
	var rig:=n.get_node("EncounterRig") as Node3D
	if is_zero_approx(rig.position.x) and is_zero_approx(rig.position.y): fail("No reaction pose");return
	Feedback.defeat(g,n)
	if g.effects.size()<2 or not g.effects.any(func(e):return e.n.get_meta("creature_feedback","")=="defeat"): fail("Defeat burst");return
	print("PASS: 18 distinct original spatial cues, hit recoil, warning pulse and defeat burst across six creature families")
	g.queue_free()
	await process_frame
	quit()
