extends SceneTree
const Host=preload("res://host.gd")
const Controller=preload("res://controller.gd")
const Title=preload("res://eldryth_title.gd")
var failures:Array=[]
var frames:Array=[]
var checks:=0
func _initialize():
	call_deferred("run")

func check(value:bool,reason:String):
	checks+=1
	if not value:
		failures.append(reason)
		push_error(reason)

func count_actors(g:Node3D)->int:
	var n:=0
	for child in g.world.get_children():
		if child.has_meta("authored_people"): n+=1
	return n

func projected(g:Node3D)->Dictionary:
	var lo:=Vector2(INF,INF)
	var hi:=Vector2(-INF,-INF)
	var behind:=0
	var verts:=0
	for mesh in g.hero.find_children("*","MeshInstance3D",true,false):
		if not mesh.is_visible_in_tree(): continue
		for surface in range(mesh.mesh.get_surface_count()):
			var points:PackedVector3Array=mesh.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
			for vertex in points:
				var p:Vector3=mesh.global_transform*vertex
				if g.cam.is_position_behind(p): behind+=1
				var screen:Vector2=g.cam.unproject_position(p)
				lo=lo.min(screen)
				hi=hi.max(screen)
				verts+=1
	return {"lo":[lo.x,lo.y],"hi":[hi.x,hi.y],"behind":behind,"verts":verts}

func check_projection(g:Node3D,size:Vector2i,people:int,style:int,view:String):
	var q:=projected(g)
	var panels:Array=g.overlay.find_children("*","PanelContainer",true,false)
	var panel:PanelContainer=panels[0]
	var rect:=panel.get_global_rect()
	q.merge({"size":[size.x,size.y],"people":people,"style":style,"view":view,"panel_right":rect.end.x,"panel_top":rect.position.y,"panel_bottom":rect.end.y})
	frames.append(q)
	check(q.verts>0 and q.behind==0 and q.lo[0]>=0. and q.lo[1]>=0. and q.hi[0]<=size.x and q.hi[1]<=size.y,"actor out of projection %s"%str(q))
	check(q.lo[0]>rect.end.x,"projected actor overlaps left panel %s"%str(q))
	check(rect.position.x>=0 and rect.end.x<=size.x and rect.position.y>=0 and rect.end.y<=size.y,"panel overflow %s"%str(q))

func choose(box:OptionButton,index:int):
	box.select(index)
	box.item_selected.emit(index)

func run():
	for size in [Vector2i(1024,576),Vector2i(1920,1080)]:
		var vp:=SubViewport.new()
		vp.size=size
		root.add_child(vp)
		var g:=Host.new()
		vp.add_child(g)
		var c:=Controller.new()
		c.g=g
		g.add_child(c)
		c.create_traveler({})
		await process_frame
		await process_frame
		var owner:Control=g.overlay
		var picker:OptionButton=owner.find_children("*","OptionButton",true,false)[2]
		var cam_before:Transform3D=g.cam.global_transform
		var fov:float=g.cam.fov
		check(not picker.disabled,"inspection disabled in creation")
		for p in range(5):
			for s in range(4):
				var previous_id:int=g.hero.get_instance_id()
				choose(c.race_entry,p)
				choose(c.style_entry,s)
				check(previous_id!=g.hero.get_instance_id() and count_actors(g)==1,"old duplicate actor")
				check(g.hero.get_meta("people")==p and g.hero.get_node("Rig/ArmR/ClassWeapon").get_meta("style")==c.Sim.STYLES[s],"wrong selected people/style")
				check(c.selected_identity()=={"name":"Preview Tester","people":p,"style":s},"identity altered")
				check(picker.selected==0 and absf(wrapf(g.hero.rotation.y-Title.creation_yaw(g,g.hero,false),-PI,PI))<.001,"not front on selection")
				check(g.hero.position.is_equal_approx(Vector3(2.03,0,0)) and g.hero.scale.is_equal_approx(Vector3.ONE*1.27),"root changed")
				check(g.cam.global_transform.is_equal_approx(cam_before) and g.cam.fov==fov,"camera changed")
				await process_frame
				check_projection(g,size,p,s,"front")
				choose(picker,1)
				var turn:Tween=g.hero.get_meta(Title.CREATION_TURN)
				turn.custom_step(.08)
				check_projection(g,size,p,s,"turn25")
				turn.custom_step(.08)
				check_projection(g,size,p,s,"turn50")
				turn.custom_step(.08)
				check_projection(g,size,p,s,"turn75")
				turn.custom_step(.10)
				check(absf(wrapf(g.hero.rotation.y-Title.creation_yaw(g,g.hero,true),-PI,PI))<.001,"side yaw wrong")
				check_projection(g,size,p,s,"side")
				choose(picker,0)
				var back:Tween=g.hero.get_meta(Title.CREATION_TURN)
				back.custom_step(.34)
				check(absf(wrapf(g.hero.rotation.y-Title.creation_yaw(g,g.hero,false),-PI,PI))<.001,"return yaw wrong")
		# Rapid selection and changing direction during an unfinished turn.
		choose(picker,1)
		var pending:Tween=g.hero.get_meta(Title.CREATION_TURN)
		pending.custom_step(.05)
		choose(picker,0)
		check(not pending.is_valid(),"interrupted tween leaked")
		choose(picker,1)
		var older:Node3D=g.hero
		var old_turn:Tween=older.get_meta(Title.CREATION_TURN)
		choose(c.race_entry,0)
		check(older.get_parent()==null and not old_turn.is_valid() and count_actors(g)==1,"rapid replacement not detached")
		choose(picker,1)
		var exit_turn:Tween=g.hero.get_meta(Title.CREATION_TURN)
		var back_button:Button
		for b in g.overlay.find_children("*","Button",true,false):
			if b.text=="Back": back_button=b
		check(is_instance_valid(back_button),"missing back button")
		back_button.pressed.emit()
		check(not exit_turn.is_valid() and not g.hero.has_meta(Title.CREATION_OWNER) and absf(g.hero.rotation.y-2.62)<.001,"back restore failed")
		var before_id:int=g.hero.get_instance_id()
		choose(picker,0)
		check(before_id==g.hero.get_instance_id() and absf(g.hero.rotation.y-2.62)<.001,"stale callback changed actor")
		c.create_traveler({})
		choose(c.race_entry,4)
		choose(c.style_entry,3)
		var enter:Button
		for b in g.overlay.find_children("*","Button",true,false):
			if b.text=="Enter Eldryth": enter=b
		check(is_instance_valid(enter),"missing enter button")
		enter.pressed.emit()
		check(c.captured_identity=={"name":"Preview Tester","people":4,"style":3},"enter changed identity")
		check(not g.hero.has_meta(Title.CREATION_OWNER) and absf(g.hero.rotation.y-2.62)<.001,"enter restore failed")
		# Existing non-creation title model retains stock yaw.
		Title.model(g,1,0)
		check(absf(g.hero.rotation.y-2.62)<.001 and not g.hero.has_meta(Title.CREATION_OWNER),"stock title model changed")
		await process_frame
		# No positive stage marker: retain stock selection, disable new control,
		# and never mark or turn a non-preview actor.
		var meridian:Node3D=g.world.get_node("Meridian")
		meridian.name="NonTitleMarker"
		c.create_traveler({})
		var fallback:OptionButton=g.overlay.find_children("*","OptionButton",true,false)[2]
		check(fallback.disabled and not g.hero.has_meta(Title.CREATION_OWNER) and absf(g.hero.rotation.y-2.62)<.001,"nonpreview fallback did not retain stock")
		choose(fallback,1)
		check(absf(g.hero.rotation.y-2.62)<.001,"disabled fallback callback touched actor")
		g.remove_overlay()
		meridian.name="Meridian"
		await process_frame
		vp.queue_free()
		await process_frame
	var output=FileAccess.open("user://qa.json",FileAccess.WRITE)
	output.store_string(JSON.stringify({"checks":checks,"failures":failures,"projections":frames},"  "))
	print("CREATION SOURCE FIXTURE checks=",checks," failures=",failures.size()," projections=",frames.size()," output=",ProjectSettings.globalize_path("user://qa.json"))
	quit(0 if failures.is_empty() else 1)
