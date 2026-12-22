extends SceneTree
const C=preload("res://enemy_combat.gd")
const Art=preload("res://enemy_art.gd")
const Wild=preload("res://wild_encounters.gd")
const Sim=preload("res://trial_sim.gd")
const P=preload("res://trial_protocol.gd")
const Legacy=preload("fixtures/legacy_trial_protocol_3087.gd")
const Reach=preload("res://reach_art.gd")
var ok:=0
var errors:=0
func _initialize():run.call_deferred()
func check(value:bool,why:String):
	if value:ok+=1
	else:
		errors+=1
		if errors<14:push_error(why)
func validate_cast(profile:Dictionary,kind:String):
	var sim:=Sim.new()
	sim.realm=true
	sim.phase="outpost"
	check(sim.add_player(2,"Kavi",0,1),"Add player")
	sim.phase="wave"
	sim.wave=1
	var p:Dictionary=sim.players[2]
	p.ready=true
	p.p=Vector3(0,0,1)
	var at:=Vector3(0,0,3)
	var e:={"id":701,"profile":profile,"p":at,"home":at,"site":0,"alert":true,"hp":300.,"max_hp":300.,"yaw":0.,"cast":C.cast(kind,at,p.p),"wind":.05,"cd":2.,"sequence":1}
	sim.foes={701:e}
	var hp:float=p.hp
	sim.step()
	check(e.cast.is_empty() and e.has("motion_release") and p.hp<hp,"Attack "+kind)
	var frame:=sim.snapshot()
	if profile.id in ["shore","forest","mitpal","warden"]:
		frame.phase="outpost"
		frame.wave=0
		frame.world_counts=[1,0,0,0,0]
		frame.foes[701].chapter={"shore":0,"forest":1,"mitpal":5,"warden":6}[profile.id]
	elif profile.id=="tideglass":
		frame.phase="reservoir"
		frame.wave=0
		frame.world_counts=[0,0,0,0,1]
		frame.reservoir_state=Sim.Reservoir.BOSS
		frame.guard_mask=3
		frame.valve_mask=3
	var wire:=P.encode(frame)
	var old:=Legacy.decode(wire)
	var view:=P.decode(wire)
	check(not view.is_empty() and view.foes[701].motion_release.kind==kind,"Round trip "+kind)
	check(not old.is_empty() and old.foes[701].cast.is_empty(),"Legacy "+kind)
	var row:PackedFloat32Array=wire[2][0][1]
	check(row.size()==11 and wire[2][0][0].size()==5,"Width")
	for bad in [-1.,1.5,0.,18.]:
		row[8]=bad
		wire[2][0][1]=row
		check(P.decode(wire).is_empty(),"Bad kind "+str(bad))
	row[8]=P.CASTS.find(kind)
	row[9]=9.
	wire[2][0][1]=row
	check(P.decode(wire).is_empty(),"Timer overflow")
	sim.step()
	check(e.motion_release.remaining<C.ATTACKS[kind].recover,"Receipt decays")
func run():
	var path:=OS.get_environment("XDG_DATA_HOME")
	if not path.contains("roster-play-") or not "--isolated-local-qa" in OS.get_cmdline_user_args():quit(3);return
	var g:Node=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.clear_world()
	g.overlay.hide()
	g.atmosphere(5)
	var render:=DisplayServer.get_name()!="headless"
	if render:
		Reach.create(g)
		g.cam.current=true
	var profiles:=[C.profile(0,0),C.profile(1,0),C.profile(5,0),C.profile(5,1),C.profile(5,1),C.profile(6,0),{"id":"tideglass","variant":0,"plate":4.9,"ring":1.4,"attack":"vault_crush","speed":2.5},{"id":"vault","variant":0,"plate":4.7,"ring":1.45,"attack":"vault_lance","speed":2.45}]
	var names:=["shore","forest","mitpal","scout","pilgrim","warden","tideglass","vault"]
	for i in profiles.size():
		var profile:Dictionary=profiles[i]
		var slug:String=names[i]
		var title:=""
		if slug=="scout":title=Wild.foe_name({"p":Wild.PATROL_HOMES[2]})
		if slug=="pilgrim":title=Wild.foe_name({"p":Wild.HOMES[2]})
		var actor:=Art.create(g,Vector3.ZERO,profile,title)
		var rig:Node3D=actor.get_node("EncounterRig")
		if not rig.has_meta("reviewed_body"):push_error("No rig "+slug);quit(2);return
		var ctrl=rig.get_meta("reviewed_body")
		check(ctrl.skin_key==slug,"Actual spawn mapping "+slug)
		var twin:=Art.create(g,Vector3(-500,0,-44),profile,title)
		var other=twin.get_node("EncounterRig").get_meta("reviewed_body")
		check(other.model!=ctrl.model,"Independent instances")
		twin.rotation.y=1.234
		for j in 96:
			twin.position.z-=float(profile.speed)/60.
			Art.animate(twin,float(j)/60.,"move")
			check(twin.global_transform.is_finite() and other.model.position.length()<.01,"Travel")
		check(other.last_mode=="walk","Gait")
		print(slug," meshes ",ctrl.model.find_children("*","MeshInstance3D",true,false).size()," foot error ",other.shell.foot_error if profile.id=="mitpal" else other.shell.floor_error if i<2 else 0.)
		twin.free()
		var t:=0.
		var primary:String=profile.attack
		for kind:String in C.PRESENTED[profile.id]:
			if slug not in ["pilgrim","scout"]:validate_cast(profile,kind)
			Art.animate(actor,t,"idle")
			Art.animate(actor,t+.1,"wind",.97,false,kind)
			check(ctrl.last_mode==kind,"Wind "+kind)
			Art.animate(actor,t+.2,"idle")
			check(ctrl.last_mode=="idle","Interrupted")
			Art.animate(actor,t+.3,"strike",0.,false,kind,C.ATTACKS[kind].recover*.5)
			check(ctrl.last_mode==kind and ctrl.last_sample>C.ATTACKS[kind].wind,"Recovery")
			check(actor.position.is_equal_approx(Vector3.ZERO),"No root motion")
			t+=3.
		if render:
			var h:float=actor.get_meta("plate_height")
			g.cam.position=Vector3(-.47*h,h*.79,-1.78*h)
			g.cam.look_at(Vector3.UP*h*.55)
			Art.animate(actor,t+1.,"wind",.43,false,primary)
			for k in 6:await RenderingServer.frame_post_draw
			check(root.get_texture().get_image().save_png(path+"/"+slug+".png")==OK,"Capture")
			if slug=="vault":
				g.cam.position=Vector3(0,1,-21)
				Art.animate(actor,t+1.1,"wind",.52,false,primary)
				check(ctrl.low.visible and not ctrl.model.visible,"Vault distance")
		actor.free()
	print("ENCOUNTERS ",ok,"/",ok+errors)
	g.queue_free()
	await process_frame
	await process_frame
	quit(2 if errors else 0)
