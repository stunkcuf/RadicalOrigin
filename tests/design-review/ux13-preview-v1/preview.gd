extends Node3D
# Private design review of the exact approved U-X13 model revision 2.
# No access to campaign profiles, credentials, network, or production.
const APPROVED := preload("res://ux13-v2.glb")
const SPEED := 3.4
const HEIGHT := 2.153
var player: CharacterBody3D
var model: Node3D
var camera: Camera3D
var sun: DirectionalLight3D
var world: WorldEnvironment
var hud: Label
var yaw := 0.35
var pitch := 0.11
var radius := 4.3
var dark := false
var ticks := 0
var test := false
var failed := false
var test_start := Vector3.ZERO

func material(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = .82
	return m

func box(n: String, size: Vector3, p: Vector3, c: Color, solid := false):
	var v := MeshInstance3D.new()
	var m := BoxMesh.new()
	m.size = size
	v.mesh = m
	v.material_override = material(c)
	v.position = p
	v.name = n
	add_child(v)
	if solid:
		var b := StaticBody3D.new()
		b.position = p
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		col.shape = shape
		b.add_child(col)
		add_child(b)

func bind(action: String, key: Key):
	InputMap.add_action(action)
	var e := InputEventKey.new()
	e.physical_keycode = key
	InputMap.action_add_event(action, e)

func _ready():
	test = "--test" in OS.get_cmdline_user_args()
	for entry in [["forward",KEY_W],["back",KEY_S],["left",KEY_A],["right",KEY_D],["near",KEY_Z],["far",KEY_X],["light",KEY_L],["reset",KEY_R]]:
		bind(entry[0],entry[1])
	world = WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	add_child(world)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45,-35,0)
	sun.shadow_enabled = true
	add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-22,140,0)
	fill.light_color = Color(.55,.75,.95)
	fill.light_energy = .65
	add_child(fill)
	box("Neutral review plane",Vector3(20,.2,20),Vector3(0,-.1,0),Color(.19,.23,.26),true)
	for i in range(-9,10):
		box("Grid X",Vector3(.025,.01,19),Vector3(i,.005,0),Color(.26,.31,.34))
		box("Grid Z",Vector3(19,.01,.025),Vector3(0,.005,i),Color(.26,.31,.34))
	# Collision rails are simple review props rather than proposed world assets.
	for sign_ in [-1,1]:
		box("Review boundary",Vector3(.12,.26,20),Vector3(sign_*9.7,.13,0),Color(.48,.51,.52),true)
		box("Review boundary",Vector3(20,.26,.12),Vector3(0,.13,sign_*9.7),Color(.48,.51,.52),true)
	box("1.8 metre marker",Vector3(.12,1.8,.12),Vector3(1.65,.9,0),Color(.77,.64,.36))
	player = CharacterBody3D.new()
	player.name = "ReviewPlayer"
	player.floor_snap_length = .15
	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.height = HEIGHT
	capsule.radius = .34
	collision.shape = capsule
	collision.position.y = HEIGHT/2
	player.add_child(collision)
	model = APPROVED.instantiate()
	model.name = "ApprovedUX13ModelR2"
	player.add_child(model)
	add_child(player)
	camera = Camera3D.new()
	camera.current = true
	camera.fov = 58
	camera.near = .045
	add_child(camera)
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := PanelContainer.new()
	panel.position = Vector2(16,16)
	layer.add_child(panel)
	var pad := MarginContainer.new()
	for side in ["margin_left","margin_right","margin_top","margin_bottom"]:
		pad.add_theme_constant_override(side,12)
	panel.add_child(pad)
	var lines := VBoxContainer.new()
	pad.add_child(lines)
	var heading := Label.new()
	heading.text = "U-X13  /  PRIVATE CHARACTER REVIEW"
	heading.add_theme_font_size_override("font_size",23)
	lines.add_child(heading)
	hud = Label.new()
	lines.add_child(hud)
	reset()
	if test:
		verify_import()

func reset():
	player.position = Vector3(0,.04,0)
	player.velocity = Vector3.ZERO
	model.rotation.y = 0
	yaw = .35
	pitch = .11
	radius = 4.3
	dark = false
	set_lighting()
	update_camera()

func set_lighting():
	world.environment.background_color = Color(.035,.055,.085) if dark else Color(.38,.45,.51)
	world.environment.ambient_light_color = Color(.22,.38,.55) if dark else Color(.78,.84,.9)
	world.environment.ambient_light_energy = .45 if dark else .75
	sun.light_color = Color(.62,.78,1) if dark else Color(1,.92,.8)
	sun.light_energy = .65 if dark else 1.5

func update_camera():
	var target := player.position+Vector3(0,1.13,0)
	var off := Vector3(sin(yaw)*cos(pitch),sin(pitch),cos(yaw)*cos(pitch))*radius
	camera.position = target+off
	camera.look_at(target,Vector3.UP)
	hud.text = "WASD move  |  Hold right mouse to orbit  |  Z / X zoom\nL lighting  |  R reset  |  Esc quit\n%s · static approved mesh, no rig or animation yet" % ("Cool low light" if dark else "Neutral daylight")

func _unhandled_input(event):
	if event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		yaw -= event.relative.x*.005
		pitch = clampf(pitch+event.relative.y*.004,-.35,1.1)
	if event.is_action_pressed("light"):
		dark = not dark
		set_lighting()
	if event.is_action_pressed("reset"):
		reset()
	if event.is_action_pressed("ui_cancel") and not test:
		get_tree().quit()

func _physics_process(dt: float):
	var input := Input.get_vector("left","right","forward","back")
	if test:
		ticks+=1
		if ticks == 20:
			test_start = player.position
		if ticks >= 20 and ticks < 80:
			input = Vector2(0,-1)
		if ticks == 80:
			check(player.position.distance_to(test_start)>2.7,"actual capsule movement")
			check(player.is_on_floor(),"floor collision")
			yaw = PI
			pitch = .5
			radius = 2.0
			dark = true
			set_lighting()
		if ticks == 81:
			check(absf(camera.position.distance_to(player.position+Vector3(0,1.13,0))-2.0)<.01,"orbit and zoom")
			check(sun.light_energy<1,"low-light toggle")
			player.position = Vector3(9,0.04,0)
			yaw = 0
		if ticks >= 85 and ticks < 125:
			input = Vector2(1,0)
		if ticks == 125:
			check(player.position.x < 9.40,"boundary collision")
			reset()
			check(player.position.length()<.1 and not dark and radius==4.3,"reset")
			print("UX13_PREVIEW_RESULT ", "FAIL" if failed else "PASS")
			get_tree().quit(1 if failed else 0)
	var direction := Basis(Vector3.UP,yaw)*Vector3(input.x,0,input.y)
	player.velocity.x=direction.x*SPEED
	player.velocity.z=direction.z*SPEED
	player.velocity.y=0.0 if player.is_on_floor() else player.velocity.y-9.8*dt
	if direction.length_squared()>.01:
		model.rotation.y=lerp_angle(model.rotation.y,atan2(direction.x,direction.z),minf(dt*9,1))
	player.move_and_slide()
	radius = clampf(radius+Input.get_axis("near","far")*dt*2,1.7,7.5)
	update_camera()

func check(condition: bool, label: String):
	print("UX13_QA ", "PASS " if condition else "FAIL ",label)
	if not condition:
		failed=true

func verify_import():
	var triangles:=0
	var count:=0
	var bounds:=AABB()
	for n in model.find_children("*","MeshInstance3D",true,false):
		var mesh_node := n as MeshInstance3D
		var local_bounds := mesh_node.global_transform * mesh_node.mesh.get_aabb()
		bounds = local_bounds if count==0 else bounds.merge(local_bounds)
		count+=1
		for i in mesh_node.mesh.get_surface_count():
			var a:=mesh_node.mesh.surface_get_arrays(i)
			var indices:Variant=a[Mesh.ARRAY_INDEX]
			triangles+=int(indices.size()/3) if indices!=null and indices.size()>0 else int(a[Mesh.ARRAY_VERTEX].size()/3)
	print("UX13_QA imported meshes=",count," triangles=",triangles," bounds=",bounds)
	check(count==331 and triangles==126088 and absf(bounds.size.y-HEIGHT)<.01,"approved mesh identity and scale")
