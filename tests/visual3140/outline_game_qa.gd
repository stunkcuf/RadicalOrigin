extends SceneTree
const C=preload("res://enemy_combat.gd")
const P=preload("res://trial_protocol.gd")
const Reach=preload("res://reach_art.gd")
var checks:=0
var failed:=0
var points:=0
func _initialize():run.call_deferred()
func claim(ok:bool,msg:String):
	checks+=1
	if not ok:
		if failed<5:push_error(msg)
		failed+=1
func slope(p:Vector3)->float:return .38*sin(.74*p.x)+p.z*.11
func validate(n:MeshInstance3D,c:Dictionary,raised:float):
	var a:ArrayMesh=n.mesh
	claim(a.get_surface_count()==2,"Two opaque strips")
	var grounded:=true
	var bounded:=true
	for i in a.get_surface_count():
		var mat:=a.surface_get_material(i) as StandardMaterial3D
		claim(mat.transparency==BaseMaterial3D.TRANSPARENCY_DISABLED and not mat.emission_enabled,"No bloom or wash")
		for v:Vector3 in a.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]:
			points+=1
			var flat:Vector3=Vector3(v.x,0,v.z)
			if absf(v.y-slope(flat+c.center)-raised)>.0004:grounded=false
			var inside:=0.
			if c.shape=="circle":inside=c.radius-flat.length()
			else:
				var along:=flat.dot(c.dir)
				var side:=absf(flat.dot(Vector3(-c.dir.z,0,c.dir.x)))
				inside=minf(c.length*.5-absf(along),c.width*.5-side)
			if inside<-.001 or inside>.151:bounded=false
	claim(grounded,"Draped across terrain "+c.kind)
	claim(bounded,"Within server perimeter "+c.kind)
func run():
	var dir:=OS.get_environment("XDG_DATA_HOME")
	if not "--isolated-local-qa" in OS.get_cmdline_user_args() or not dir.contains("roster-play-"):quit(3);return
	var g:Node=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.clear_world()
	g.overlay.hide()
	for kind in P.CASTS:
		for enraged in [false,true]:
			var c:=C.cast(kind,Vector3(2.7,0,7),Vector3(-3.4,0,2.18),enraged)
			var saved:=c.duplicate(true)
			var warn:=C.warning(g,c,slope)
			var boundary:=warn.mesh
			validate(warn,c,.052)
			for t in [-1.,0.,.12,.33,.65,.99,1.,1.2]:
				C.warning_progress(warn,t)
				claim(warn.mesh==boundary and warn.get_meta("cast_progress")==clampf(t,0.,1.),"Fixed boundary")
				validate(warn.get_node("CastTiming"),c,.06)
			claim(saved==c and C.contains(c,c.center),"Server cast untouched")
			warn.free()
	if DisplayServer.get_name()!="headless":
		g.atmosphere(5)
		Reach.create(g)
		g.cam.current=true
		for spec in [["pulse",Vector3(-2.,0.,-4.),Vector3(0,0,0)],["lance",Vector3(-4,0,4),Vector3(3,0,-4)],["shock",Vector3.ZERO,Vector3.FORWARD]]:
			var cast:=C.cast(spec[0],spec[1],spec[2])
			var mark:=C.warning(g,cast,Reach.height_at)
			C.warning_progress(mark,.62)
			g.cam.position=cast.center+Vector3(1,6.,6.5)
			g.cam.look_at(cast.center)
			for k in 6:await RenderingServer.frame_post_draw
			claim(root.get_texture().get_image().save_png(dir+"/"+spec[0]+".png")==OK,"capture")
			mark.free()
	print("OUTLINE ",checks-failed,"/",checks," ",points," vertices across ",P.CASTS.size()," attacks")
	g.queue_free()
	await process_frame
	await process_frame
	quit(0 if failed==0 else 2)
