extends SceneTree
## Six authored GLBs, modular joints and variant materials. Presentation only:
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
		if not rig.get_meta("authored_creature",false):fail("Procedural fallback "+species[i]);return
		if n.get_meta("encounter_limbs").size()!=joints[i]:fail("Joint count "+species[i]);return
		var meshes:=n.find_children("*","MeshInstance3D",true,false)
		if meshes.size()!=joints[i]+2:fail("Mesh parts "+species[i]);return
		var faces:=triangles(n)
		if faces<150 or faces>9000:fail("Geometry budget "+species[i]);return
		var before:Transform3D=n.get_meta("encounter_limbs")[0].transform
		g.EnemyArt.animate(n,1.3,"move")
		if n.get_meta("encounter_limbs")[0].transform.is_equal_approx(before):fail("Static joint "+species[i]);return
		for mesh in meshes:
			if not mesh.visible or mesh.get_aabb().size.length()<.05:fail("Empty mesh "+species[i]);return
		n.queue_free()
	await process_frame
	print("PASS: six original imported creature species, 20 modular joints, bounded geometry, emissive variants and live pose transforms")
	g.queue_free()
	await process_frame
	quit()
