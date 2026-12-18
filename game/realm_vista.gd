extends RefCounted
## Skyline, water and mechanical waygates. All decor is presentation-only.
const BRASS=Color("#b88752")
const BLUE=Color("#23394e")
const INK=Color("#182637")
const LIGHT=Color("#59d6e4")

static func environment(g:Node,tidal:bool):
	var scene:Node3D=g.world.get_parent() if g.world.name=="Windreach" else g.world
	for child in scene.get_children():
		if child is WorldEnvironment:
			var env:Environment=child.environment
			env.fog_density=.013 if tidal else .004
			env.fog_light_color=Color("#3e6382" if tidal else "#768aa7")
			env.ambient_light_color=Color("#a5c5f6")
			env.ambient_light_energy=.48
			var sky:ProceduralSkyMaterial=env.sky.sky_material
			sky.sky_top_color=Color("#0e2347" if tidal else "#314a78")
			sky.sky_horizon_color=Color("#6192ac" if tidal else "#edb28e")
			sky.ground_horizon_color=sky.sky_horizon_color
			sky.ground_bottom_color=BLUE
		if child is DirectionalLight3D:
			child.light_color=Color("#a6d9ff" if tidal else "#ffd4ac")
			child.light_energy=.93
			child.rotation_degrees=Vector3(-39,36,0)
	var rng:=RandomNumberGenerator.new()
	rng.seed=431 if tidal else 657
	for i in range(40 if tidal else 0):
		var angle:=TAU*float(i)/40.
		var h:=rng.randf_range(10,30)
		var pos:=Vector3(cos(angle),0,sin(angle))*(rng.randf_range(46,70) if tidal else rng.randf_range(515,550))
		if not tidal: pos.x-=48
		var peak:Node3D=g.cylinder(g.world,pos+Vector3(0,h*.4-3,0),rng.randf_range(.6,3),rng.randf_range(10,18),h,Color("#274456" if tidal else "#415568"))
		peak.rotation.z=rng.randf_range(-.25,.25)
		if i%3==0:
			var rock:=pos*(.77 if tidal else .92)+Vector3(0,rng.randf_range(8,18),0)
			g.cylinder(g.world,rock,2.8,.1,5.2,BLUE)
			g.cylinder(g.world,rock+Vector3(0,2.62,0),2.65,2.81,.28,BRASS)
			g.RegionArt.gem(g,g.world,rock+Vector3(0,4,0),.58,2.5,LIGHT)
	# Small, deterministic airborne particles. No gameplay lights or colliders.
	var sparks:=CPUParticles3D.new()
	sparks.amount=160
	sparks.lifetime=7
	sparks.preprocess=5
	sparks.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
	sparks.emission_box_extents=Vector3(16,2,20)
	sparks.gravity=Vector3(.045,.09,0)
	sparks.direction=Vector3(.4,.8,0)
	sparks.initial_velocity_min=.18
	sparks.initial_velocity_max=.48
	var mesh:=BoxMesh.new()
	mesh.size=Vector3(.045,.055,.045)
	mesh.material=g.material(LIGHT if tidal else Color("#ffd37d"),true)
	sparks.mesh=mesh
	sparks.position.y=1.8
	g.world.add_child(sparks)

static func water(g:Node,p:Vector3,size:Vector3,fall:=false,coastal:=false):
	var n:MeshInstance3D=g.box(g.world,p,size,BLUE)
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://coast_water.gdshader") if coastal else preload("res://realm_tides.gdshader")
	mat.set_shader_parameter("cascade",fall)
	n.material_override=mat
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func beacon(g:Node,parent:Node3D,p:Vector3,tint:Color,reach:float):
	var lamp:=OmniLight3D.new()
	lamp.light_color=tint
	lamp.light_energy=1.6
	lamp.omni_range=reach
	lamp.shadow_enabled=false
	parent.add_child(lamp)
	lamp.position=p

static func iris(g:Node,parent:Node3D,p:Vector3,r:float,tint:Color)->Node3D:
	var rotor:Node3D=g.node(parent,p)
	var outer:Node3D=g.ring(rotor,Vector3.ZERO,r,tint)
	outer.rotation.x=PI*.5
	var rim:Node3D=g.ring(rotor,Vector3.ZERO,r+.15,BRASS)
	rim.rotation.x=PI*.5
	for i in range(12):
		var a:=float(i)*TAU/12.
		var tooth:Node3D=g.box(rotor,Vector3(sin(a),cos(a),0)*(r+.11),Vector3(.14,.38 if i%3==0 else .23,.2),BRASS)
		tooth.rotation.z=-a
	var mesh:=QuadMesh.new()
	mesh.size=Vector2.ONE*r*2.
	var lens:MeshInstance3D=g.mesh(rotor,mesh,Vector3.ZERO,tint)
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://realm_aperture.gdshader")
	mat.set_shader_parameter("tint",tint)
	lens.material_override=mat
	lens.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return rotor

static func pennant(g:Node,parent:Node3D,p:Vector3,dye:Color):
	var n:Node3D=g.node(parent,p)
	g.box(n,Vector3(0,.05,0),Vector3(1.85,.11,.15),BRASS)
	g.box(n,Vector3(0,-1.56,0),Vector3(1.38,3.12,.08),dye)
	for side in [-1,1]:
		g.box(n,Vector3(side*.63,-1.55,.052),Vector3(.054,3.1,.022),BRASS)
		var slash:Node3D=g.box(n,Vector3(.31*side,-2.65,.065),Vector3(.08,.94,.04),BRASS)
		slash.rotation.z=-side*.78
	var jewel:Node3D=g.box(n,Vector3(0,-1.35,.055),Vector3(.67,.67,.065),BRASS)
	jewel.rotation.z=PI/4
	g.box(jewel,Vector3(0,0,.05),Vector3(.46,.46,.035),dye)
	g.box(jewel,Vector3(0,0,.08),Vector3(.2,.2,.04),LIGHT,true)

static func waterworks(g:Node,gate:Node3D)->Dictionary:
	environment(g,true)
	var machine:=iris(g,gate,Vector3(0,2.58,.58),1.96,LIGHT)
	g.RegionArt.gem(g,gate,Vector3(0,2.92,.67),.50,1.5,LIGHT)
	var gauges:Array=[]
	for side in [-1,1]:
		var x:float=side*9.9
		var n:Node3D=g.node(gate,Vector3(x,2.55,.52))
		iris(g,n,Vector3.ZERO,1.24,BRASS)
		var lamp:Node3D=g.node(n,Vector3.ZERO)
		g.RegionArt.gem(g,lamp,Vector3(0,.25,.32),.50,1.38,LIGHT)
		beacon(g,lamp,Vector3(0,0,.55),LIGHT,4.8)
		gauges.append(lamp)
		for dx in [3.9,7.1,12.9]:
			var support:Node3D=g.node(g.world,Vector3(side*dx,0,-5.75))
			g.box(support,Vector3(0,3.05,0),Vector3(1.04,6.1,1.38),BLUE)
			g.box(support,Vector3(0,5.6,0),Vector3(1.26,.4,1.62),BRASS)
			g.cylinder(support,Vector3(0,6.95,0),.22,.86,1.8,INK)
			g.RegionArt.gem(g,support,Vector3(0,8.1,0),.22,.81,LIGHT)
		for z in [-18,-10,0,10,18]:
			var tower:Node3D=g.node(g.world,Vector3(side*18.6,0,z))
			g.cylinder(tower,Vector3(0,4,0),1.6,2.25,9,BLUE)
			g.cylinder(tower,Vector3(0,8.6,0),2.0,2.0,.58,BRASS)
			g.cylinder(tower,Vector3(0,10,0),.45,2.2,2.5,INK)
			water(g,Vector3(side*16.12,4.2,z),Vector3(.26,8.5,1.66),true)
		for z in [-16,5,14]:
			g.box(g.world,Vector3(side*18.7,7.9,z),Vector3(1.7,.75,12),BLUE)
			g.box(g.world,Vector3(side*18.7,8.45,z),Vector3(1.8,.15,12),BRASS)
		for z in range(-22,24,2):
			g.box(g.world,Vector3(side*2.85,.116,z),Vector3(.095,.018,1.76),BRASS)
		pennant(g,g.world,Vector3(side*5.55,5.8,-4.42),Color("#086176"))
		beacon(g,g.world,Vector3(side*10,2.35,4),LIGHT,5.6)
	# Central spillway and aqueduct beyond the northern limit.
	for i in range(-3,4):
		var x:=i*5.0
		g.box(g.world,Vector3(x,6,-27),Vector3(1.25,12,2.8),BLUE)
		g.box(g.world,Vector3(x,10,-27),Vector3(1.55,.5,3.0),BRASS)
		if i<3: water(g,Vector3(x+2.5,5.7,-27),Vector3(3.8,11.4,.42),true)
	g.box(g.world,Vector3(0,11.9,-27),Vector3(32,1.3,3.1),BLUE)
	return {"wheel":machine,"gauges":gauges}

static func readable_label(label:Label3D):
	label.fixed_size=true
	label.pixel_size=.00065
	label.outline_size=9
	label.visibility_range_begin=3.25
	label.visibility_range_end=22
	label.visibility_range_end_margin=2
