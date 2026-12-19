extends RefCounted
## Original hostile fauna and constructs of Eldryth. The rigs deliberately avoid
## the humanoid player silhouettes, and are animated by movement and cast state.
const F=preload("res://faction_art.gd")
const R=preload("res://region_art.gd")
const Gait=preload("res://creature_gait.gd")
const RED=Color("#ff7355")
const AMBER=Color("#ffaf67")

# Six original Blender-authored modular creature bodies. Imported meshes share
# resources across every encounter. Authority positions, hit radii, health,
# casts and rewards remain data owned by the simulation.
const CREATURE_MODELS={
	"shore":preload("res://assets/creatures/shore.glb"),
	"forest":preload("res://assets/creatures/forest.glb"),
	"relay":preload("res://assets/creatures/relay.glb"),
	"dusk":preload("res://assets/creatures/dusk.glb"),
	"astral":preload("res://assets/creatures/astral.glb"),
	"mitpal":preload("res://assets/creatures/mitpal.glb")
}
const CREATURE_PIVOTS={
	"shore":[Vector3(-.43,1.55,0),Vector3(.43,1.55,0)],
	"forest":[Vector3(-.56,1.62,0),Vector3(.56,1.62,0),Vector3(-.31,.92,0),Vector3(.31,.92,0)],
	"relay":[Vector3(-.42,1.06,-.34),Vector3(.42,1.06,-.34),Vector3(-.42,1.06,.33),Vector3(.42,1.06,.33)],
	"dusk":[Vector3(-.29,.93,-.43),Vector3(.29,.93,-.43),Vector3(-.29,.93,.42),Vector3(.29,.93,.42)],
	"astral":[Vector3(-.43,1.50,0),Vector3(.43,1.50,0)],
	"mitpal":[Vector3(-.62,1.83,0),Vector3(.62,1.83,0),Vector3(-.28,.95,0),Vector3(.28,.95,0)]
}
static var creature_palette:Dictionary={}

static func creature_dye(mesh:MeshInstance3D,profile:Dictionary):
	var species:=String(profile.id)
	var color:=RED if int(profile.variant)!=1 else AMBER
	for i in range(mesh.mesh.get_surface_count()):
		var original:=mesh.mesh.surface_get_material(i) as StandardMaterial3D
		if original==null: continue
		var material_name:=String(original.resource_name)
		var replacement:=color
		if species=="dusk":
			match material_name:
				"CreatureBone": replacement=Color("#cdb8a2")
				"CreatureHide": replacement=Color("#241c2d")
				"CreatureCarapace": replacement=Color("#684353")
				"CreatureLumen": replacement=Color("#ff694f") if int(profile.variant)!=1 else Color("#ffc06b")
				_: continue
		elif material_name!="CreatureLumen": continue
		var key:="%s:%s:%s"%[species,material_name,replacement.to_html()]
		if not creature_palette.has(key):
			var m:=original.duplicate() as StandardMaterial3D
			m.albedo_color=replacement
			if material_name=="CreatureLumen":
				m.emission_enabled=true
				m.emission=replacement
				m.emission_energy_multiplier=2.25
			else:
				m.metallic=0.0
				m.roughness=.76
			creature_palette[key]=m
		mesh.set_surface_override_material(i,creature_palette[key])

static func authored_details(g:Node3D,rig:Node3D,profile:Dictionary,ornaments:Array):
	pass

static func authored(g:Node3D,rig:Node3D,profile:Dictionary,limbs:Array)->bool:
	var species:=String(profile.id)
	# The first imported Dusk mesh baked its four leg vertices in world space,
	# so rotating those pieces around separate pivots visibly detached them from
	# the torso. Use the connected original quadruped rig below until a corrected
	# authored mesh replaces it; never ship broken anatomy just to retain a GLB.
	if species=="dusk": return false
	if not CREATURE_MODELS.has(species):return false
	var source:Node3D=CREATURE_MODELS[species].instantiate()
	var pivots:Array=CREATURE_PIVOTS[species]
	var ordered_joints:Array=[]
	ordered_joints.resize(pivots.size())
	for part in source.get_children():
		if not part is MeshInstance3D:continue
		var element:=part as MeshInstance3D
		var parent:=rig
		if element.name.begins_with("Limb"):
			var index:=int(element.name.trim_prefix("Limb"))
			if index>=pivots.size():continue
			parent=g.node(rig,pivots[index])
			parent.name="CreatureJoint"+str(index)
			parent.set_meta("joint_index",index)
			parent.set_meta("attack_arm",species=="shore" or (species in ["forest","mitpal"] and index<2))
			ordered_joints[index]=parent
		element.owner=null
		source.remove_child(element)
		parent.add_child(element)
		element.name="AuthoredMesh"
		creature_dye(element,profile)
	source.free()
	for joint in ordered_joints:
		if is_instance_valid(joint): limbs.append(joint)
	rig.set_meta("authored_creature",true)
	return true

static func limb(g:Node3D,rig:Node3D,pos:Vector3,limbs:Array)->Node3D:
	var n:Node3D=g.node(rig,pos)
	limbs.append(n)
	return n

static func tapered(g:Node3D,root:Node3D,a:Vector3,b:Vector3,thick:float,col:Color,end_radius:=0.025):
	return F.segment(g,root,a,b,thick,end_radius,col)

static func mask(g:Node3D,root:Node3D,pos:Vector3,size:Vector3,face:Color,eye:Color):
	var n:Node3D=g.node(root,pos)
	F.ellipsoid(g,n,Vector3.ZERO,size,face)
	for side in [-1,1]:
		var eye_socket:Node3D=g.box(n,Vector3(side*size.x*.42,size.y*.12,-size.z*.83),Vector3(size.x*.55,size.y*.34,size.z*.36),Color("#24212b"))
		eye_socket.rotation.z=-side*.22
		g.box(eye_socket,Vector3(0,0,-size.z*.19),Vector3(size.x*.31,size.y*.13,size.z*.09),eye,true)
	return n

static func claws(g:Node3D,parent:Node3D,p:Vector3,span:float,col:Color):
	for i in range(3):
		var v:=p+Vector3((i-1)*span,0,0)
		tapered(g,parent,v,v+Vector3((i-1)*.048,-.27,-.15),.07,col,.01)

static func shore(g:Node3D,rig:Node3D,limbs:Array,ornaments:Array,variant:int):
	var bone:=Color("#b4c3b2")
	var sea:=Color("#476d73")
	var dark:=Color("#233f4a")
	var light:=AMBER if variant==1 else RED
	preload("res://field_craft.gd").new().fins(rig,light)
	# Fragmented sea-worn armor drifts above a tapered tail rather than legs.
	for j in range(4):
		var center:=Vector3(0,.34+j*.24,.06+j*.06)
		F.ellipsoid(g,rig,center,Vector3(.16+j*.055,.19,.19+j*.025),sea.darkened(.08*j))
	F.ellipsoid(g,rig,Vector3(0,1.30,0),Vector3(.48,.37,.31),dark)
	for j in range(3):
		var y:=1.05+j*.20
		g.box(rig,Vector3(0,y,-.25),Vector3(.58-j*.07,.10,.13),bone.darkened(j*.10))
	var face:Node3D=mask(g,rig,Vector3(0,1.80,-.015),Vector3(.29,.31,.25),bone,light)
	g.box(face,Vector3(0,-.17,-.21),Vector3(.15,.10,.11),dark)
	for side in [-1,1]:
		var arm:=limb(g,rig,Vector3(side*.41,1.40,0),limbs)
		var shield:Node3D=F.ellipsoid(g,arm,Vector3(side*.09,0,0),Vector3(.28,.23,.30),sea)
		shield.rotation.z=side*.30
		tapered(g,arm,Vector3.ZERO,Vector3(side*.15,-.51,-.12),.14,bone,.09)
		tapered(g,arm,Vector3(side*.15,-.51,-.12),Vector3(side*.18,-.73,-.19),.12,sea,.10)
		claws(g,arm,Vector3(side*.18,-.72,-.20),.10,bone)
		tapered(g,face,Vector3(side*.20,.09,.05),Vector3(side*.37,.42,.14),.10,sea,.015)
	var core:Node3D=g.node(rig,Vector3(0,1.37,.25))
	R.gem(g,core,Vector3.ZERO,.16,.40,light)
	ornaments.append(core)
	if variant==1:
		for side in [-1,1]:
			R.gem(g,rig,Vector3(side*.46,2.08,.18),.13,.36,light,true)
	else:
		for side in [-1,1]:
			tapered(g,rig,Vector3(side*.22,1.53,.20),Vector3(side*.65,1.89,.24),.10,sea,.015)

static func forest(g:Node3D,rig:Node3D,limbs:Array,ornaments:Array,variant:int):
	var bark:=Color("#594538")
	var stone:=Color("#575f49")
	var leaf:=Color("#658454")
	var glow:=Color("#e9a94e") if variant==1 else RED
	# Huge root feet, a stump torso and branching shoulders.
	for side in [-1,1]:
		var leg:=limb(g,rig,Vector3(side*.32,.94,0),limbs)
		tapered(g,leg,Vector3.ZERO,Vector3(side*.10,-.55,.05),.24,bark,.20)
		F.ellipsoid(g,leg,Vector3(side*.10,-.68,-.10),Vector3(.32,.25,.42),stone)
		for j in range(3):
			tapered(g,leg,Vector3(side*.09+(j-1)*.15,-.72,-.21),Vector3(side*.10+(j-1)*.22,-.87,-.51),.08,bark,.018)
	g.cylinder(rig,Vector3(0,1.45,0),.48,.32,1.18,bark)
	F.ellipsoid(g,rig,Vector3(0,1.60,0),Vector3(.56,.48,.41),stone)
	for side in [-1,1]:
		var arm:=limb(g,rig,Vector3(side*.54,1.78,.01),limbs)
		F.ellipsoid(g,arm,Vector3(side*.10,-.06,0),Vector3(.35,.34,.37),leaf)
		tapered(g,arm,Vector3(side*.09,-.03,0),Vector3(side*.20,-.55,-.15),.23,bark,.18)
		F.ellipsoid(g,arm,Vector3(side*.23,-.64,-.17),Vector3(.26,.28,.26),stone)
		claws(g,arm,Vector3(side*.23,-.78,-.24),.13,bark)
		for k in range(2):
			tapered(g,rig,Vector3(side*.33,1.75,.09+k*.19),Vector3(side*(.68+k*.13),2.43+k*.1,.16),.13,bark,.025)
	var face:Node3D=mask(g,rig,Vector3(0,2.11,-.16),Vector3(.45,.32,.29),bark,glow)
	for j in range(3):
		var x:float=-.36+j*.36
		tapered(g,face,Vector3(x,.20,.05),Vector3(x*1.37,.63,.08),.12,bark,.018)
		if variant==1: R.gem(g,face,Vector3(x*1.37,.70,.08),.13,.30,glow)
	R.gem(g,rig,Vector3(0,1.51,-.45),.21,.56,glow)
	for side in [-1,1]:
		F.ellipsoid(g,rig,Vector3(side*.5,2.14,.22),Vector3(.32,.20,.36),leaf)

static func relay(g:Node3D,rig:Node3D,limbs:Array,ornaments:Array,variant:int):
	var metal:=Color("#536175")
	var plate:=Color("#7e8493")
	var dark:=Color("#282d38")
	var light:=RED if variant==2 else AMBER
	# Spider-like relay carcass with armored triangular head and four articulated legs.
	F.ellipsoid(g,rig,Vector3(0,.88,.1),Vector3(.67,.38,.72),dark)
	var shell:Node3D=g.box(rig,Vector3(0,1.11,.09),Vector3(.90,.42,1.0),metal)
	shell.rotation.z=.04
	for side in [-1,1]:
		for end in [-1,1]:
			var leg:=limb(g,rig,Vector3(side*.42,.9,end*.36),limbs)
			var knee:=Vector3(side*.59,.19,end*.30)
			tapered(g,leg,Vector3.ZERO,knee,.15,metal,.13)
			F.ellipsoid(g,leg,knee,Vector3(.17,.17,.17),light)
			tapered(g,leg,knee,Vector3(side*.75,-.78,end*.49),.15,plate,.045)
			g.box(leg,Vector3(side*.74,-.78,end*.48),Vector3(.26,.13,.28),dark)
		g.box(rig,Vector3(side*.46,1.02,-.31),Vector3(.19,.22,.54),plate)
		g.box(rig,Vector3(side*.52,1.02,-.33),Vector3(.06,.07,.43),light,true)
	var turret:Node3D=g.node(rig,Vector3(0,1.35,-.10))
	ornaments.append(turret)
	g.cylinder(turret,Vector3(0,.09,0),.37,.48,.18,plate)
	var sensor:Node3D=mask(g,turret,Vector3(0,.28,-.14),Vector3(.36,.24,.37),metal,light)
	g.box(sensor,Vector3(0,-.04,-.38),Vector3(.39,.10,.09),light,true)
	if variant==2:
		gem_crown(g,turret,Vector3(0,.54,.13),light)
	else:
		for side in [-1,1]:
			var barrel:Node3D=g.cylinder(turret,Vector3(side*.33,.28,-.61),.10,.17,.70,dark)
			barrel.rotation.x=PI/2
			g.box(turret,Vector3(side*.33,.28,-.97),Vector3(.18,.17,.06),light,true)

static func gem_crown(g:Node3D,root:Node3D,p:Vector3,c:Color):
	R.gem(g,root,p,.20,.53,c)
	for i in range(3):
		var a:=i*TAU/3
		tapered(g,root,p+Vector3(cos(a)*.22,-.10,sin(a)*.22),p+Vector3(cos(a)*.44,.28,sin(a)*.44),.06,Color("#aeb5bd"),.01)

static func dusk(g:Node3D,rig:Node3D,limbs:Array,ornaments:Array,variant:int):
	var skin:=Color("#2b2233")
	var bone:=Color("#cdb8a2")
	var mantle:=Color("#684353")
	var light:=RED if variant!=1 else Color("#ffc06b")
	# A connected canine/horse quadruped: shoulder/hip roots sit inside the
	# ribcage and pelvis, then every leg forms one continuous upper-lower-paw
	# chain. Front legs carry weight almost vertically; rear legs use a readable
	# knee/hock angle. All pieces remain children of the animated root joint.
	F.ellipsoid(g,rig,Vector3(0,1.08,.08),Vector3(.46,.43,.91),skin)
	F.ellipsoid(g,rig,Vector3(0,1.15,-.48),Vector3(.52,.53,.48),mantle)
	F.ellipsoid(g,rig,Vector3(0,1.06,.62),Vector3(.47,.46,.43),skin.lightened(.035))
	for side in [-1,1]:
		var shoulder:=Vector3(side*.38,1.13,-.49)
		var front:=limb(g,rig,shoulder,limbs)
		front.set_meta("anatomy","front")
		F.ellipsoid(g,front,Vector3.ZERO,Vector3(.20,.23,.20),mantle)
		var front_knee:=Vector3(side*.025,-.43,.035)
		var front_ankle:=Vector3(side*.015,-.82,-.035)
		var front_paw:=Vector3(side*.015,-.91,-.16)
		tapered(g,front,Vector3.ZERO,front_knee,.16,skin,.125)
		F.ellipsoid(g,front,front_knee,Vector3(.14,.14,.14),mantle)
		tapered(g,front,front_knee,front_ankle,.115,mantle,.08)
		F.ellipsoid(g,front,front_paw,Vector3(.17,.10,.25),skin)
		front.set_meta("chain",[Vector3.ZERO,front_knee,front_ankle,front_paw])

		var hip:=Vector3(side*.36,1.08,.61)
		var rear:=limb(g,rig,hip,limbs)
		rear.set_meta("anatomy","rear")
		F.ellipsoid(g,rear,Vector3.ZERO,Vector3(.22,.25,.23),skin.lightened(.04))
		var rear_knee:=Vector3(side*.035,-.37,-.22)
		var rear_hock:=Vector3(side*.025,-.67,.12)
		var rear_paw:=Vector3(side*.02,-.91,-.08)
		tapered(g,rear,Vector3.ZERO,rear_knee,.18,skin,.135)
		F.ellipsoid(g,rear,rear_knee,Vector3(.145,.14,.15),mantle)
		tapered(g,rear,rear_knee,rear_hock,.12,mantle,.085)
		tapered(g,rear,rear_hock,rear_paw,.09,skin,.065)
		F.ellipsoid(g,rear,rear_paw+Vector3(0,0,-.08),Vector3(.18,.105,.27),skin)
		rear.set_meta("chain",[Vector3.ZERO,rear_knee,rear_hock,rear_paw])
		for j in range(3):
			tapered(g,rig,Vector3(side*.16,1.34,-.39+j*.37),Vector3(side*.28,1.68-j*.07,-.22+j*.37),.10,bone,.008)
	# The neck leaves the front of the ribcage rather than floating below the
	# skull. The muzzle projects forward like a hound, with a clear jaw line.
	var neck:Node3D=F.ellipsoid(g,rig,Vector3(0,1.42,-.73),Vector3(.32,.48,.39),skin)
	neck.rotation.x=-.38
	var skull:Node3D=mask(g,rig,Vector3(0,1.68,-1.02),Vector3(.34,.30,.38),bone,light)
	F.ellipsoid(g,skull,Vector3(0,-.10,-.34),Vector3(.22,.16,.34),bone.darkened(.12))
	g.box(skull,Vector3(0,-.23,-.37),Vector3(.36,.06,.30),skin)
	for side in [-1,1]:
		tapered(g,skull,Vector3(side*.22,.09,.06),Vector3(side*.46,.49,.15),.115,bone,.018)
		tapered(g,skull,Vector3(side*.17,-.15,-.36),Vector3(side*.17,-.35,-.45),.055,bone,.012)
		R.gem(g,skull,Vector3(side*.20,.07,-.31),.07,.17,light,true)
	var throat:Node3D=R.gem(g,rig,Vector3(0,1.40,-1.02),.14,.34,light,true)
	ornaments.append(throat)
	var tail:Node3D=g.node(rig,Vector3(0,1.18,.89))
	tapered(g,tail,Vector3.ZERO,Vector3(0,.13,.48),.14,skin,.085)
	tapered(g,tail,Vector3(0,.13,.48),Vector3(0,.43,.72),.085,mantle,.015)
	ornaments.append(tail)
	rig.scale=Vector3.ONE*1.22
	rig.set_meta("dusk_anatomy_v2",true)

static func astral(g:Node3D,rig:Node3D,limbs:Array,ornaments:Array,variant:int):
	var shell:=Color("#675478")
	var crystal:=Color("#b38ac5")
	var light:=Color("#ff7178") if variant!=1 else Color("#ffb172")
	var core:Node3D=g.node(rig,Vector3(0,1.43,0))
	ornaments.append(core)
	R.gem(g,core,Vector3(0,.27,0),.43,1.23,light)
	for i in range(3):
		var r:Node3D=g.ring(core,Vector3(0,.13,0),.72+i*.13,crystal)
		r.rotation=Vector3(PI*.36,TAU*i/3,PI*.4)
	for side in [-1,1]:
		var wing:=limb(g,rig,Vector3(side*.45,1.53,0),limbs)
		for j in range(3):
			var shard:Node3D=R.gem(g,wing,Vector3(side*(.27+j*.14),.34-j*.36,.05),.20,.68-j*.08,shell.lightened(j*.13),false)
			shard.rotation.z=-side*.28
		R.gem(g,wing,Vector3(side*.54,.40,.01),.095,.30,light)
	R.gem(g,rig,Vector3(0,2.53,0),.27,.53,crystal,false)
	R.gem(g,rig,Vector3(0,.45,0),.21,.55,shell,false)

static func mitpal(g:Node3D,rig:Node3D,limbs:Array,ornaments:Array,variant:int):
	var slate:=Color("#71675e")
	var dark:=Color("#3d3939")
	var gold:=Color("#b59457")
	var light:=RED if variant!=1 else AMBER
	# Eternal Order's heavy stone armor, not a Buggane civilian model.
	g.cylinder(rig,Vector3(0,1.42,0),.55,.41,1.0,dark)
	g.box(rig,Vector3(0,1.73,0),Vector3(1.20,.75,.70),slate)
	for side in [-1,1]:
		g.box(rig,Vector3(side*.44,1.80,-.37),Vector3(.16,.60,.09),gold)
		var leg:=limb(g,rig,Vector3(side*.33,.96,0),limbs)
		g.box(leg,Vector3(0,-.25,0),Vector3(.40,.53,.44),slate)
		g.box(leg,Vector3(0,-.52,-.10),Vector3(.50,.21,.49),gold)
		g.box(leg,Vector3(0,-.76,-.10),Vector3(.46,.41,.68),dark)
		var arm:=limb(g,rig,Vector3(side*.68,1.99,0),limbs)
		g.box(arm,Vector3(side*.12,-.04,0),Vector3(.56,.50,.80),slate)
		g.box(arm,Vector3(side*.16,.22,0),Vector3(.60,.10,.85),gold)
		g.box(arm,Vector3(side*.14,-.47,0),Vector3(.28,.53,.39),dark)
		g.box(arm,Vector3(side*.19,-.78,-.10),Vector3(.56,.41,.58),gold.darkened(.13))
		for j in range(2):
			g.box(arm,Vector3(side*.19,-.78+(j-.5)*.18,-.41),Vector3(.40,.055,.045),light,true)
		if variant==1:
			R.gem(g,arm,Vector3(side*.17,.52,0),.13,.52,light)
		else:
			tapered(g,arm,Vector3(side*.08,.16,.12),Vector3(side*.30,.60,.12),.15,gold,.02)
	g.box(rig,Vector3(0,2.35,0),Vector3(.62,.53,.62),dark)
	g.box(rig,Vector3(0,2.43,-.31),Vector3(.57,.12,.075),light,true)
	g.box(rig,Vector3(0,2.65,.045),Vector3(.69,.17,.72),gold)
	for side in [-1,1]:
		tapered(g,rig,Vector3(side*.27,2.57,.06),Vector3(side*.46,3.0,.08),.12,slate,.01)
	R.gem(g,rig,Vector3(0,1.66,-.44),.23,.61,light)
	for j in range(3):
		g.box(rig,Vector3(0,1.75-j*.18,.40),Vector3(.57,.075,.10),gold)

static func warden(g:Node3D,rig:Node3D,limbs:Array,ornaments:Array):
	var shell:=Color("#303a51")
	var plating:=Color("#8a8c9b")
	var trim:=Color("#bda36f")
	var light:=Color("#ff784b")
	# The final guardian is a towering, levitating relic-engine, not a rescaled soldier.
	var core:Node3D=g.node(rig,Vector3(0,2.45,0))
	ornaments.append(core)
	R.gem(g,core,Vector3(0,.12,0),.72,2.2,light,true)
	for i in range(3):
		var r:Node3D=g.ring(core,Vector3(0,.12,0),1.03+i*.23,trim.lightened(.07*i))
		r.rotation=Vector3(PI*.27,TAU*i/3,PI*.41)
	for side in [-1,1]:
		var wing:=limb(g,rig,Vector3(side*.82,2.42,0),limbs)
		for j in range(3):
			var p:=Vector3(side*(.40+.13*j),.98-j*.73,.08)
			var armor:Node3D=g.box(wing,p,Vector3(.46,.66,.91),shell)
			armor.rotation.z=-side*.21
			g.box(armor,Vector3(0,0,-.48),Vector3(.30,.48,.095),plating)
			g.box(armor,Vector3(0,0,-.54),Vector3(.09,.42,.07),light,true)
			tapered(g,wing,p+Vector3(side*.20,.25,.03),p+Vector3(side*.50,.53,.03),.16,trim,.025)
		R.gem(g,wing,Vector3(side*.58,-1.71,.06),.18,.65,light)
	g.cylinder(rig,Vector3(0,4.12,0),.40,.76,.39,plating)
	R.gem(g,rig,Vector3(0,4.61,0),.41,1.10,trim,false)
	g.cylinder(rig,Vector3(0,.91,0),.67,.32,.62,shell)
	R.gem(g,rig,Vector3(0,.42,0),.30,.85,light)

static func vault(g:Node3D,rig:Node3D,limbs:Array,ornaments:Array):
	# Original reservoir custodian: a suspended brass diving bell with four articulated fins.
	var bronze:=Color("#9e7a49")
	var dark:=Color("#24383f")
	var aqua:=Color("#54e3da")
	var pearl:=Color("#d9d4ad")
	g.cylinder(rig,Vector3(0,2.15,0),.84,1.05,1.75,dark)
	g.cylinder(rig,Vector3(0,2.99,0),.44,.96,.52,bronze)
	g.cylinder(rig,Vector3(0,1.18,0),1.1,.47,.38,bronze)
	g.ball(rig,Vector3(0,2.45,-.83),.51,pearl)
	g.ball(rig,Vector3(0,2.45,-1.15),.35,aqua,true)
	var crown:Node3D=g.node(rig,Vector3(0,3.52,0))
	ornaments.append(crown)
	g.ring(crown,Vector3.ZERO,1.12,aqua)
	for j in range(4):
		var a:=float(j)*TAU/4
		var part:=limb(g,rig,Vector3(cos(a)*.9,2.0,sin(a)*.9),limbs)
		var fin:Node3D=g.box(part,Vector3(cos(a)*.58,-.1,sin(a)*.58),Vector3(.54,1.45,.83),bronze)
		fin.rotation.y=-a
		g.box(fin,Vector3(0,-.45,-.45),Vector3(.30,.40,.11),aqua,true)
		R.gem(g,part,Vector3(cos(a)*.76,-1.15,sin(a)*.76),.21,.64,aqua)
		R.gem(g,crown,Vector3(cos(a)*.90,.23,sin(a)*.90),.14,.68,bronze,false)
	R.gem(g,rig,Vector3(0,.69,0),.36,1.10,aqua)

static func create(g:Node3D,p:Vector3,profile:Dictionary)->Node3D:
	var n:Node3D=g.node(g.world,p)
	var rig:Node3D=g.node(n,Vector3.ZERO)
	rig.name="EncounterRig"
	var limbs:Array=[]
	var ornaments:Array=[]
	if authored(g,rig,profile,limbs):
		authored_details(g,rig,profile,ornaments)
	else:
		match String(profile.id):
			"shore": shore(g,rig,limbs,ornaments,profile.variant)
			"forest": forest(g,rig,limbs,ornaments,profile.variant)
			"relay": relay(g,rig,limbs,ornaments,profile.variant)
			"dusk": dusk(g,rig,limbs,ornaments,profile.variant)
			"astral": astral(g,rig,limbs,ornaments,profile.variant)
			"mitpal": mitpal(g,rig,limbs,ornaments,profile.variant)
			"warden": warden(g,rig,limbs,ornaments)
			"vault": vault(g,rig,limbs,ornaments)
			"tideglass":
				vault(g,rig,limbs,ornaments)
				rig.scale=Vector3.ONE*1.14
				for side in [-1,1]:
					F.ellipsoid(g,rig,Vector3(side*.90,2.30,.18),Vector3(.44,.30,.52),Color("#527f8a"))
					R.gem(g,rig,Vector3(side*.96,2.68,.10),.22,.98,Color("#76d9eb"))
					tapered(g,rig,Vector3(side*.70,1.82,.20),Vector3(side*1.40,2.70,.35),.17,Color("#b5a16f"),.04)
				R.gem(g,rig,Vector3(0,3.18,0),.26,.82,Color("#c9f4ff"))
			"heartwood":
				# Older original Rootguard anatomy becomes a tall, crowned
				# colossus with a thick crystal carapace and luminous horns.
				forest(g,rig,limbs,ornaments,1)
				rig.scale=Vector3.ONE*1.45
				for side in [-1,1]:
					R.gem(g,rig,Vector3(side*.70,2.24,.12),.23,.92,Color("#92eac4"))
					tapered(g,rig,Vector3(side*.60,1.62,.13),Vector3(side*1.05,2.60,.17),.15,Color("#77634e"),.025)
				R.gem(g,rig,Vector3(0,2.85,-.12),.25,.72,Color("#dc9271"))
	n.set_meta("encounter_species",profile.id)
	n.set_meta("encounter_limbs",limbs)
	n.set_meta("encounter_ornaments",ornaments)
	n.set_meta("plate_height",profile.plate)
	n.set_meta("target_radius",profile.ring)
	Gait.initialize(n,limbs,profile.id)
	# A subdued hostile ground marker, distinct from the cyan player ring.
	var marker:Node3D=g.ring(n,Vector3(0,.075,0),float(profile.ring)*.78,Color("#a74643"))
	marker.scale.y=.48
	return n

static func animate(n:Node3D,clock:float,pose:String,progress:=0.0,preview:=false):
	var rig:=n.get_node("EncounterRig") as Node3D
	var type:String=n.get_meta("encounter_species")
	var floating_type:bool=type in Gait.FLOATING
	var gait:=Gait.sample(n,rig,clock,pose,progress,preview)
	var phase:float=gait.phase
	var weight:float=gait.weight
	var actual_pose:String=gait.pose
	var charging:=actual_pose=="wind"
	var striking:=actual_pose=="strike"
	var release:float=gait.release
	var sway:=sin(phase*TAU)*weight
	var bob:=sin(clock*2.1)*(.12 if floating_type else .025)
	var hurting:=clock<float(n.get_meta("creature_hurt_until",-1.0))
	var warning:=clock<float(n.get_meta("creature_warn_until",-1.0))
	var motion_bob:float=(1.-cos(phase*TAU*2.))*.022*weight
	rig.position.x=sin(clock*83.0)*.075 if hurting else 0.0
	rig.position.y=(.17+bob if floating_type else motion_bob) + (.13*sin(progress*PI) if charging else .0) + (.06*sin(clock*38.0) if warning else 0.0)
	# Plant feet beneath a level pelvis while moving. Hovers deliberately bank.
	rig.rotation.x=-.14*weight if floating_type else 0.
	if charging: rig.rotation.x=-.21*progress
	elif striking: rig.rotation.x=.20*sin(release*PI)
	rig.rotation.z=sin(clock*3)*.06 if floating_type else 0.
	rig.position.z=-.12*sin(release*PI) if striking else 0.
	for i in range(n.get_meta("encounter_limbs").size()):
		var part:Node3D=n.get_meta("encounter_limbs")[i]
		var alternating:=1.0 if float(part.get_meta("gait_phase_offset"))==0. else -1.0
		var humanoid:=type in ["forest","mitpal","heartwood"]
		var arm:bool=part.get_meta("gait_arm")
		var planted:bool=part.get_meta("gait_leg")
		part.scale=part.get_meta("gait_rest_scale")
		part.rotation.x=alternating*sway*(-.46 if humanoid and arm else .32)
		part.rotation.z=0.
		if charging:
			if type in ["forest","mitpal","shore","heartwood"]: part.rotation.x=-.9*progress if arm else -.12
			elif floating_type: part.rotation.z=alternating*.65*progress
			else: part.rotation.x=-.18*progress
		elif striking:
			var follow:=lerpf(-.90,.55,clampf(release*3.6,0.,1.))*clampf((1.-release)*3.,0.,1.)
			part.rotation.x=follow if arm else (-.10*sin(release*PI) if humanoid else .22*sin(release*PI))
			if floating_type: part.rotation.z=alternating*.48*sin(release*PI)
		elif planted:
			Gait.leg(part,type,phase,weight,rig.position.y,rig.scale.y)
		elif floating_type:
			part.rotation.x=alternating*(sin(clock*3.1)*.06+sway*.32)
	for part in n.get_meta("encounter_ornaments"):
		if type in Gait.FLOATING: part.rotation.y=clock*(1.8 if charging else .68)
		elif type=="dusk": part.rotation.y=sin(clock*4.0)*(.16+.19*weight)
		elif type=="relay": part.rotation.x=-.12*progress if charging else .0
