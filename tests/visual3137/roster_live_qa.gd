extends SceneTree
const Avatar=preload("res://realm_avatar.gd")
const Weapon=preload("res://realm_weapon.gd")
const Armor=preload("res://realm_armor.gd")
const Release=preload("res://release_info.gd")
var errors:=0
var checks:=0
var home:=OS.get_environment("XDG_DATA_HOME")
var shots:=false
func _initialize():run.call_deferred()
func check(ok:bool,msg:String)->bool:
	checks+=1
	if not ok:
		errors+=1
		if errors<=15:push_error(msg)
	return ok
func wait_for(f:Callable,seconds:=35.)->bool:
	var start:=Time.get_ticks_msec()
	while (Time.get_ticks_msec()-start)<seconds*1000:
		if f.call():return true
		await process_frame
	return false
func shot(tag:String):
	if not shots:return
	var samples:=[]
	for i in 11:
		var before:=Time.get_ticks_usec()
		await RenderingServer.frame_post_draw
		if i>=4:samples.append((Time.get_ticks_usec()-before)/1000.)
	samples.sort()
	print(tag," frame median ms ",samples[3]," draws ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," primitives ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	check(root.get_texture().get_image().save_png(home+"/"+tag+".png")==OK,"capture "+tag)

func run():
	var args:=OS.get_cmdline_user_args()
	if not "--isolated-local-qa" in args or not home.contains("roster-play-"):quit(3);return
	shots=DisplayServer.get_name()!="headless"
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	if "--waystation" in args:
		await play(g)
	else:
		await test_roster(g)
	g.queue_free()
	for i in 5:await process_frame
	print("Build ",Release.BUILD," roster ",checks-errors,"/",checks," checks")
	quit(2 if errors else 0)
func test_roster(g):
	var keep:=[]
	var all_meshes:=[]
	for race in 5:
		for style in 4:
			var a=Avatar.create(g,Vector3.ZERO,race,style,false)
			if not check(a.has_method("fit_armor"),"missing rig "+str(race)):return
			check(a.bones.get_bone_count()==Avatar.BONES[race],"bone count")
			check(a.get_meta("review_key")==Avatar.REVISION[race],"review")
			var state:Dictionary=a.gear.state[a.get_instance_id()]
			check(state.hand.bone_name=="Hand.R" and state.hand.get_bone_idx()>=0 and state.socket.get_parent()==state.hand,"right grip")
			check(state.weapon.scene_file_path=="res://assets/review_gear/"+a.gear.KEYS[style]+".glb","style")
			check(not state.armor_node.visible and state.tier==0 and state.choice==0,"starter state")
			for item in [1,2,0]:
				Weapon.equip(a,item,item)
				Armor.equip(a,item)
				check(state.tier==item and state.choice==item and state.chest==item,"equipment change")
				check(state.armor_node.visible==(item!=0) and (state.armor_node.mesh!=null)==(item!=0),"chest visibility")
				if item>0:
					check(state.armor_node.mesh.get_surface_count()>0 and state.armor_node.skin!=null,"skinned chest")
					g.TrialSim.Armguard.equip(g,a,item)
					g.TrialSim.Loadouts.equip(g,a,item)
					g.TrialSim.Resonance.equip(g,a,item)
					check(a.offhand.has_node("EarnedArmguard") and a.badge.has_node("MatchedSet") and a.badge.has_node("ResonantClasp"),"earned accessories")
			for distance in [0.,9.,19.,45.,0.]:
				a.level_at(distance)
				check(a.detail==[0,1,2,3,0][[0.,9.,19.,45.,0.].find(distance)],"detail")
				for m in a.meshes:
					for i in m.mesh.get_surface_count():
						check(m.mesh.surface_get_material(i)!=null,"visible material")
			for step in range(10):
				a.position.z+=.015
				a.move_pose(.016)
			check(a.anim.current_animation=="Walk","walk")
			for step in range(10):
				a.position.z+=.07
				a.move_pose(.016)
			check(a.anim.current_animation=="Run","run")
			a.on_action(1,2)
			a.pose.advance(.19)
			a.on_action(1,2)
			check(a.pose.previous_action==2 and a.pose.elapsed>=.18 and a.pose.action_style==style,"deduplicate")
			a.anim.advance(.01)
			a.pose.apply_pose(a.bones)
			check(a.pose.last_phase>0. and a.pose.evaluations>0,"applied")
			a.on_action(2,3)
			check(a.pose.skill==2 and a.pose.previous_action==3,"signature")
			a.down=true
			a.move_pose(.016)
			check(a.anim.current_animation=="Idle" and a.pose.elapsed>=a.pose.duration,"downed")
			a.down=false
			a.on_action(5,4)
			check(a.anim.current_animation==Avatar.GESTURE[race],"interact")
			var holder:Node=a.gear
			var id:int=a.get_instance_id()
			a.free()
			check(not holder.state.has(id),"equipment released")
		print("tested four styles for ",Avatar.REVISION[race]," bones ",Avatar.BONES[race])
func play(g):
	g.legacy_saves=true
	g.main_menu()
	var t=g.trial
	var again:=FileAccess.file_exists("user://radical_origin_realm_keys.json")
	if not check(g.press_menu_button("Play local realm"),"open local"):return
	if not again:
		t.name_entry.text="Aelia"
		t.race_entry.select(4)
		t.style_entry.select(2)
	if not check(g.press_menu_button("Continue local hero" if again else "Enter Waystation"),"enter"):return
	if not check(await wait_for(func():return t.joined and t.player_art.has(t.local_id()),80.),"join"):return
	var id:int=t.local_id()
	var n=t.player_art[id]
	var p:Dictionary=t.frame.players[id]
	if not check(n.has_method("fit_weapon") and p.people==4 and p.style==2 and n.focus,"actual Rogue"):return
	var gear:Dictionary=n.gear.state[n.get_instance_id()]
	check(n.bones.get_bone_count()==74 and gear.weapon.scene_file_path.ends_with("veilblade.glb") and gear.chest==0,"starter equipment")
	t.distance=3.95;t.pitch=1.69;t.yaw=PI
	print("Waystation ",p.p," Rogue skeleton ",n.bones.get_bone_count()," weapon ",gear.weapon.scene_file_path," resumed ",again)
	await shot("Waystation")
	var old:Vector3=p.p
	var key:=InputEventKey.new()
	key.physical_keycode=KEY_W;key.keycode=KEY_W;key.pressed=true;Input.parse_input_event(key)
	check(await wait_for(func():return t.frame.players[id].p.distance_to(old)>.48 and n.anim.current_animation in ["Walk","Run"],8.),"movement and clip")
	print("moving ",n.anim.current_animation," at ",t.frame.players[id].p)
	key.pressed=false;Input.parse_input_event(key)
	check(await wait_for(func():return n.anim.current_animation=="Idle",6.),"stop")
	await g.send_key_qa(KEY_I)
	check(await wait_for(func():return is_instance_valid(t.hud.bag.model) and t.hud.bag.model.has_method("fit_weapon") and t.hud.bag.model.race==4 and t.hud.bag.model.style==2,6.),"same rig and gear in inventory")
	await shot("Inventory")
	await g.send_key_qa(KEY_I)
	await process_frame
	var actors:=[]
	for i in 7:
		var peer=Avatar.create(g,n.position+Vector3((i-3)*1.35,0,2.4 if i!=3 else 3.7),i%5,i%4,false)
		actors.append(peer)
		Weapon.equip(peer,1+(i%2),i%3);Armor.equip(peer,i%3)
	t.distance=10.
	await shot("Party")
	check(n.detail<=1 and actors.size()==7,"primary rig and crowd")
	for a in actors:a.free()
	if "--combat" in OS.get_cmdline_user_args():
		await combat(t,g,n,id,gear)
	t.leave("QA done")
	for i in 5:await process_frame

func combat(t,g,n,id:int,gear:Dictionary):
	# This section runs only against the throwaway loopback host created above.
	if not check(is_instance_valid(t.local_server),"local authority required"):return
	var server=t.local_server
	var p:Dictionary=server.sim.players[id]
	var profile:Dictionary=server.realm_store.profiles[server.realm_members[id]]
	var fixture:={"armor":[3,1],"commissions":2,"clears":1,"weapon_choice":[3,1],"expeditions":1,"heartwood":1,"relic":1,"relics":1}
	for k in fixture:
		p[k]=fixture[k]
		profile[k]=fixture[k]
	if not check(await wait_for(func():return gear.chest==1 and gear.tier==2 and gear.choice==1,9.),"replicated vest and main hand"):return
	check(gear.armor_node.visible and gear.armor_node.skin!=null,"skinned on live actor")
	t.distance=4.1
	t.yaw=PI
	await shot("Equipped")
	p.armor=[3,2]
	profile.armor=p.armor
	if not check(await wait_for(func():return gear.chest==2,8.),"replicated mantle"):return
	p.armor=[3,0]
	profile.armor=p.armor
	if not check(await wait_for(func():return gear.chest==0 and not gear.armor_node.visible,8.),"stow armor"):return
	var zone=server.sim.zones[0]
	p.p=t.Sim.HUNTS[0]+Vector3(0,0,8.)
	if not check(await wait_for(func():return not zone.foes.is_empty(),8.),"hunt"):return
	var foe:Dictionary={}
	for f in zone.foes.values():
		if f.hp>0 and not f.get("profile",{}).is_empty():
			foe=f
			break
	if not check(not foe.is_empty(),"active foe"):return
	p.p=foe.p+Vector3(0,0,1.5)
	p.yaw=0.
	if not check(await wait_for(func():return t.frame.players[id].p.distance_to(foe.p)<4. and t.frame.foes.has(foe.id),8.),"reach"):return
	t.yaw=0.
	t.target_id=int(foe.id)
	var hp:float=foe.hp
	var serial:int=n.pose.previous_action
	await g.send_key_qa(KEY_1)
	if not check(await wait_for(func():return n.pose.previous_action!=serial and foe.hp<hp,7.),"accepted key 1 and pose"):return
	check(n.pose.evaluations>0 and n.pose.action_style==2,"Rogue attack")
	print("Replicated vest, mantle and stow. Accepted strike ",hp," -> ",foe.hp," with serial ",n.pose.previous_action)
	await shot("Combat")
