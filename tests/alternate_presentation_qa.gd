extends SceneTree
const S=preload("res://trial_sim.gd")
const P=preload("res://trial_protocol.gd")
const H=preload("res://realm_hub_pages.gd")
const Names=["bulwark_strike","astral_lance","opening_cut","radiant_pulse"]
var errors:=0
func _initialize(): run.call_deferred()
func check(ok:bool,message:String):
	if not ok: errors+=1;push_error(message)
func run():
	if not "--isolated-local-qa" in OS.get_cmdline_user_args(): quit(3);return
	var s:=S.new()
	for i in range(4): s.add_player(i+1,"Hero"+str(i),i,i)
	s.phase="wave";s.wave=1
	for p in s.players.values():
		p.p=Vector3.ZERO;p.hp=15.
		s.foes={1:{"id":1,"p":Vector3(1,0,0),"home":Vector3(1,0,0),"hp":1000.,"max_hp":1000.,"profile":S.Combat.profile(2,0),"yaw":0.,"wind":0.,"cast":{},"cd":90.,"sequence":0}}
		s.perform(p,S.Kit.ALTERNATE)
		check(p.action==2 and p.action_id==p.alternate_action_id,"authority retains legacy action with ephemeral acknowledged alt marker")
	var frame:=s.snapshot()
	var old:=P.encode(frame)
	var new:=P.encode(frame,true)
	check(var_to_bytes(old).size()==var_to_bytes(new).size(),"unchanged packet bytes")
	check(P.decode(new).is_empty(),"unnegotiated action rejected")
	var legacy:=P.decode(old);var advanced:=P.decode(new,false,true)
	check(not legacy.is_empty() and not advanced.is_empty(),"mixed-client-compatible complete frames")
	for p in advanced.players.values():
		check(p.action==P.ALTERNATE_VISUAL and legacy.players[p.id].action==2 and p.action_id==legacy.players[p.id].action_id,"same action ID distinct negotiated presentation")
	s.phase="outpost";s.realm=true;s.managed=true;s.foes.clear()
	var hub:=s.snapshot()
	for expanded in [false,true]:
		var packet:=P.encode(hub,true)
		var pages:=P.hub_pages(packet,expanded)
		if expanded:
			var join:=H.new();var combined:Dictionary={}
			pages.reverse()
			for page in pages: combined=join.push(page,-1,true)
			check(not combined.is_empty() and combined.players[1].action==6,"out of order negotiated hub pages")
			join=H.new()
			for page in pages: combined=join.push(page,-1)
			check(combined.is_empty(),"unnegotiated pages reject alternate visual")
		else: check(P.decode(packet,false,true).players[1].action==6,"compact hub direct frame")
	var actor:Dictionary=s.players[1]
	s.phase="wave";s.realm=false;s.managed=false;s.foes={1:{"id":1,"p":Vector3(1,0,0),"home":Vector3(1,0,0),"hp":1000.,"max_hp":1000.,"profile":S.Combat.profile(2,0),"yaw":0.,"wind":0.,"cast":{},"cd":90.,"sequence":0}}
	actor.power=0.;s.perform(actor,2)
	check(not s.snapshot().players[1].alternate_pose,"normal signature after alternate does not replay prior visual")
	var game:Node3D=load("res://main.tscn").instantiate();root.add_child(game);await process_frame
	var tr=game.trial
	tr.zone_outpost=false
	for people in range(5):
		for style in range(4):
			var n:Node3D=game.FactionArt.create(game,Vector3.ZERO,people,S.STYLES[style])
			var p:Dictionary={"action":6,"style":style,"fx":Vector3(2,0,0),"yaw":.1}
			check(tr.pose_name(p)==Names[style],"distinct actual pose")
			if n.has_meta("anim"):
				var anim:AnimationPlayer=n.get_meta("anim")
				check(anim.has_animation(game.PlayerActions.clip(Names[style])),"licensed clip exists")
			else:
				game.PlayerActions.pose(n.get_node("Rig"),Names[style],.5)
				check(n.get_node("Rig/ArmR").rotation.length()>.2,"actual procedural arm pose")
			tr.play_fx(p,n)
			check(game.has_skill_fx(Names[style]),"actual bounded VFX instance: "+Names[style])
			var fx:Dictionary=game.effects.filter(func(e):return is_instance_valid(e.n) and e.n.get_meta("skill_fx","")==Names[style]).back()
			check(fx.t>0 and fx.t<=1.2 and fx.n.get_child_count()>0,"bounded lifespan and actual mesh children")
			if style==0: check(fx.n.get_parent()==n,"guard follows actual actor")
			for e in game.effects:
				if is_instance_valid(e.n): e.n.free()
			game.effects.clear();n.free()
	game.queue_free();await process_frame
	print("ALT PRESENTATION QA: %d failures; negotiated compact/assembled legacy/new snapshots, capability gate, stable IDs and 20 actual actor pose / effect combinations."%errors)
	quit(2 if errors else 0)
