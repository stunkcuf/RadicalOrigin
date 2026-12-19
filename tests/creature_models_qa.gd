extends SceneTree
## Five authored GLBs, one connected quadruped, modular joints and variant materials. Presentation only:
## no authority state, save, combat value or reward is edited by this test.

var g:Node

func fail(reason:String):
	push_error(reason)
	quit(2)

func triangles(n:Node)->int:
	var total:=0
	for mesh in n.find_children("*","MeshInstance3D",true,false):
		for surface in range(mesh.mesh.get_surface_count()):
			var arrays:Array=mesh.mesh.surface_get_arrays(surface)
			var indices:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
			total+=(indices.size()/3 if not indices.is_empty() else arrays[Mesh.ARRAY_VERTEX].size()/3)
	return total

func nearest_vertex(mesh:MeshInstance3D,point:Vector3)->float:
	var nearest:=INF
	for surface in range(mesh.mesh.get_surface_count()):
		for vertex in mesh.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]:
			nearest=minf(nearest,(mesh.transform*vertex).distance_to(point))
	return nearest

func _initialize():
	call_deferred("run")

func run():
	if not "--isolated-local-qa" in OS.get_cmdline_user_args():
		fail("Isolated QA flag required");return
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	var species:=["shore","forest","relay","dusk","astral","mitpal"]
	var joints:=[2,4,4,4,2,4]
	for i in range(species.size()):
		var profile:Dictionary={"id":species[i],"variant":i%2,"plate":3.0,"ring":1.0}
		var n:Node3D=g.EnemyArt.create(g,Vector3(i*4,0,0),profile)
		var rig:=n.get_node("EncounterRig") as Node3D
		if species[i]!="dusk" and not rig.get_meta("authored_creature",false):fail("Procedural fallback "+species[i]);return
		if species[i]=="dusk" and rig.get_meta("authored_creature",false):fail("Broken imported Dusk rig still active");return
		if n.get_meta("encounter_limbs").size()!=joints[i]:fail("Joint count "+species[i]);return
		var meshes:=n.find_children("*","MeshInstance3D",true,false)
		if meshes.size()<joints[i]+2:fail("Mesh parts "+species[i]);return
		var faces:=triangles(n)
		if faces<150 or faces>9000:fail("Geometry budget "+species[i]);return
		if species[i]=="dusk":
			if not rig.get_meta("dusk_anatomy_v2",false) or rig.scale.x<1.2:fail("Dusk connected anatomy");return
			var front:=0
			var rear:=0
			for joint in n.get_meta("encounter_limbs"):
				var chain:Array=joint.get_meta("chain",[])
				if chain.size()!=4 or not chain[0].is_equal_approx(Vector3.ZERO):fail("Dusk leg chain");return
				for segment in range(1,chain.size()):
					if chain[segment].distance_to(chain[segment-1])>.55:fail("Dusk detached segment");return
				if joint.get_meta("anatomy","")=="front":front+=1
				elif joint.get_meta("anatomy","")=="rear":rear+=1
			if front!=2 or rear!=2:fail("Dusk quadruped layout");return
		else:
			# Validate the actual imported geometry in joint-local space, not just
			# the existence of nodes. The previous exporter double-transformed
			# these meshes and every apparently valid joint could float away.
			var body:MeshInstance3D
			for part in rig.get_children():
				if part is MeshInstance3D:body=part;break
			if body==null or not body.transform.is_equal_approx(Transform3D.IDENTITY):fail("Body transform "+species[i]);return
			var indexed:Array=n.get_meta("encounter_limbs")
			for j in range(indexed.size()):
				var joint:Node3D=indexed[j]
				var limb_mesh:MeshInstance3D=joint.get_child(0)
				if joint.get_meta("joint_index")!=j or not limb_mesh.transform.is_equal_approx(Transform3D.IDENTITY):fail("Joint-local transform "+species[i]);return
				if nearest_vertex(limb_mesh,Vector3.ZERO)>.29 or nearest_vertex(body,joint.position)>.20:fail("Joint geometry displaced "+species[i]);return
				# Astral has intentionally hovering shards rather than organic limbs.
				if species[i]!="astral" and not limb_mesh.get_aabb().grow(.04).has_point(Vector3.ZERO):fail("Detached limb "+species[i]);return
				var anchor:=joint.position
				g.EnemyArt.animate(n,1.3,"move",0.,true)
				if not joint.position.is_equal_approx(anchor):fail("Moving anchor "+species[i]);return
				if species[i] in ["forest","mitpal"]:
					g.EnemyArt.animate(n,1.3,"wind",1.0)
					if not is_equal_approx(joint.rotation.x,-.9 if j<2 else -.12):fail("Wrong attack limb "+species[i]);return
			g.EnemyArt.animate(n,0.0,"idle")
		var before:Transform3D=n.get_meta("encounter_limbs")[0].transform
		g.EnemyArt.animate(n,1.3,"move",0.,true)
		if n.get_meta("encounter_limbs")[0].transform.is_equal_approx(before):fail("Static joint "+species[i]);return
		if species[i] in ["relay","dusk"]:
			var legs:Array=n.get_meta("encounter_limbs")
			if legs[0].get_meta("gait_phase_offset")!=legs[3].get_meta("gait_phase_offset") or legs[0].get_meta("gait_phase_offset")==legs[1].get_meta("gait_phase_offset") or legs[1].get_meta("gait_phase_offset")!=legs[2].get_meta("gait_phase_offset"):fail("Quadruped diagonal contact phase "+species[i]);return
		for mesh in meshes:
			if not mesh.visible or mesh.get_aabb().size.length()<.05:fail("Empty mesh "+species[i]);return
		n.queue_free()
	# Inspect every alternate palette and the four procedural boss variants.
	for id in ["shore","forest","relay","dusk","astral","mitpal","heartwood","warden","vault","tideglass"]:
		for variant in range(3 if id in species else 1):
			var n:Node3D=g.EnemyArt.create(g,Vector3.ZERO,{"id":id,"variant":variant,"plate":4.0,"ring":1.4})
			var anchors:Array=[]
			var parts:Array=n.get_meta("encounter_limbs")
			if parts.size()!=(2 if id in ["shore","astral","warden"] else 4):fail("Variant joints "+id);return
			for joint in parts:
				if joint.get_parent()!=n.get_node("EncounterRig") or joint.find_children("*","MeshInstance3D",true,false).is_empty():fail("Missing attached variant mesh "+id);return
				anchors.append(joint.position)
			for pose in ["idle","move","wind","strike"]:
				g.EnemyArt.animate(n,1.3,pose,.8,true)
				for j in range(parts.size()):
					if not parts[j].position.is_equal_approx(anchors[j]) or not parts[j].transform.is_finite():fail("Variant moving anchor "+id);return
			if id=="heartwood":
				g.EnemyArt.animate(n,1.3,"wind",1.0)
				if not is_equal_approx(parts[0].rotation.x,-.12) or not is_equal_approx(parts[2].rotation.x,-.9):fail("Colossus attack limb");return
			n.queue_free()
	await process_frame
	print("PASS: all ten rig IDs and 22 role/coat combinations keep anchors in idle, stride, windup and strike")
	print("PASS: five imported species plus connected Dusk quadruped, 20 modular joints, bounded geometry, imported vertex-to-joint proximity, fixed anchors, correct arm windup and live pose transforms")
	g.queue_free()
	await process_frame
	quit()
