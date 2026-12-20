extends Node3D
## Read-only world-placement review. This uses the main game's actual
## continent streaming, height model, approved asset and authoritative walk
## implementation; no realm connection, campaign save, or progression.
const Site=preload("res://capital_beacon_site.gd")
const Art=preload("res://capital_beacon_art.gd")
const Wild=preload("res://continent.gd")
const Reach=preload("res://reach_art.gd")
const Sim=preload("res://trial_sim.gd")
const START:=Vector3(0.,0.,46.)
var sim:=Sim.new()
var pos:=Site.CENTER+START
var land:Node3D
var cam:Camera3D
var yaw:=0.
var pitch:=.18
var label:Label
var test_failures:=0

func _ready():
	if not Site.enabled:
		push_error("Launch with --capital-beacon-candidate. No game data changed.")
		get_tree().quit(2)
		return
	sim.phase="outpost"
	var env:=WorldEnvironment.new()
	env.environment=Environment.new()
	var sky:=Sky.new()
	var mat:=ProceduralSkyMaterial.new()
	mat.sky_top_color=Color("#426f9b")
	mat.sky_horizon_color=Color("#c6dce5")
	mat.ground_horizon_color=Color("#b3bbaa")
	mat.ground_bottom_color=Color("#414c3f")
	sky.sky_material=mat
	env.environment.sky=sky
	env.environment.background_mode=Environment.BG_SKY
	env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color=Color("#c3d4e8")
	env.environment.ambient_light_energy=.75
	add_child(env)
	var sun:=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-48,-42,0)
	sun.light_color=Color("#fff0d5")
	sun.light_energy=1.25
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=115.
	add_child(sun)
	land=Wild.new()
	land.name="ActualContinent"
	add_child(land)
	var asset:=Art.mount(self)
	cam=Camera3D.new()
	cam.current=true
	cam.fov=75.
	cam.near=.08
	cam.far=810.
	add_child(cam)
	reset()
	if DisplayServer.get_name()!="headless":
		land.follow(pos,true)
	var canvas:=CanvasLayer.new()
	add_child(canvas)
	var panel:=PanelContainer.new()
	panel.position=Vector2(14,14)
	canvas.add_child(panel)
	var margin:=MarginContainer.new()
	for k in ["margin_top","margin_bottom","margin_left","margin_right"]:margin.add_theme_constant_override(k,12)
	panel.add_child(margin)
	var box:=VBoxContainer.new()
	margin.add_child(box)
	var title:=Label.new()
	title.text="ELDRYTH CORE  |  CAPITAL BEACON"
	title.add_theme_font_size_override("font_size",23)
	box.add_child(title)
	var controls:=Label.new()
	controls.text="WASD move · Right mouse look · R reset · 1–4 approach views · Esc quit"
	box.add_child(controls)
	label=Label.new()
	box.add_child(label)
	if "--test" in OS.get_cmdline_user_args():call_deferred("check",asset)

func reset(side:=0):
	var t:=side*PI/2.
	pos=Site.CENTER+START.rotated(Vector3.UP,t)
	yaw=t
	pitch=.14
	update_camera()

func update_camera():
	cam.position=Vector3(pos.x,Reach.height_at(pos)+1.68,pos.z)
	cam.rotation=Vector3(pitch,yaw,0.)
	if is_instance_valid(label):
		label.text="World coordinates %.0f, %.0f | Elevation %.2f m | %.1f m to Beacon"%[pos.x,pos.z,Reach.height_at(pos),Site.distance(pos)]

func _physics_process(dt):
	if not is_instance_valid(cam) or "--test" in OS.get_cmdline_user_args():return
	var v:=Vector3(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),0.,float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W)))
	if v.length_squared()>0.:
		pos=sim.walk(pos,v.normalized().rotated(Vector3.UP,yaw)*5.2*minf(dt,.05),.55)
	update_camera()

func _unhandled_input(event):
	if "--test" in OS.get_cmdline_user_args():return
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_RIGHT:
		Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if event.pressed else Input.MOUSE_MODE_VISIBLE
	if event is InputEventMouseMotion and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
		yaw-=event.relative.x*.003
		pitch=clampf(pitch-event.relative.y*.003,-1.4,1.4)
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode==KEY_R:reset()
		elif event.keycode>=KEY_1 and event.keycode<=KEY_4:reset(event.keycode-KEY_1)
		elif event.keycode==KEY_ESCAPE:get_tree().quit()

func verify(condition:bool,description:String):
	print(("PASS " if condition else "FAIL ")+description)
	if not condition:test_failures+=1

func check(asset:Node3D):
	# Validate exact imported geometry, location, relative elevation and both
	# candidate and default feature behavior in a blank-save test process.
	var model:=asset.get_node("ApprovedBeaconV1")
	var meshes:=model.find_children("*","MeshInstance3D",true,false)
	var tris:=0
	var surfaces:=0
	var bounds:=AABB()
	var first:=true
	for n in meshes:
		var m:=n as MeshInstance3D
		var local:=asset.global_transform.affine_inverse()*m.global_transform
		var b:=local*m.mesh.get_aabb()
		bounds=b if first else bounds.merge(b)
		first=false
		for i in range(m.mesh.get_surface_count()):
			var arrays:=m.mesh.surface_get_arrays(i)
			tris+=arrays[Mesh.ARRAY_INDEX].size()/3
			surfaces+=1
	verify(meshes.size()==1 and tris==18416 and surfaces==8 and absf(bounds.size.y-50.2)<.05,"exact approved mesh geometry (1 mesh, 8 surfaces, 18,416 triangles, 50.2 m)")
	verify(asset.position.is_equal_approx(Site.CENTER+Vector3.UP*Site.BASE_Y) and Wild.province(Site.CENTER)==8,"stable dry Eldryth Core world position and full scale")
	verify(absf(Wild.height(Site.CENTER)-Site.BASE_Y)<.01 and absf(Wild.raw_surface(Site.CENTER+Vector3(23,0,0))-Site.BASE_Y)<.01,"flat foundation and walkable apron")
	verify(Wild.Capital.clearing(Site.CENTER+Vector3(20,0,0)) and not Wild.Capital.clearing(Site.CENTER+Vector3(50,0,0)),"bounded vegetation exclusion")
	verify(is_equal_approx(asset.get_node("ApprovedPreviewBeam").position.y,65.2),"approved beam placement")
	var grid:=Vector2i((Vector2(Site.CENTER.x-Wild.BASIN.x,Site.CENTER.z-Wild.BASIN.z)/Wild.TILE).floor())
	var tile:Node3D=land.patch(grid)
	var ground:=tile.get_child(0) as MeshInstance3D
	var ground_mesh:=ground.mesh.surface_get_arrays(0)
	var close_vertices:=0
	var flat_vertices:=0
	for v in ground_mesh[Mesh.ARRAY_VERTEX]:
		if Site.distance(tile.position+v)<18.:
			close_vertices+=1
			if absf(v.y-(Site.BASE_Y-.055))<.01:flat_vertices+=1
	verify(close_vertices>0 and close_vertices==flat_vertices,"actual streamed terrain tile matches level foundation")
	tile.queue_free()
	for i in range(4):
		var heading:=Vector3(0,0,1).rotated(Vector3.UP,PI/2*i)
		var pos_test:=Site.CENTER+heading*18
		var top:=false
		for tick in range(90):
			pos_test=sim.walk(pos_test,-heading*.17,.55)
			top=top or Reach.height_at(pos_test)>Site.BASE_Y+3.
		verify(top and Site.distance(pos_test)>=7.40 and Site.distance(pos_test)<8.0,"approach %d: climb to promenade and stop at sanctuary (r=%.2f, y=%.2f)"%[i+1,Site.distance(pos_test),Reach.height_at(pos_test)])
		var back:=pos_test
		for tick in range(90):back=sim.walk(back,heading*.17,.55)
		verify(Site.distance(back)>18. and absf(Reach.height_at(back)-Site.BASE_Y)<.01,"approach %d: return down stairs"%[i+1])
	var diagonal:=Vector3(1,0,1).normalized()
	var outside:=Site.CENTER+diagonal*18.
	for k in range(80):outside=sim.walk(outside,-diagonal*.19,.55)
	verify(Site.distance(outside)>=13.74,"side wall prevents cross-plinth shortcuts")
	var stuck:=Site.CENTER
	for k in range(110):stuck=sim.walk(stuck,Vector3(0,0,.17),.55)
	verify(Site.distance(stuck)>17.,"old save inside footprint has outward escape path")
	# A dodge-sized segment may not tunnel through the outer wall.
	var jump:=sim.walk(Site.CENTER+diagonal*19.,-diagonal*12.,.55)
	verify(Site.distance(jump)>=13.74,"swept collision rejects tunnelling")
	var far:=Site.CENTER+Vector3(80,0,80)
	var enabled_y:=Wild.height(far)
	Site.enabled=false
	verify(is_equal_approx(enabled_y,Wild.height(far)) and sim.walk(Site.CENTER+Vector3(0,0,7),Vector3(0,0,-1)).is_equal_approx(Site.CENTER+Vector3(0,0,6)),"default live behavior and distant terrain unchanged when flag disabled")
	Site.enabled=true
	# Save a cartographic height/footprint image for the review, not a screenshot.
	var image:=Image.create_empty(400,400,false,Image.FORMAT_RGB8)
	for y in range(400):
		for x in range(400):
			var p:=Site.CENTER+Vector3((x-199.5)*.35,0,(y-199.5)*.35)
			var height:=Wild.height(p)
			var c:=Wild.paint(p,height,Wild.province(p))
			c*=clampf(.92+(height-Wild.height(p+Vector3(-1,0,-1)))*.13,.60,1.15)
			var r:=Site.distance(p)
			if r<=13.2:c=Color("#b3a998") if r>6.9 else Color("#e7d6a8")
			if r<=10.8 and r>6.9:c=Color("#c8beb1")
			if Site.ramp(Vector2(p.x-Site.CENTER.x,p.z-Site.CENTER.z),0.):c=Color("#e7bc70")
			if r<1.:c=Color("#ffe9a1")
			image.set_pixel(x,y,c)
	if "--map" in OS.get_cmdline_user_args():image.save_png("user://capital-beacon-placement-map.png")
	print("CAPITAL_BEACON_WORLD_RESULT failures=",test_failures)
	get_tree().quit(0 if test_failures==0 else 1)
