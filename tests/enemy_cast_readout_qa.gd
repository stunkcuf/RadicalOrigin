extends SceneTree
const Sim=preload("res://trial_sim.gd")
const P=preload("res://trial_protocol.gd")
const Read=preload("res://enemy_cast_readout.gd")
const Hud=preload("res://trial_hud.gd")

func fail(why:String):
	push_error(why)
	quit(2)

func _initialize():
	if not "--isolated-local-qa" in OS.get_cmdline_user_args(): fail("Isolation required");return
	var sim:=Sim.new()
	sim.phase="wave"
	sim.wave=1
	for kind in Sim.Combat.ATTACKS:
		for enraged in [false,true]:
			# A frozen hit shape is sent from a real simulator snapshot, decoded
			# through the unchanged legacy packet layout and then presented.
			var cast:=Sim.Combat.cast(kind,Vector3(0,0,3),Vector3.ZERO,enraged)
			sim.foes={1:{"id":1,"p":Vector3(0,0,3),"hp":90.,"max_hp":100.,"yaw":0.,"profile":Sim.Combat.profile(2,0),"sequence":1,"cast":cast,"wind":cast.duration*.62}}
			var packet:=P.encode(sim.snapshot())
			var decoded:=P.decode(packet)
			if decoded.is_empty() or packet[2][0][0].size()!=5 or packet[2][0][1].size()!=11: fail(kind+" wire compatibility");return
			var foe:Dictionary=decoded.foes[1]
			for p in [cast.center,cast.center+Vector3.UP*8.,Vector3(14,0,14)]:
				var cue:=Read.describe(foe,p)
				if cue.is_empty() or cue.name!=cast.name or cue.inside!=Sim.Combat.contains(cast,p) or absf(cue.fraction-.62)>.0001 or cue.shape!=cast.shape: fail(kind+" readout mismatch");return
				var expected:String="Outside marked area" if not cue.inside else "Lane: move sideways" if cast.shape=="lane" else "Circle: move outside the ring"
				if cue.hint!=expected: fail(kind+" movement cue");return
			foe.wind=cast.duration*.25
			if absf(Read.describe(foe,cast.center).fraction-.25)>.0001: fail(kind+" countdown not updated");return
			if not Read.describe(foe,cast.center,true).is_empty(): fail(kind+" stalled readout");return
			foe.wind=0.
			if not Read.describe(foe,cast.center).is_empty(): fail(kind+" resolved cast");return
			foe.wind=.2;foe.hp=0.
			if not Read.describe(foe,cast.center).is_empty(): fail(kind+" defeated foe");return
	if not Read.describe({"hp":20.,"cast":{},"wind":1.},Vector3.ZERO).is_empty(): fail("No cast");return
	# The narrow target card fits between side columns at 800 and above.
	# Text must fit the actual Godot fallback font, including longest cast.
	var font:=ThemeDB.fallback_font
	for view in [Vector2(800,600),Vector2(960,540),Vector2(1280,720),Vector2(1920,1080)]:
		for cast_active in [false,true]:
			for toast in [false,true]:
				var r:=Hud.target_rect(view,cast_active,toast)
				if r.position.x<270. or r.end.x>view.x-222. or r.end.y>view.y-163.: fail("Target card overlaps other UI "+str(view));return
				if cast_active:
					for kind in Sim.Combat.ATTACKS:
						var line:String=Sim.Combat.ATTACKS[kind].name+"  •  1.6s"
						if font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,10).x>r.size.x-26.: fail("Cast label cannot fit "+line);return
	print("PASS: all ",Sim.Combat.ATTACKS.size()," normal and enraged attack geometries through unchanged snapshots, actual remaining cast times, directional hints, stale/dead/resolved suppression and four viewport layouts")
	quit()
