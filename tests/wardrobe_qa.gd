extends "open_reach_qa.gd"
## Check every preview and the scaled pointer mapping against an admitted hero.
func check_mesh(parent:Node3D)->bool:
	var meshes:=parent.find_children("*","MeshInstance3D",true,false)
	if meshes.size()!=1: return false
	var mesh:Mesh=meshes[0].mesh
	if mesh==null or mesh.get_aabb().size.y<.6 or mesh.get_aabb().size.y>2.30: return false
	var triangles:=0
	for i in range(mesh.get_surface_count()):
		var arrays:=mesh.surface_get_arrays(i)
		var indices:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
		triangles+=indices.size()/3
	return triangles>50 and triangles<4000

# Each people scene is partitioned into articulated mesh parts. Check the
# visible body and the actual local joint transforms, not just presence.
func check_people(model:Node3D,people:int)->bool:
	if not model.get_meta("authored_people",false): return false
	var rig:=model.get_node("Rig") as Node3D
	var torso:=rig.get_node_or_null("Torso") as MeshInstance3D
	var head:=rig.get_node_or_null("Cowl" if people==0 else "Head") as MeshInstance3D
	if torso==null or head==null: return false
	if torso.mesh.get_aabb().size.y<.9 or head.mesh.get_aabb().position.y<1.5: return false
	var triangles:=0
	for part in rig.find_children("*","MeshInstance3D",true,false):
		if part.name=="AuthoredMesh" or part==torso or part==head:
			for i in range(part.mesh.get_surface_count()):
				var arrays:=part.mesh.surface_get_arrays(i) as Array
				triangles+=(arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).size()/3
	if triangles<500 or triangles>14000: return false
	for name_ in ["ArmL","ArmR","LegL","LegR"]:
		var joint:=rig.get_node_or_null(name_) as Node3D
		if joint==null: return false
		var art:=joint.get_node_or_null("AuthoredMesh") as MeshInstance3D
		if art==null or art.mesh.get_aabb().size.y<.6 or art.mesh.get_aabb().size.y>1.2: return false
		if joint.visible!=(people!=3 or name_.begins_with("Arm")): return false
		var before:=art.global_transform
		joint.rotation.x+=.45
		if art.global_transform==before or art.transform!=Transform3D.IDENTITY: return false
		joint.rotation.x-=.45
	return true

func run():
	if not "--isolated-local-qa" in OS.get_cmdline_user_args() or not OS.get_environment("XDG_DATA_HOME").contains("route-test-"):
		failed("Fresh wardrobe test home required");return
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	t=g.trial
	g.legacy_saves=true
	g.main_menu()
	if not g.press_menu_button("Play local realm") or not g.press_menu_button("Enter Waystation"): failed("Enter");return
	if not await wait_for(func():return t.joined and t.frame.has("story") and t.player_art.has(t.local_id())): failed("Spawn");return
	await g.send_key_qa(KEY_I)
	await create_timer(.35).timeout
	var bag=t.hud.bag
	if not check_people(t.player_art[t.local_id()],hero().people): failed("World authored body");return
	var original_yaw:float=t.yaw
	var start:float=bag.model.rotation.y
	var motion:=InputEventMouseMotion.new()
	motion.button_mask=MOUSE_BUTTON_MASK_LEFT
	motion.position=t.hud.size*.5+Vector2(-246,-20)*bag.zoom(t.hud.size)
	motion.relative=Vector2(36,0)
	t.input_event(motion)
	if is_equal_approx(bag.model.rotation.y,start) or not is_equal_approx(t.yaw,original_yaw): failed("Model orbit");return
	var sample:Dictionary=hero().duplicate(true)
	sample.glass=t.Sim.Dial.BOOTS|t.Sim.Dial.MEMORY
	sample.atlas=t.Sim.Atlas.COMPLETE
	sample.aether=3
	sample.ore=2
	sample.relics=7
	sample.heartwood=1
	sample.tidal=1
	for people in range(5):
		for style in range(4):
			sample.people=people
			sample.style=style
			sample.relic=style
			bag.prepare(t.hud,sample)
			if not bag.model.has_node("Rig") or not bag.model.has_node("WayfinderCompass") or bag.model.has_node("EquippedRelic")!=(style>0): failed("Preview");return
			if not bag.model.has_node("HeartwoodInsignia") or not bag.model.has_node("TideglassMedallion"): failed("Earned badge preview");return
			if bag.model.has_node("Rig/VesperMantle")!=(people==4): failed("Wrong mantle");return
			if not check_people(bag.model,people): failed("Modular body, mesh budget, or joints");return
			var bust:MeshInstance3D=bag.model.get_node("Rig/Torso")
			var tinted:=false
			for k in range(bust.mesh.get_surface_count()):
				if bust.mesh.surface_get_material(k).resource_name=="CultureCloth":
					tinted=bust.get_surface_override_material(k)!=null
			if not tinted: failed("Culture dye");return
			if t.hud.size.x<1: failed("HUD");return
			bag.click(t.hud,t.hud.size*.5+(bag.tile(1,3).get_center()-bag.SIZE*.5)*bag.zoom(t.hud.size),sample)
			var listed:Array=bag.listed(sample,t.frame.story,t.field_mask>=0,t.supplies,0)
			if listed.size()<2 or bag.selected!=listed[1].id or listed.any(func(it):return it.id=="aether"): failed("Selection or wallet separation");return
			if bag.model.get_node("Rig/ArmR/ClassWeapon").get_meta("style")!=t.Sim.STYLES[style]: failed("Class weapon");return
			var weapon:=bag.model.get_node_or_null("Rig/ArmR/ClassWeapon/Asset") as Node3D
			if weapon==null or not check_mesh(weapon): failed("Imported weapon geometry");return
			var arm:=bag.model.get_node("Rig/ArmL") as Node3D
			t.GearArt.equip(g,bag.model,t.Gear.BULWARK)
			var shield:=arm.get_node_or_null("EquippedShield") as Node3D
			if shield==null or not check_mesh(shield): failed("Imported shield geometry");return
			var local:=shield.transform
			var start_pos:=shield.global_position
			arm.rotation.x+=.6
			if shield.global_position.distance_to(start_pos)<.08 or shield.transform!=local: failed("Shield follows animated arm");return
			t.GearArt.equip(g,bag.model,t.Gear.BULWARK)
			if arm.get_node_or_null("EquippedShield")!=shield: failed("Duplicate equip");return
			t.GearArt.equip(g,bag.model,t.Gear.NONE)
			if arm.has_node("EquippedShield") or bag.model.has_node("EquippedRelic"): failed("Stow cleanup");return
	if hero().ore!=0 or hero().aether!=0 or hero().relics!=0: failed("Preview mutation");return
	print("PASS: turn model independently, click stack, five peoples by four classes with authored bodies, limb transforms, culture dyes, compass, boots, all relics, imported weapon geometry and worn shield transforms/stow. Ledger unchanged")
	await g.send_key_qa(KEY_ESCAPE)
	await g.send_key_qa(KEY_ESCAPE)
	if not await wait_for(func():return not t.running): failed("Exit");return
	await create_timer(.4).timeout
	g.queue_free()
	await create_timer(.4).timeout
	quit()
