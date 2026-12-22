extends SceneTree
# Run in an isolated project copy with the reviewed combat R1 assets and a disposable viewed Rogue.
func _initialize():run.call_deferred()
func shot(tag:String,count:=6):
	var deltas:=[]
	for i in count+3:
		var start:=Time.get_ticks_usec()
		await RenderingServer.frame_post_draw
		if i>=3:deltas.append((Time.get_ticks_usec()-start)/1000.)
	deltas.sort()
	var img:=root.get_texture().get_image()
	assert(img.save_png(OS.get_environment("XDG_DATA_HOME")+"/"+tag+".png")==OK)
	print("CAPTURE ",tag," median ms ",deltas[int(count/2)]," worst ",deltas[-1]," draws ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
func run():
	if not "--isolated-local-qa" in OS.get_cmdline_user_args() or not OS.get_environment("XDG_DATA_HOME").ends_with("/lab/hero"):quit(3);return
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.legacy_saves=true
	g.main_menu()
	var t=g.trial
	assert(g.press_menu_button("Play local realm") and g.press_menu_button("Continue local hero"))
	while not t.joined or not t.player_art.has(t.local_id()):await process_frame
	var id:int=t.local_id()
	var p:Dictionary=t.frame.players[id]
	assert(p.people==4 and p.style==2 and p.p.distance_to(Vector3(-4.5,0,13))<1)
	var n:Node3D=t.player_art[id]
	print("Waystation ",p.p," Actorian Rogue legacy skeletons ",n.find_children("*","Skeleton3D",true,false).size())
	t.distance=5.;t.pitch=1.85;t.yaw=PI
	await shot("CurrentRogue")
	var gear=load("res://approved_gear_presenter.gd").new()
	g.world.add_child(gear)
	var body:Node3D=load("res://assets/actorian-rig-v1.glb").instantiate()
	n.add_child(body)
	body.rotation.y=PI
	n.get_node("Rig").hide()
	var anim:AnimationPlayer=body.find_children("*","AnimationPlayer",true,false)[0]
	anim.get_animation("Idle").loop_mode=Animation.LOOP_LINEAR
	anim.play("Idle")
	gear.start_peer(id,{"model":body,"race":p.people})
	gear.set_gear(id,p.style,t.Sim.Weapon.tier(p),t.Sim.Choices.current(p),t.Sim.Armor.current(p))
	var a:Dictionary=gear.state[id]
	var grip=load("res://gear_combat_pose.gd").new()
	a.skel.add_child(grip)
	grip.configure(a.skel,a.race,a.socket.transform)
	assert(a.skel.get_bone_count()==74 and a.hand.bone_name=="Hand.R" and a.weapon.scene_file_path.ends_with("/veilblade.glb"))
	print("Equipped ",a.weapon.scene_file_path," chest ",a.chest," tier ",a.tier)
	await shot("FittedRogue")
	assert(grip.evaluations>0 and a.socket.global_transform.is_finite())
	for m in body.find_children("*","MeshInstance3D",true,false):m.layers=1024
	var fill:=DirectionalLight3D.new()
	fill.light_cull_mask=1024
	fill.light_energy=2.5
	g.cam.add_child(fill)
	await shot("LitRogue")
	t.yaw=0.
	await shot("FittedBack")
	gear.state.clear()
	a.clear()
	t.leave()
	g.queue_free()
	for i in 4:await process_frame
	quit()
