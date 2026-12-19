extends RefCounted
## Original character meshes and joint rigs for non-human Eldryth peoples.
const NAMES=["PAX","U-X13","Mitpal","Swathern Lights","Actorian"]
const REGION_PEOPLE=[0,0,1,4,3,2,1]
const DESCRIPTIONS=[
	"PAX — armored human adventurers with distinct class equipment.",
	"U-X13 — alloy frames, luminous circuitry and a reactor spine.",
	"Mitpal — broad-shouldered Bugganes with stone armor and sweeping horns.",
	"Swathern Lights — luminous Ethereals in floating robes and astral crowns.",
	"Actorian — antlered Wendigo hunters with bone masks and dark mantles."
]
const ACCENTS=[["#d4ad70","#98c9a0"],["#64e5ee","#f2ad72"],["#b9d286","#f3b868"],["#d7bdff","#8dc4ff"],["#e6a2a9","#c5a1e3"]]

static func ellipsoid(g:Node3D,p:Node3D,pos:Vector3,extent:Vector3,col:Color,glow:=false):
	var s:SphereMesh=SphereMesh.new()
	s.radius=1
	s.height=2
	s.radial_segments=12
	s.rings=6
	var n:MeshInstance3D=g.mesh(p,s,pos,col,glow)
	n.scale=extent
	return n

static func segment(g:Node3D,parent:Node3D,a:Vector3,b:Vector3,r1:float,r2:float,c:Color,glow:=false):
	var v:=b-a
	var n:Node3D=g.cylinder(parent,(a+b)*.5,r2,r1,v.length(),c,glow)
	n.quaternion=Quaternion(Vector3.UP,v.normalized())
	return n

static func weapon(g:Node3D,hand:Node3D,style:String,accent:Color):
	var handle:Node3D=g.node(hand,Vector3(0,-.58,-.13))
	handle.name="ClassWeapon"
	handle.rotation.x=.4
	handle.set_meta("style",style)
	var steel:=Color("#b9cad6")
	var dark:=Color("#3c3c46")
	var brass:=Color("#c4a372")
	if style=="Mage":
		# Astral focus: long alloy shaft, fractured cage and floating shard.
		g.cylinder(handle,Vector3(0,.33,0),.062,.08,1.54,dark)
		for h in [-.35,.16,.93]: g.cylinder(handle,Vector3(0,h,0),.093,.093,.11,brass)
		for side in [-1,1]:
			segment(g,handle,Vector3(0,1.01,0),Vector3(side*.27,1.29,0),.06,.046,steel)
			segment(g,handle,Vector3(side*.27,1.29,0),Vector3(side*.15,1.63,0),.046,.015,steel)
		g.RegionArt.gem(g,handle,Vector3(0,1.39,0),.15,.52,accent)
		var orbit:Node3D=g.ring(handle,Vector3(0,1.4,0),.24,accent)
		orbit.rotation.z=.4
	elif style=="Cleric":
		# Dawn censer: distinct halo, lantern and symmetrical gold fins.
		g.cylinder(handle,Vector3(0,.28,0),.075,.088,1.32,brass)
		for h in [-.31,.42,.91]: g.cylinder(handle,Vector3(0,h,0),.115,.115,.08,steel)
		var halo:Node3D=g.ring(handle,Vector3(0,1.22,0),.30,brass)
		halo.rotation.x=PI*.5
		g.ball(handle,Vector3(0,1.22,0),.15,accent,true)
		for side in [-1,1]:
			segment(g,handle,Vector3(side*.06,.94,0),Vector3(side*.26,1.22,0),.074,.046,brass)
			g.RegionArt.gem(g,handle,Vector3(side*.30,1.22,0),.065,.23,accent)
	elif style=="Rogue":
		# Crescent-tip shortblade with wrapped grip and hooked guard.
		g.cylinder(handle,Vector3(0,-.06,0),.072,.072,.28,dark)
		g.box(handle,Vector3(0,.11,0),Vector3(.31,.08,.08),brass)
		g.box(handle,Vector3(0,.38,0),Vector3(.14,.49,.055),steel)
		segment(g,handle,Vector3(-.04,.59,0),Vector3(.12,.78,0),.078,.006,steel)
		g.box(handle,Vector3(0,.39,-.037),Vector3(.034,.39,.021),accent,true)
	else:
		# Vanguard greatblade with angular fuller and armoured crossguard.
		g.cylinder(handle,Vector3(0,-.10,0),.08,.08,.34,dark)
		g.box(handle,Vector3(0,.11,0),Vector3(.42,.11,.10),brass)
		for side in [-1,1]:
			segment(g,handle,Vector3(side*.16,.11,0),Vector3(side*.26,.23,0),.053,.025,steel)
		g.box(handle,Vector3(0,.57,0),Vector3(.21,.85,.08),steel)
		g.box(handle,Vector3(0,.57,-.051),Vector3(.057,.79,.024),accent,true)
		g.cylinder(handle,Vector3(0,1.10,0),0,.105,.21,steel)
		g.RegionArt.gem(g,handle,Vector3(0,-.3,0),.11,.22,accent)

static func create(g:Node3D,p:Vector3,people:int,style:String,sub_faction:int=0,role:=-1)->Node3D:
	var n:Node3D=g.node(g.world,p)
	var rig:Node3D=g.node(n,Vector3.ZERO)
	rig.name="Rig"
	var accent:=Color(ACCENTS[people][clampi(sub_faction,0,1)])
	if role>=0: accent=accent.darkened(.24)
	var armor:=Color("#495965")
	var skin:=Color("#242e3a")
	var trim:=Color("#bab7a3")
	var shoulder_width:=.46
	var hip_width:=.19
	var head_y:=1.88
	var head_shape:=Vector3(.24,.27,.23)
	match people:
		0:
			armor=Color({"Warrior":"#6e4151","Mage":"#473276","Cleric":"#336558","Rogue":"#293851"}.get(style,"#374562"))
			trim=Color("#d3a568")
			accent=Color({"Mage":"#74ceff","Cleric":"#9cf5d0","Rogue":"#bd9ffc"}.get(style,"#ffd77d"))
			shoulder_width=.40
			head_shape=Vector3(.208,.244,.208)
		1:
			armor=Color("#52687a")
			skin=Color("#23323d")
			trim=Color("#8b9ba7")
		2:
			armor=Color("#7c7958")
			skin=Color("#5c6943")
			trim=Color("#cdb782")
			shoulder_width=.56
			hip_width=.25
			head_y=1.94
			head_shape=Vector3(.31,.31,.27)
		3:
			armor=Color("#a29dbd")
			skin=Color("#70668d")
			trim=Color("#ebddf8")
			shoulder_width=.43
			hip_width=.15
			head_y=1.94
			head_shape=Vector3(.22,.32,.20)
		4:
			armor=Color("#605062")
			skin=Color("#3e3748")
			trim=Color("#d5c5b8")
			shoulder_width=.46
			hip_width=.19
			head_y=2.0
			head_shape=Vector3(.24,.33,.25)
	n.set_meta("people",people)
	n.set_meta("art_role",role)
	var body:Node3D=g.cylinder(rig,Vector3(0,1.12,0),shoulder_width*.91,.25,.67,skin)
	body.scale.z=.76
	var chest:Node3D=ellipsoid(g,rig,Vector3(0,1.39,-.02),Vector3(shoulder_width*.91,.30,.28),armor)
	g.box(rig,Vector3(0,.93,0),Vector3(shoulder_width*1.35,.13,.41),trim)
	g.box(rig,Vector3(0,.93,-.236),Vector3(.25,.17,.085),accent)
	g.cylinder(rig,Vector3(0,1.67,0),.13,.17,.20,skin)
	ellipsoid(g,rig,Vector3(0,head_y,0),head_shape,skin.lightened(.14))
	for side in [-1,1]:
		var arm:Node3D=g.node(rig,Vector3(side*shoulder_width,1.47,0))
		arm.name="ArmL" if side==-1 else "ArmR"
		var pad:=Vector3(.24,.19,.25) if people!=2 else Vector3(.32,.25,.28)
		ellipsoid(g,arm,Vector3(0,-.015,0),pad,armor.lightened(.12))
		g.cylinder(arm,Vector3(0,-.23,0),.13,.14,.32,skin)
		g.cylinder(arm,Vector3(0,-.45,0),.14,.12,.26,armor)
		ellipsoid(g,arm,Vector3(0,-.61,-.015),Vector3(.115,.12,.12),skin)
		var leg:Node3D=g.node(rig,Vector3(side*hip_width,.78,0))
		leg.name="LegL" if side==-1 else "LegR"
		g.cylinder(leg,Vector3(0,-.18,0),.14,.125,.35,skin)
		ellipsoid(g,leg,Vector3(0,-.35,-.015),Vector3(.15,.15,.14),armor)
		g.box(leg,Vector3(0,-.50,0),Vector3(.20,.30,.24),armor.darkened(.15))
		g.box(leg,Vector3(0,-.68,-.055),Vector3(.23,.18,.35),skin)
		# Each culture's shoulder profile reads at a distance.
		match people:
			1:
				g.box(arm,Vector3(side*.035,-.07,-.20),Vector3(.18,.075,.08),accent,true)
				g.box(arm,Vector3(side*.145,-.37,-.04),Vector3(.095,.20,.10),accent,true)
				g.box(leg,Vector3(0,-.47,-.14),Vector3(.10,.17,.03),accent,true)
			2:
				var flank:Node3D=ellipsoid(g,arm,Vector3(side*.13,-.04,0),Vector3(.17,.20,.28),trim.darkened(.16))
				flank.rotation.z=side*.15
				segment(g,arm,Vector3(side*.14,.12,0),Vector3(side*.31,.35,0),.10,.015,trim)
				ellipsoid(g,leg,Vector3(0,-.65,-.035),Vector3(.17,.13,.23),skin.darkened(.2))
			3:
				var fin:=g.box(arm,Vector3(side*.19,.12,.02),Vector3(.11,.57,.27),accent,true) as Node3D
				fin.rotation.z=-side*.45
				leg.hide()
			4:
				for j in range(3):
					var claw:=g.box(arm,Vector3(-.09+float(j)*.09,-.65,-.10),Vector3(.043,.17,.055),trim) as Node3D
					claw.rotation.x=-.38
				segment(g,arm,Vector3(side*.10,.08,0),Vector3(side*.28,.30,0),.07,.009,trim)
	match people:
		0:
			# PAX expedition gear on the existing articulated rig. A faceted
			# mantle, split coat and class insignia read from the chase camera.
			var mantle:Node3D=g.node(rig,Vector3(0,1.45,.19))
			mantle.name="PaxMantle"
			var hood:Node3D=ellipsoid(g,rig,Vector3(0,1.91,.045),Vector3(.253,.289,.265),armor)
			hood.name="Cowl"
			ellipsoid(g,rig,Vector3(0,1.89,-.137),Vector3(.20,.22,.135),skin.darkened(.35))
			g.box(rig,Vector3(0,1.92,-.272),Vector3(.23,.031,.022),accent,true)
			g.cylinder(rig,Vector3(0,1.65,.01),.27,.40,.15,trim)
			g.cylinder(rig,Vector3(0,1.58,.01),.34,.41,.13,armor)
			for side in [-1,1]:
				var tail:Node3D=g.node(mantle,Vector3(side*.158,-.54,.132))
				tail.rotation=Vector3(-.20,0,side*.105)
				g.box(tail,Vector3.ZERO,Vector3(.342,1.16,.072),armor)
				g.box(tail,Vector3(side*.145,0,.046),Vector3(.035,1.14,.018),trim)
				g.box(tail,Vector3(0,-.488,.048),Vector3(.32,.065,.018),trim)
				var arm:Node3D=rig.get_node("ArmL" if side==-1 else "ArmR")
				g.cylinder(arm,Vector3(0,-.13,0),.217,.199,.066,trim)
				g.cylinder(arm,Vector3(0,-.42,0),.165,.158,.055,trim)
			var crest:Node3D=g.box(mantle,Vector3(0,-.105,.186),Vector3(.29,.29,.08),trim)
			crest.rotation.z=PI*.25
			g.box(crest,Vector3(0,0,.05),Vector3(.215,.215,.03),armor)
			g.box(crest,Vector3(0,0,.072),Vector3(.118,.118,.028),accent,true)
			if style=="Mage":
				var focus:Node3D=g.ring(mantle,Vector3(0,-.12,.24),.27,accent)
				focus.scale=Vector3(.76,.32,.76)
				focus.rotation.x=PI*.5
				for side in [-1,1]: segment(g,rig,Vector3(side*.15,2.05,.03),Vector3(side*.21,2.3,.13),.056,.004,trim)
			elif style=="Cleric":
				g.ring(rig,Vector3(0,2.24,.04),.31,accent).scale.y=.31
			elif style=="Warrior":
				g.box(rig,Vector3(0,2.15,.04),Vector3(.10,.18,.36),trim)
			else:
				segment(g,mantle,Vector3(-.32,-.6,.24),Vector3(.36,.25,.22),.045,.045,trim)
		1:
			g.box(rig,Vector3(0,head_y,-.22),Vector3(.39,.095,.068),accent,true)
			g.box(rig,Vector3(0,head_y+.16,0),Vector3(.13,.15,.40),trim)
			g.box(rig,Vector3(0,1.39,-.28),Vector3(.25,.21,.06),accent,true)
			g.box(rig,Vector3(0,1.31,.27),Vector3(.47,.57,.21),skin)
			for side in [-1,1]:
				g.cylinder(rig,Vector3(side*.14,1.31,.40),.085,.085,.48,accent,true)
				g.box(rig,Vector3(side*.27,1.42,.27),Vector3(.11,.40,.19),trim)
		2:
			ellipsoid(g,rig,Vector3(0,head_y-.09,-.21),Vector3(.26,.16,.19),skin.lightened(.18))
			for side in [-1,1]:
				g.box(rig,Vector3(side*.12,head_y+.055,-.24),Vector3(.10,.055,.05),accent,true)
				segment(g,rig,Vector3(side*.24,head_y+.09,0),Vector3(side*.44,head_y+.23,0),.13,.085,trim)
				segment(g,rig,Vector3(side*.44,head_y+.23,0),Vector3(side*.53,head_y+.53,-.06),.085,.008,trim)
				segment(g,rig,Vector3(side*.19,head_y-.19,-.17),Vector3(side*.22,head_y-.05,-.31),.075,.008,trim)
			g.box(rig,Vector3(0,1.33,.25),Vector3(.62,.50,.14),trim.darkened(.24))
			g.box(rig,Vector3(0,1.20,.34),Vector3(.23,.24,.05),accent)
		3:
			ellipsoid(g,rig,Vector3(0,head_y,-.16),Vector3(.18,.24,.095),trim)
			g.box(rig,Vector3(0,head_y+.025,-.245),Vector3(.24,.047,.037),accent,true)
			g.cylinder(rig,Vector3(0,.48,0),.24,.48,.82,armor)
			g.cylinder(rig,Vector3(0,.11,0),.43,.48,.12,trim)
			g.cylinder(rig,Vector3(0,.40,0),.08,.22,.52,accent,true)
			var crown:Node3D=g.ring(rig,Vector3(0,head_y+.39,0),.34,accent)
			crown.rotation.z=.21
			var halo:Node3D=g.ring(rig,Vector3(0,1.55,.14),.52,accent)
			halo.rotation.x=PI/2
			halo.rotation.y=.19
			g.box(rig,Vector3(0,1.37,-.285),Vector3(.19,.26,.07),accent,true)
		4:
			ellipsoid(g,rig,Vector3(0,head_y-.025,-.17),Vector3(.22,.28,.13),trim)
			ellipsoid(g,rig,Vector3(0,head_y-.18,-.24),Vector3(.13,.14,.16),trim.darkened(.13))
			for side in [-1,1]:
				g.box(rig,Vector3(side*.095,head_y+.025,-.295),Vector3(.09,.057,.034),accent,true)
				var a:=Vector3(side*.18,head_y+.23,0)
				var b:=Vector3(side*.40,head_y+.47,.015)
				var c:=Vector3(side*.32,head_y+.73,.05)
				segment(g,rig,a,b,.072,.055,trim)
				segment(g,rig,b,c,.055,.019,trim)
				segment(g,rig,b,Vector3(side*.60,head_y+.63,.03),.043,.012,trim)
				segment(g,rig,c,Vector3(side*.48,head_y+.86,.035),.027,.006,trim)
			preload("res://field_craft.gd").new().mantle(rig,accent)
			for side in [-1,1]:
				var brow:Node3D=g.box(rig,Vector3(side*.112,head_y+.071,-.295),Vector3(.161,.043,.058),skin)
				brow.rotation.z=side*.36
				segment(g,rig,Vector3(side*.141,head_y-.013,-.275),Vector3(side*.144,head_y-.27,-.295),.046,.006,trim)
				segment(g,rig,Vector3(side*.225,head_y+.28,0),Vector3(side*.29,head_y+.35,0),.079,.077,Color("#b1774b"))
				var arm:Node3D=rig.get_node("ArmL" if side==-1 else "ArmR")
				g.cylinder(arm,Vector3(0,-.34,0),.152,.147,.07,Color("#b1774b"))
			g.cylinder(rig,Vector3(0,1.603,0),.26,.38,.133,Color("#803245"))
			g.RegionArt.gem(g,rig,Vector3(0,1.52,-.36),.074,.206,accent)
	if role<0 or role==2 or role==5:
		weapon(g,rig.get_node("ArmR"),style,accent)
	else:
		# Residents' tools identify their stations without requiring a nameplate.
		match role:
			0: # Innkeeper's apron and belt.
				g.box(rig,Vector3(0,.99,-.245),Vector3(.43,.48,.065),Color("#b59d79"))
				g.box(rig,Vector3(0,.78,-.26),Vector3(.47,.09,.07),trim)
			1: # Quartermaster's inventory chest and shoulder strap.
				g.box(rig,Vector3(.22,.96,-.27),Vector3(.30,.30,.15),Color("#755e3e"))
				g.box(rig,Vector3(.22,1.09,-.355),Vector3(.29,.05,.03),trim)
			3: # Cartographer's tablet and cross-body strap.
				var tablet:Node3D=g.box(rig,Vector3(-.28,1.04,-.30),Vector3(.31,.38,.10),trim)
				tablet.rotation.z=.23
				g.box(tablet,Vector3(0,0,-.06),Vector3(.22,.28,.03),accent,true)
			4: # Artisan's protective apron and small tool.
				g.box(rig,Vector3(0,1.06,-.265),Vector3(.50,.54,.075),Color("#624835"))
				g.box(rig,Vector3(.25,.93,-.33),Vector3(.13,.31,.12),trim)
				g.box(rig,Vector3(.25,1.07,-.33),Vector3(.29,.12,.17),trim)
			_:
				g.box(rig,Vector3(.26,.91,-.22),Vector3(.19,.23,.13),trim)
	return n
