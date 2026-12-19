extends RefCounted
## A playable-character preview in a real-time scene above the sea.
const BRASS=Color("#dbab60")
const STAR=Color("#96f8ff")
const DARK=Color("#1d3246")
const INK=Color("#081629")
const PAPER=Color("#fff2d6")

static func stage(g:Node):
	g.clear_world()
	g.atmosphere(4)
	g.cam.position=Vector3(0,1.72,6.6)
	g.cam.fov=43.
	g.cam.look_at(Vector3(0,1.55,0))
	var sea:=PlaneMesh.new()
	sea.size=Vector2(370,370)
	sea.subdivide_depth=120
	sea.subdivide_width=120
	var surface:MeshInstance3D=g.mesh(g.world,sea,Vector3(0,-2.8,0),DARK)
	var m:=ShaderMaterial.new()
	m.shader=preload("res://water_surface.gdshader")
	surface.material_override=m
	var random:=RandomNumberGenerator.new()
	random.seed=7122
	for i in range(46):
		var x:=random.randf_range(-80,80)
		var h:=random.randf_range(6,26)
		var z:=random.randf_range(-105,-45)
		var rock:Node3D=g.cylinder(g.world,Vector3(x,h*.22-4,z),.45,random.randf_range(6,15),h,DARK)
		rock.rotation.z=sin(i)*.26
	for i in range(17):
		var p:=Vector3(random.randf_range(-28,28),random.randf_range(-1.2,8.),random.randf_range(-35,-12))
		var r:=random.randf_range(.54,2.)
		var isle:Node3D=g.node(g.world,p)
		g.cylinder(isle,Vector3.DOWN*r,r,.05,r*2.,DARK)
		g.cylinder(isle,Vector3.ZERO,r*.86,r,.25,Color("#34737a"))
		for j in range(3):
			g.RegionArt.gem(g,isle,Vector3(.43*(j-1)*r,.35*r,0),r*.13,r*(1.6 if j==1 else .8),STAR)
	var plinth:Node3D=g.node(g.world,Vector3(2.03,0,0))
	g.cylinder(plinth,Vector3(0,-2.26,0),2.1,1.2,4.,DARK)
	g.cylinder(plinth,Vector3.DOWN*.15,1.96,2.12,.3,Color("#39536a"))
	for radius in [1.27,1.81,2.07]:
		g.ring(plinth,Vector3.DOWN*.04,radius,BRASS if radius!=1.81 else STAR)
	var dial:Node3D=g.node(g.world,Vector3(3.34,1.97,-4.2))
	dial.name="Meridian"
	for r in [2.75,3.32]:
		var ring:Node3D=g.ring(dial,Vector3.ZERO,r,BRASS)
		ring.rotation.x=PI*.5
	for i in range(36):
		var a:=i*TAU/36.
		var n:Node3D=g.node(dial,Vector3(cos(a),sin(a),0)*3.04)
		n.rotation.z=a-PI*.5
		if i%6==0: g.RegionArt.gem(g,n,Vector3.ZERO,.19,1.08,STAR)
		else: g.box(n,Vector3.ZERO,Vector3(.043,.27,.09),BRASS,true)
	for i in range(64):
		var p:=Vector3(random.randf_range(-6,6),random.randf_range(-.6,5),random.randf_range(-7,2))
		g.motes.append({"n":g.ball(g.world,p,random.randf_range(.006,.021),STAR,true),"p":p,"phase":i*.78})
	model(g,3,1)

static func model(g:Node,people:int,style:int):
	if is_instance_valid(g.hero) and g.hero.get_parent()==g.world: g.hero.queue_free()
	g.hero=g.FactionArt.create(g,Vector3(2.03,0,0),people,g.TrialSim.STYLES[style])
	g.hero.rotation.y=2.62
	g.hero.scale=Vector3.ONE*1.27

# Reuse the same fade through sign-in, creation and reconnect. Several
# transitions can run within a single frame while a texture is uploading.
static var fade:GradientTexture2D
static func backdrop()->GradientTexture2D:
	if fade!=null: return fade
	var tex:=GradientTexture2D.new()
	tex.gradient=Gradient.new()
	tex.gradient.offsets=PackedFloat32Array([0.,.3,.64,1.])
	tex.gradient.colors=PackedColorArray([INK,Color(INK,.96),Color(INK,.04),Color(INK,.14)])
	tex.width=512
	tex.fill_to=Vector2(1,0)
	fade=tex
	return fade

static func column(g:Node)->VBoxContainer:
	g.stop_camera_drag()
	g.active=false
	g.remove_overlay()
	g.overlay=Control.new()
	g.ui.add_child(g.overlay)
	g.overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	g.overlay.theme=g.theme_for()
	var shade:=TextureRect.new()
	shade.texture=backdrop()
	g.overlay.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center:=CenterContainer.new()
	g.overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	center.anchor_right=.49
	var panel:=PanelContainer.new()
	panel.add_theme_stylebox_override("panel",StyleBoxEmpty.new())
	panel.custom_minimum_size.x=413
	center.add_child(panel)
	var v:=VBoxContainer.new()
	v.add_theme_constant_override("separation",13)
	panel.add_child(v)
	return v

static func line(g:Node,v:Node,txt:String,px:int,col:Color):
	var l:Label=g.label(v,txt,px,col)
	l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	return l

static func primary(g:Node,v:Node,txt:String,fn:Callable):
	var b:Button=g.button(v,txt,fn)
	b.custom_minimum_size.y=62
	b.add_theme_font_size_override("font_size",24)
	for state in ["normal","hover","pressed","focus"]:
		var style:=StyleBoxFlat.new()
		style.set_corner_radius_all(4)
		style.bg_color=Color("#f6ce87") if state=="normal" else Color("#ffe6ac")
		style.border_color=Color("#fff0bf")
		style.set_border_width_all(1)
		b.add_theme_stylebox_override(state,style)
		b.add_theme_color_override("font_"+state+"_color",INK)
	b.add_theme_color_override("font_color",INK)
	return b

static func show(g:Node):
	var v:=column(g)
	line(g,v,"✦     E L D R Y T H     ✦",17,STAR)
	var logo:=VBoxContainer.new()
	logo.add_theme_constant_override("separation",-19)
	v.add_child(logo)
	line(g,logo,"RADICAL",73,PAPER)
	line(g,logo,"ORIGINS",73,Color("#f3c781"))
	v.add_child(HSeparator.new())
	line(g,v,"A NEW LIFE BEYOND THE LIGHT",16,Color("#afd0df"))
	var space:=Control.new()
	space.custom_minimum_size.y=24
	v.add_child(space)
	primary(g,v,"Start Game",g.trial.start_game)
	var row:=HBoxContainer.new()
	v.add_child(row)
	var actions:=[g.button(row,"Settings",g.settings)]
	if g.trial.launch_invite.is_empty() and not g.trial.signed_in.is_empty(): actions.append(g.button(row,"Sign out",g.trial.sign_out))
	actions.append(g.button(row,"Quit",func():g.get_tree().quit()))
	for b in actions:
		b.flat=true
		b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size",17)
	var version:=Label.new()
	version.text=preload("res://release_info.gd").VERSION
	version.add_theme_color_override("font_color",Color("#a3bbc7"))
	version.add_theme_font_size_override("font_size",15)
	version.position=Vector2(24,678)
	g.overlay.add_child(version)
