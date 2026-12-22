extends SceneTree
const Story=preload("res://realm_story.gd")
const Book=preload("res://realm_story_art.gd")
const Art=preload("res://realm_atlas_art.gd")
const Atlas=preload("res://realm_atlas.gd")
const Job=preload("res://field_contracts.gd")
const Contract=preload("res://contract_art.gd")
const Field=preload("res://trail_commissions.gd")
const Props=preload("res://field_object.gd")
const Land=preload("res://reach_art.gd")
const Release=preload("res://release_info.gd")
var g:Node
var count:=0
var errors:=0
var seen:Dictionary={}
var dest:String
func _initialize():run.call_deferred()
func test(ok:bool,msg:String):
	count+=1
	if not ok:
		push_error(msg)
		errors+=1
func sample(slot:Node3D):
	for r in [5.,13.,15.,13.,11.,135.,5.]:
		slot.evaluate(slot.global_position+Vector3.RIGHT*r)
		if r>120.:
			test(slot.live==null,"Unloaded")
			continue
		var far:bool=slot.has_far and (r==15. or r==13. and slot.is_far)
		test(is_instance_valid(slot.live) and slot.is_far==far,"Distance "+slot.name)
		var key:String=slot.asset+("-far" if far else "")+".glb"
		test(slot.live.scene_file_path==Props.BASE+key,"Mount "+key)
		test(slot.live.global_position.distance_to(slot.global_position)<.005,"Pivot")
		if not seen.has(key):
			var bounds:=AABB()
			for mesh:MeshInstance3D in slot.live.find_children("*","MeshInstance3D",true,false):
				var part:AABB=slot.global_transform.affine_inverse()*mesh.global_transform*mesh.get_aabb()
				bounds=part if not bounds.has_surface() else bounds.merge(part)
			seen[key]=bounds
			test(bounds.has_volume(),"Volume "+key)
			test(bounds.position.y<.08 or key.contains("_crystal"),"Height "+key+" "+str(bounds))
			print(key," ",bounds.position.snappedf(.01)," to ",bounds.end.snappedf(.01))
func shot(name_:String,p:Vector3,arm:Vector3,focus:float):
	if DisplayServer.get_name()=="headless":return
	g.cam.current=true
	g.cam.position=p+arm
	g.cam.look_at(p+Vector3.UP*focus)
	for i in 7:await RenderingServer.frame_post_draw
	test(root.get_texture().get_image().save_png(dest+"/"+name_+".png")==OK,"Capture")
func run():
	dest=OS.get_environment("XDG_DATA_HOME")
	if not "--isolated-local-qa" in OS.get_cmdline_user_args() or not dest.contains("roster-play-"):quit(3);return
	test(Release.BUILD==3140,"Release")
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.clear_world()
	g.overlay.hide()
	g.atmosphere(5)
	for i in [2,3]:
		var st:={"region":i}
		test(Job.accept(st,i),"Accept")
		if i==2:test(not Job.visit(st,2,0),"Reject Return first")
		for k in ([1,2,0] if i==2 else [2,0,1]):
			var site:Vector3=Job.sites(i)[k].p
			var obj:=Contract.make(g,i,k,site)
			test(obj.position==site and obj.get_meta("contract_site")==k,"Contract anchor")
			sample(obj.get_child(0))
			test(Job.visit(st,i,k) and not Job.visit(st,i,k),"Visit once")
			st=JSON.parse_string(JSON.stringify(st))
			obj.queue_free()
		test(Job.record(st,i).status=="ready" and not Job.claim(st,i).is_empty() and Job.claim(st,i).is_empty(),"Claim once")
	await process_frame
	var terrain:=preload("res://continent.gd").new()
	g.world.add_child(terrain)
	var book:=Book.new()
	var frame:={"regional_quests":true,"story":Story.EMPTY.duplicate(),"players":{2:{"p":Vector3.ZERO}}}
	for i in [2,3]:
		var c:Vector3=Story.Land.SITES[i]
		terrain.follow(c,true)
		frame.players[2].p=c
		book.update(g,frame,2)
		test(book.index==i and book.witnesses.size()==3,"Shared quest "+str(i))
		for j in 3:
			var key:String=Props.TERMINALS[j] if i==2 else Props.MEMORIES[j]
			var obj:Node3D=book.root.find_child(key,true,false)
			test(obj!=null,"Shared object "+key)
			var at:Vector3=c+Story.SHARDS[j]
			test(obj.global_position.distance_to(at)<Story.REACH,"Within interaction area")
			if j<2:
				test(book.witnesses[j].actor.global_position.is_equal_approx(at) and obj.global_position.distance_to(at)>1.5,"No overlap")
			else:
				test(obj.global_position.is_equal_approx(at),"Evidence location")
			sample(obj)
			if j==2:await shot("circuit" if i==2 else "memories",at,Vector3(2.35,2.,4.25),1.48)
		frame.story[i]=Story.TALK|7
		book.update(g,frame,2)
		for w in book.witnesses:test(w.label.text.contains("✓"),"Evidence marked")
	book.root.queue_free()
	terrain.queue_free()
	await process_frame
	Land.create(g)
	var hub:=Art.cartographer(g)
	await shot("survey",Atlas.CARTOGRAPHER,Vector3(3.75,2.5,5.8),1.75)
	var field:=Art.scout(g)
	var stage:=Atlas.advance(0,Atlas.hub_operation(0,Atlas.CARTOGRAPHER))
	Art.update_hub(g,hub,stage)
	test(stage==1 and not hub.ring.visible,"Brief available")
	stage=Atlas.advance(stage,Atlas.field_operation(stage,Atlas.SCOUT))
	test(stage==2,"Brief complete")
	for key in ["survey_frame","survey_desk","survey_tripod"]:sample(g.world.find_child(key,true,false))
	for j in [2,0,1]:
		Art.update_field(g,field,stage,"wilds")
		var item:Dictionary=field.echoes[j]
		var p:Vector3=Atlas.POINTS[j]
		test(item.available.visible and not item.saved.visible,"Active")
		var prop:Node3D=item.available.get_parent().get_node("echo_pylon_base")
		sample(prop)
		sample(item.available.get_node("echo_active_crystal"))
		stage=Atlas.advance(stage,Atlas.field_operation(stage,p))
		Art.update_field(g,field,stage,"wilds")
		test(item.saved.visible and not item.available.visible and Atlas.field_operation(stage,p)=="","Personal chart saved")
		sample(item.saved.get_node("echo_saved_crystal"))
	test(stage==Atlas.READY and Atlas.advance(stage,Atlas.hub_operation(stage,Atlas.CARTOGRAPHER))==Atlas.COMPLETE,"Atlas turn in")
	var veins:=Field.art(g,Land.height_at)
	test(veins.size()==21,"21 commissions")
	for i in veins.size():
		var d:Dictionary=veins[i]
		Field.update(veins,1<<i)
		test(d.root.visible and d.spent.visible and not d.crystals.visible,"Reforming")
		test(d.spent.rotation.is_equal_approx(d.crystals.rotation),"Stable heading")
		if i==0:sample(d.spent)
		Field.update(veins,0)
		test(not d.spent.visible and d.crystals.visible,"Restored")
		if i==0:sample(d.crystals)
		Field.update(veins,-1)
		test(not d.root.visible,"Hide undiscovered")
	var mineral:=Field.deposit(g,Vector3(-7,0,2),Land.height_at,0)
	Field.update([mineral],0)
	await shot("ore",mineral.root.position,Vector3(2.65,2.35,5.1),.82)
	Field.update([mineral],1)
	await shot("reforming",mineral.root.position,Vector3(2.65,2.35,5.1),.82)
	test(seen.size()==21,"All 21 mounted")
	print("FIELD ",count-errors,"/",count," tests across ",seen.size()," unique GLBs")
	g.queue_free()
	await process_frame
	await process_frame
	quit(0 if errors==0 else 2)
