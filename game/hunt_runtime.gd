extends RefCounted
## Renewable, explicitly accepted adventures in cleared regions.
## IDs and rewards are separate from campaign and field-contract progress.
const Combat=preload("res://enemy_combat.gd")
const Progress=preload("res://region_progress.gd")
const Craft=preload("res://crafting.gd")
const COUNT=3
const COLOR=Color("#f2ac68")
const NAMES=["Tideworn raiders","Wild rootbound","Rogue relay patrol","Restless revenants","Unbound astral spirits","Order remnants","Prime sentinels"]
var g:Node3D
var region:=-1
var giver:Node3D
var marker:Label3D
var plate:Label3D
var spots:Array[Vector3]=[]

func _init(game:Node3D):
	g=game

func clear():
	region=-1
	giver=null
	marker=null
	plate=null
	spots.clear()

static func normalize_save(state:Dictionary)->bool:
	# Absence is the legacy format. A present but damaged ledger is rejected
	# rather than silently regenerating already credited or defeated hunts.
	if not state.has("wild_hunts"): return true
	var raw:Variant=state.wild_hunts
	if not raw is Dictionary: return false
	var normalized:Dictionary={}
	for key in raw:
		if not key is String or not key.is_valid_int(): return false
		var index:=int(key)
		if str(index)!=key or index<0 or index>=7 or not Progress.cleared(state,index): return false
		var r:Variant=raw[key]
		if not r is Dictionary: return false
		for field in ["runs","level"]:
			var value:Variant=r.get(field)
			if not (value is int or value is float) or int(value)!=value or value<0: return false
		if int(r.level)>100 or not r.get("defeated") is Array: return false
		var ids:=Progress.ids(r.defeated,COUNT)
		if ids.size()!=r.defeated.size() or (int(r.level)==0 and not ids.is_empty()): return false
		normalized[key]={"runs":int(r.runs),"level":int(r.level),"defeated":ids}
	state.wild_hunts=normalized
	return true

func record()->Dictionary:
	var ledger:Variant=g.state.get("wild_hunts",{})
	if not ledger is Dictionary: return {"runs":0,"level":0,"defeated":[]}
	var raw:Variant=ledger.get(str(region),{})
	if not raw is Dictionary: return {"runs":0,"level":0,"defeated":[]}
	return {"runs":maxi(0,int(raw.get("runs",0))),"level":clampi(int(raw.get("level",0)),0,100),"defeated":Progress.ids(raw.get("defeated",[]),COUNT)}

func write(r:Dictionary):
	var ledger:Variant=g.state.get("wild_hunts",{})
	var next:Dictionary=ledger.duplicate(true) if ledger is Dictionary else {}
	next[str(region)]=r.duplicate(true)
	g.state.wild_hunts=next

func available()->bool:
	return region>=0 and Progress.cleared(g.state,region)

func status()->String:
	if not available(): return "locked"
	var r:=record()
	if r.level==0: return "available"
	return "ready" if r.defeated.size()==COUNT else "active"

func near()->bool:
	return is_instance_valid(giver) and is_instance_valid(g.hero) and g.hero.position.distance_to(giver.position)<2.5

func reward_gold()->int: return 24+region*7
func reward_xp()->int: return 45+region*12
func title()->String: return NAMES[region] if region>=0 else "Wilderness hunt"

func spawn(index:int):
	clear()
	region=index
	for c in g.citizens:
		if int(c.role)==3:
			giver=c.n
			plate=c.plate
			break
	if not available(): return
	# Deterministic sites outside existing campaign objectives, gathering nodes,
	# quest props, settlement and obstacle footprints.
	var avoid:Array[Vector3]=g.resource_sites(index)
	var rng:=RandomNumberGenerator.new()
	rng.seed=46123+index*1511
	for attempt in range(1200):
		var p:=Vector3(rng.randf_range(-35,35),0,rng.randf_range(-44,15))
		if not g.valid_resource_site(p,avoid,index): continue
		if spots.any(func(q): return q.distance_to(p)<16.0): continue
		spots.append(p)
		avoid.append(p)
		if spots.size()==COUNT: break
	if spots.size()!=COUNT:
		push_error("Wilderness hunt sites failed in region %d"%index)
		return
	# Original physical notice board at the Cartographer's station.
	var board:Node3D=g.node(giver,Vector3(1.12,0,0))
	for side in [-1,1]:
		g.box(board,Vector3(.50*side,.72,0),Vector3(.13,1.44,.19),Color("#5a4a3e"))
	g.box(board,Vector3(0,1.1,0),Vector3(1.08,.90,.14),Color("#344653"))
	g.box(board,Vector3(0,1.10,-.086),Vector3(.86,.68,.025),Color("#bda47d"))
	for j in range(3):
		g.box(board,Vector3(-.06,1.30-j*.16,-.11),Vector3(.62-j*.09,.035,.018),Color("#514b48"))
	marker=g.floating(giver,Vector3(0,3.75,0),"H",COLOR)
	marker.pixel_size=.007
	marker.visibility_range_end=35
	refresh()
	if status()=="active": spawn_targets()

func refresh():
	if not is_instance_valid(marker): return
	var ready:=status()=="ready"
	marker.text="?" if ready else "H"
	marker.modulate=g.GOLD if ready else COLOR
	plate.text="Cartographer • Claim hunt" if ready else "Cartographer • Hunts"
	plate.modulate=g.GOLD if ready else g.FRIENDLY

func spawn_targets():
	if status()!="active" or spots.size()!=COUNT: return
	var r:=record()
	for id in range(COUNT):
		if id in r.defeated: continue
		var profile:=Combat.profile(mini(region,5),id)
		var level:int=mini(int(r.level),30)
		var health:=158.0+region*32+level*7
		var e:Dictionary=g.spawn_enemy(profile,spots[id],health,"Hunt • "+str(profile.role),false,-1,id)
		g.ring(e.n,Vector3(0,.10,0),float(profile.ring)*1.15,COLOR)

func accept()->bool:
	if status()!="available" or not near() or spots.size()!=COUNT: return false
	var r:=record()
	r.level=clampi(int(g.state.level),1,100)
	r.defeated=[]
	write(r)
	spawn_targets()
	refresh()
	g.save_game()
	g.say("Hunt accepted • orange foes marked on map",5)
	return true

func defeated(id:int):
	if status()!="active" or id<0 or id>=COUNT: return
	var r:=record()
	if id in r.defeated: return
	r.defeated.append(id)
	write(r)
	g.save_game()
	if status()=="ready":
		refresh()
		g.say("Quest objective complete! Claim hunt at Cartographer",6)
		g.tone(780,.3)
	else:
		g.say("Hunt progress • %d / %d"%[r.defeated.size(),COUNT],2.5)

func claim()->bool:
	if status()!="ready" or not near(): return false
	var r:=record()
	r.runs+=1
	r.level=0
	r.defeated=[]
	write(r)
	g.state.gold+=reward_gold()
	var raw:Variant=g.state.get("materials",{})
	var materials:Dictionary=raw.duplicate(true) if raw is Dictionary else {}
	for kind in Craft.MATERIALS: materials[kind]=Craft.count(g.state,kind)+2
	g.state.materials=materials
	g.award_xp(reward_xp())
	g.save_game()
	refresh()
	g.say("Hunt rewarded • gold, XP and crafting materials",4)
	g.tone(740,.25)
	return true

func summary()->String:
	match status():
		"active": return "Marked foes  %d / %d"%[record().defeated.size(),COUNT]
		"ready": return "✓ Claim at Cartographer"
		"available": return "Repeatable hunt available"
	return ""

func distance()->String:
	if not is_instance_valid(g.hero): return ""
	var target:Vector3=Vector3.ZERO
	if status()=="ready" and is_instance_valid(giver): target=giver.position
	elif status()=="active":
		var best:=INF
		for e in g.enemies:
			if int(e.get("hunt_id",-1))<0: continue
			var d:float=g.hero.position.distance_squared_to(e.n.position)
			if d<best: best=d;target=e.n.position
		if best==INF: return ""
	else: return ""
	var delta:Vector3=target-g.hero.position
	if delta.length()<2.5: return "Nearby • E interact"
	var heading:=""
	if absf(delta.z)>absf(delta.x)*.45: heading="N" if delta.z<0 else "S"
	if absf(delta.x)>absf(delta.z)*.45: heading+="E" if delta.x>0 else "W"
	return "%d m • %s • M map"%[roundi(delta.length()),heading]

func menu():
	if not available(): return
	var r:=record()
	var v:VBoxContainer=g.menu("Wilderness hunts • "+title(),"Cartographer • "+str(g.RegionArt.palette(region).settlement),790,true)
	g.label(v,"The main campaign has moved on, but remnants still roam the wilds. Hunt three marked foes, then return to the Cartographer for your reward.",18)
	g.label(v,summary(),20,g.GOLD if status()=="ready" else COLOR)
	if status() in ["active","ready"]: g.label(v,distance(),16)
	g.label(v,"Reward: %d gold • %d XP • 2 of each crafting material"%[reward_gold(),reward_xp()],16,g.GOLD)
	g.label(v,"Hunts completed in this region: %d"%r.runs,15)
	if status()=="available":
		var b:Button=g.button(v,"Accept wilderness hunt" if near() else "Visit Cartographer to accept",func():
			if accept(): g.close_menu())
		b.disabled=not near() or spots.size()!=COUNT
	elif status()=="ready":
		var b:Button=g.button(v,"Claim hunt reward" if near() else "Return to Cartographer",func():
			if claim(): g.close_menu())
		b.disabled=not near()
	g.button(v,"Map & hunt locations",g.waystone_menu)
	g.button(v,"Return to game",g.close_menu)
