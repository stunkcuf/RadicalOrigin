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

const WEAPONS={
	"Warrior":preload("res://assets/equipment/vanguard.glb"),
	"Rogue":preload("res://assets/equipment/veilblade.glb"),
	"Mage":preload("res://assets/equipment/astral_focus.glb"),
	"Cleric":preload("res://assets/equipment/dawn_censer.glb")
}

static func weapon(g:Node3D,hand:Node3D,style:String,_accent:Color):
	# Origin is the grip, not the mesh bounds. Reuse the same asset in the
	# wardrobe, live world and other players' animated right arm joint.
	var handle:Node3D=g.node(hand,Vector3(0,-.58,-.13))
	handle.name="ClassWeapon"
	handle.rotation.x=.20
	# Angle the grip away from the shoulder. The old vertical rest pose
	# hid the blade behind pauldrons on broad races.
	handle.rotation.z=-.36 if style in ["Mage","Cleric"] else -.82
	handle.set_meta("style",style)
	var scene:PackedScene=WEAPONS.get(style,WEAPONS.Warrior)
	var asset:Node3D=scene.instantiate()
	asset.name="Asset"
	handle.add_child(asset)

# One authored GLB per people, containing meshes in local joint space.
# Imported Mesh resources are shared; only a small cached palette of material
# overrides varies by culture/class. Gameplay colliders, world positions and
# authoritative equipment do not depend on visual mesh bounds.
const PEOPLE_MODELS=[
	preload("res://assets/peoples/pax.glb"),
	preload("res://assets/peoples/ux13.glb"),
	preload("res://assets/peoples/mitpal.glb"),
	preload("res://assets/peoples/swathern.glb"),
	preload("res://assets/peoples/actorian.glb")
]
const SHOULDERS=[.40,.46,.56,.43,.46]
const HIPS=[.19,.19,.25,.15,.19]
const COATS=["#526c77","#52687a","#596044","#80769e","#49354f"]
const TRIMS=["#d3a568","#8b9ba7","#cdb782","#ebddf8","#bfae93"]
const CLASS_COATS={"Warrior":"#704450","Mage":"#493879","Cleric":"#31685c","Rogue":"#2f425c"}
const CLASS_ACCENTS={"Warrior":"#ffd77d","Mage":"#74ceff","Cleric":"#9cf5d0","Rogue":"#bd9ffc"}
static var palette:Dictionary={}

static func dye(mesh:MeshInstance3D,colors:Dictionary):
	for i in range(mesh.mesh.get_surface_count()):
		var original:=mesh.mesh.surface_get_material(i) as StandardMaterial3D
		if original==null or not colors.has(original.resource_name): continue
		var color:Color=colors[original.resource_name]
		var key:=original.resource_name+":"+color.to_html()
		if not palette.has(key):
			var m:=original.duplicate() as StandardMaterial3D
			m.albedo_color=color
			if m.emission_enabled: m.emission=color
			palette[key]=m
		mesh.set_surface_override_material(i,palette[key])

static func create(g:Node3D,p:Vector3,people:int,style:String,sub_faction:int=0,role:=-1)->Node3D:
	people=clampi(people,0,PEOPLE_MODELS.size()-1)
	var n:Node3D=g.node(g.world,p)
	var rig:Node3D=g.node(n,Vector3.ZERO)
	rig.name="Rig"
	var accent:=Color(ACCENTS[people][clampi(sub_faction,0,1)])
	var armor:=Color(COATS[people])
	var trim:=Color(TRIMS[people])
	if people==0:
		armor=Color(CLASS_COATS.get(style,COATS[0]))
		accent=Color(CLASS_ACCENTS.get(style,ACCENTS[0][0]))
	if role>=0: accent=accent.darkened(.24)
	var colors:Dictionary={"CultureCloth":armor.darkened(.18),"CulturePanel":armor.lightened(.13),"CultureTrim":trim,"CultureLumen":accent}
	n.set_meta("people",people)
	n.set_meta("art_role",role)
	n.set_meta("authored_people",true)
	var source:Node3D=PEOPLE_MODELS[people].instantiate()
	# The GLB uses local vertices per articulated part. Grip/boot geometry
	# stays aligned to the existing arm/leg pivots for every animation.
	for part in source.get_children():
		if not part is MeshInstance3D: continue
		var element:=part as MeshInstance3D
		var name_:String=element.name
		var parent:=rig
		if name_ in ["ArmL","ArmR","LegL","LegR"]:
			var side:float=-1.0 if name_.ends_with("L") else 1.0
			var arm:bool=name_.begins_with("Arm")
			parent=g.node(rig,Vector3(side*float(SHOULDERS[people]),1.47,0) if arm else Vector3(side*float(HIPS[people]),.78,0))
			parent.name=name_
			if not arm and people==3: parent.hide()
		elif name_ in ["PaxMantle","VesperMantle"]:
			parent=g.node(rig,Vector3(0,1.45,.19))
			parent.name=name_
		element.owner=null
		source.remove_child(element)
		parent.add_child(element)
		if parent!=rig: element.name="AuthoredMesh"
		dye(element,colors)
	source.free()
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
