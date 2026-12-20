extends RefCounted
## Main hand is independent of relics. Earned tiers are projected from the
## canonical commission and encounter counters: no new save or network fields.
const BUILD=3046
const NAMES=["Vanguard","Astral Focus","Veilblade","Dawn Censer"]
const PREFIX=["Starter","Wayfarer","Resonant"]
const BONUS=[0,6,12]
const COLORS=[Color("#b7c4ce"),Color("#edb769"),Color("#80e9e5")]
const FactionArt=preload("res://faction_art.gd")
const PATH="Rig/ArmR/ClassWeapon"
const GEMS=["Sun amber","Lumen crystal","Veilglass","Dawn crystal"]

static func tier(p:Dictionary)->int:
	if int(p.get("commissions",0))<2: return 0
	return 2 if int(p.get("clears",0))>0 or int(p.get("heartwood",0))>0 or int(p.get("tidal",0))>0 else 1

static func title(style:int,rank_:int)->String:
	return PREFIX[rank_]+" "+NAMES[clampi(style,0,NAMES.size()-1)]

static func factor(p:Dictionary)->float:
	return 1.+.01*BONUS[tier(p)]

static func requirement(p:Dictionary)->String:
	match tier(p):
		0: return "Complete two commissions (%d / 2) to fit your Wayfarer weapon."%p.get("commissions",0)
		1: return "Clear the realm trial or defeat Heartwood or Tideglass to fit your Resonant weapon."
	return "Resonant main-hand upgrade complete."

static func route(p:Dictionary)->String:
	match tier(p):
		0: return "commission"
		1: return "convergence"
	return ""

static func equip(actor:Node3D,rank_:int,choice:=0):
	var handle:=actor.get_node_or_null(PATH) as Node3D
	if handle==null or (int(handle.get_meta("weapon_tier",-1))==rank_ and int(handle.get_meta("weapon_choice",-1))==choice): return
	handle.set_meta("weapon_tier",rank_)
	handle.set_meta("weapon_choice",choice)
	var asset:=handle.get_node_or_null("Asset")
	if asset==null: return
	var meshes:=asset.find_children("*","MeshInstance3D",true,false)
	if asset is MeshInstance3D: meshes.push_front(asset)
	for node in meshes:
		var m:=node as MeshInstance3D
		if m.mesh==null: continue
		for i in range(m.mesh.get_surface_count()):
			# Reversion (including old realm) must restore the original asset.
			m.set_surface_override_material(i,null)
		if rank_<=0 and choice==0: continue
		var colors:Dictionary={"Old sun bronze":COLORS[rank_].darkened(.17),"Polished moon alloy":COLORS[rank_].lightened(.2)}
		if rank_==2 or choice!=0:
			var accent:Color=[COLORS[rank_],Color("#f3a45a"),Color("#bda5ff")][clampi(choice,0,2)]
			for gem in GEMS: colors[gem]=accent
			if choice!=0: colors["Polished moon alloy"]=accent.lightened(.23)
		FactionArt.dye(m,colors)
