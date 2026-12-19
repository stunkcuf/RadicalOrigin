extends RefCounted
## Original solid relic models used both on Renn's display rack and heroes.
const Gear=preload("res://realm_gear.gd")
const BULWARK_ASSET=preload("res://assets/equipment/lumen_bulwark.glb")
const METAL=Color("#4c5c6c")
const BRASS=Color("#c8ac74")

static func model(g:Node3D,parent:Node3D,item:int,pos:Vector3,scale_:float=1.0)->Node3D:
	var n:Node3D=g.node(parent,pos)
	n.scale=Vector3.ONE*scale_
	var accent:Color=Gear.ITEMS[item].color
	match item:
		Gear.BULWARK:
			var asset:Node3D=BULWARK_ASSET.instantiate()
			asset.name="Asset"
			n.add_child(asset)
		Gear.PRISM:
			# Floating octahedron supported by articulated brass conductors.
			g.RegionArt.gem(g,n,Vector3.ZERO,.25,.87,accent)
			for side in [-1,1]:
				g.FactionArt.segment(g,n,Vector3(side*.15,-.44,0),Vector3(side*.38,-.09,0),.07,.055,BRASS)
				g.FactionArt.segment(g,n,Vector3(side*.38,-.09,0),Vector3(side*.22,.39,0),.055,.03,METAL)
				g.RegionArt.gem(g,n,Vector3(side*.37,-.04,0),.075,.22,accent)
			g.ring(n,Vector3(0,-.15,0),.34,BRASS)
			g.ring(n,Vector3(0,.19,0),.27,accent)
		Gear.HEARTROOT:
			# Living seed in a woven twig enclosure; luminous leaf tips.
			g.FactionArt.ellipsoid(g,n,Vector3.ZERO,Vector3(.22,.32,.18),Color("#689967"))
			g.RegionArt.gem(g,n,Vector3(0,0,.15),.10,.30,accent)
			for side in [-1,1]:
				g.FactionArt.segment(g,n,Vector3(0,-.40,0),Vector3(side*.31,-.04,0),.08,.06,Color("#7c6250"))
				g.FactionArt.segment(g,n,Vector3(side*.31,-.04,0),Vector3(0,.39,0),.06,.035,BRASS)
				var leaf:Node3D=g.node(n,Vector3(side*.20,.34,0))
				g.FactionArt.ellipsoid(g,leaf,Vector3.ZERO,Vector3(.12,.23,.08),accent)
				leaf.rotation.z=side*-.65
			g.ring(n,Vector3(0,-.37,0),.15,BRASS)
	return n

static func display(g:Node3D,forge:Node3D):
	var rack:Node3D=g.node(forge,Vector3(-2.15,0,1.65))
	g.box(rack,Vector3(0,.53,0),Vector3(3.0,1.06,.66),METAL)
	g.box(rack,Vector3(0,1.10,0),Vector3(3.13,.14,.83),BRASS)
	for item in range(1,4):
		var base:=Vector3((item-2)*1.0,1.18,0)
		g.cylinder(rack,base,.37,.39,.15,Color("#303e49"))
		model(g,rack,item,base+Vector3(0,.52,0),.78)
	g.floating(rack,Vector3(0,2.40,0),"Renn's relic forge",Color("#efcb90")).pixel_size=.0046

static func equip(g:Node3D,hero:Node3D,item:int):
	if item<Gear.NONE or item>=Gear.ITEMS.size(): item=Gear.NONE
	if item==int(hero.get_meta("relic_item",-1)): return
	hero.set_meta("relic_item",item)
	if hero.has_node("EquippedRelic"): hero.get_node("EquippedRelic").free()
	var arm:=hero.get_node_or_null("Rig/ArmL") as Node3D
	if arm!=null and arm.has_node("EquippedShield"): arm.get_node("EquippedShield").free()
	if item==Gear.NONE: return
	# Retain the existing relic-state node for previews and network updates.
	var mount:Node3D=g.node(hero,Vector3(1.02,1.48,.30))
	mount.name="EquippedRelic"
	mount.set_meta("item",item)
	if item==Gear.BULWARK and arm!=null:
		# Shield straps are aligned to the animated left forearm. This
		# works identically on the five race rigs and the paper doll.
		var worn:Node3D=model(g,arm,item,Vector3(-.15,-.44,-.21),.86)
		worn.name="EquippedShield"
		worn.rotation.z=-.13
		worn.rotation.y=.13
	else:
		model(g,mount,item,Vector3.ZERO,.70)
