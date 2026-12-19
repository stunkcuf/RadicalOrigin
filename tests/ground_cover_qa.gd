extends SceneTree
const Cover=preload("res://ground_cover.gd")
const Reach=preload("res://reach_art.gd")
const S=preload("res://trial_sim.gd")
func _initialize():call_deferred("run")
func fail(why:String):push_error(why);quit(2)
func run():
	if not "--isolated-local-qa" in OS.get_cmdline_user_args() or not OS.get_environment("XDG_DATA_HOME").contains("route-test-"):fail("Isolated test only");return
	var checked:=0
	var kinds:Dictionary={}
	var biomes:Dictionary={}
	for at in [Vector3(93,0,-158),Vector3(34,0,-152),Vector3(70,0,-215),Vector3(-46,0,-390),Vector3(-1042,0,-1666),Vector3(-96,0,-533),Vector3(0,0,0),Vector3(188,0,24),Vector3(400,0,-310)]:
		var cell:=Cover.key_at(at)
		for x in range(-1,2):
			for z in range(-1,2):
				var k:=cell+Vector2i(x,z)
				var sites:=Cover.sites(k,Reach.cover_height)
				if sites!=Cover.sites(k,Reach.cover_height) or sites.size()>Cover.SAMPLES:fail("Stable bounded generation");return
				for s in sites:
					var p:Vector3=s[0]
					var flat:=Vector3(p.x,0,p.z)
					if Cover.key_at(flat)!=k or Cover.protected(flat) or absf(p.y+.065-Reach.cover_height(flat))>.001 or p.y<.33:fail("Dry placement outside road/structure/resource or tile boundary");return
					kinds[s[1]]=true
					checked+=1
	for i in range(S.Land.Wild.LOCATIONS.size()):
		var base:Vector3=S.Land.Wild.point(S.Land.Wild.LOCATIONS[i])
		var p:=Cover.key_at(base)
		for x in range(-1,2):
			for z in range(-1,2):
				for s in Cover.sites(p+Vector2i(x,z),Reach.cover_height):
					biomes[Cover.zone(s[0])]=true
	if checked<2000 or kinds.size()!=3 or biomes.size()<8:fail("Expected diverse ground cover "+str([checked,kinds,biomes]));return
	var cover:=Cover.new()
	root.add_child(cover)
	cover.sampler=Reach.cover_height
	cover.follow(Vector3(93,0,-158))
	if cover.patches.size()!=2 or cover.pending.size()!=23:fail("Per-frame generation budget");return
	cover.follow(Vector3(93,0,-158),true)
	if cover.patches.size()!=25 or cover.pending.size()!=0:fail("Patch cap");return
	var old:Array=cover.patches.keys()
	cover.follow(Vector3(160,0,-160),true)
	if cover.patches.size()!=25 or old.all(func(k):return cover.patches.has(k)):fail("Stream move and eviction");return
	await process_frame
	cover.follow(Vector3(-1042,0,-1666),true)
	await process_frame
	var instances:=0
	for n in cover.patches.values():
		if n.get_child_count()>3:fail("Batch count");return
		for child in n.get_children():
			if not child is MultiMeshInstance3D or child.multimesh.instance_count>Cover.SAMPLES:fail("Unexpected objects or unbounded batch");return
			instances+=child.multimesh.instance_count
	if cover.get_child_count()!=25 or instances>25*Cover.SAMPLES:fail("Eviction/bounded draw data");return
	print("PASS: ",checked," deterministic checked placements, ",biomes.size()," biomes, all three decorative types, ",cover.patches.size()," active patches, ",instances," instances at remote leg, no collisions, 2 per-frame budget")
	cover.queue_free()
	await process_frame
	quit()
