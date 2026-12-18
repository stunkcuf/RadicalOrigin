extends RefCounted
## Local rebuilding, with original world-space construction and renewable reclamation routes.
## The campaign and finite survey ledgers remain untouched. Route sites reuse only already gathered IDs.
const C=preload("res://crafting.gd")
const ART=preload("res://region_art.gd")
const COLOR=Color("#94e5bc")
const STEWARD_POS=Vector3(-7.8,0,46.5)
const PLAZA_POS=Vector3(-11.3,0,45)
const TITLES=[
	["Raise the Tidewatch lamps","Rebuild the harbor stores","Light the Beacon of Return"],
	["Renew the grove lamps","Plant the seed depot","Awaken the Heartwood"],
	["Repair the service lamps","Reassemble the parts depot","Synchronize the Signal Crown"],
	["Rekindle the vigil lamps","Restock the refuge stores","Raise the Ember Vigil"],
	["Restore the prism lamps","Rebuild the crystal depot","Focus the Luminara Spire"],
	["Stoke the forge lamps","Rebuild the tool depot","Raise the Oathstone"],
	["Relight the threshold lamps","Restore the expedition depot","Activate the Dawn Array"]
]
const LANDMARK=["Beacon of Return","Heartwood","Signal Crown","Ember Vigil","Luminara Spire","Oathstone","Dawn Array"]
const STEWARDS=["Mira","Elarin","Vex-17","Sera","Aelith","Rhun","Iona"]
const PURPOSE=[
	"Families are returning to the coast. Help keep their harbor lights burning.",
	"The sanctuary shelters displaced travelers. Help its living grove recover.",
	"The old relays went silent. Restore a supply network for their engineers.",
	"The refuge keeps watch for lost souls. Rebuild its vigil and stores.",
	"Prism keepers need a stable signal to guide travelers home.",
	"The forges support the scattered clans. Bring their stores and oathstone back to life.",
	"The threshold shelters explorers of the Core. Help establish a permanent waystation."
]
const BENEFITS=["Reclamation rewards +8 gold","Workshop fees reduced by 2 gold here","Reclamation supplies yield 3 instead of 2"]
const PROJECT_COST=[2,4,6]
var g:Node3D
var index:=-1
var steward:Node3D
var plate:Label3D
var plaza:Node3D
var built:Node3D
var marker:Node3D
var sites:Array[Dictionary]=[]
var positions:Array[Vector3]=[]

func _init(game:Node3D): g=game

static func empty()->Dictionary:
	return {"tier":0,"runs":0,"sites":[],"taken":[]}

static func record(state:Dictionary,region:int)->Dictionary:
	var table:Variant=state.get("restoration",{})
	if not table is Dictionary: return empty()
	var r:Variant=table.get(str(region),{})
	return r.duplicate(true) if r is Dictionary and r.has("tier") else empty()

static func exact(value:Variant,minimum:int,maximum:int)->bool:
	return (value is int or value is float) and value>=minimum and value<=maximum and int(value)==value

static func normalize_save(state:Dictionary)->bool:
	if not state.has("restoration"): return true
	var raw:Variant=state.restoration
	if not raw is Dictionary: return false
	var result:Dictionary={}
	for key in raw:
		if not key is String or not key.is_valid_int(): return false
		var region:=int(key)
		if region<0 or region>6 or key!=str(region): return false
		var r:Variant=raw[key]
		if not r is Dictionary: return false
		if not exact(r.get("tier"),0,3) or not exact(r.get("runs"),0,1000000000): return false
		var planned:Variant=r.get("sites")
		var taken:Variant=r.get("taken")
		if not planned is Array or not taken is Array or not (planned.size() in [0,3]): return false
		var ids:Array=[]
		var done:Array=[]
		for i in range(planned.size()):
			var id:Variant=planned[i]
			if not exact(id,0,C.NODE_COUNT-1) or int(id)%3!=i or int(id) not in C.gathered(state,region): return false
			ids.append(int(id))
		for id in taken:
			if not exact(id,0,C.NODE_COUNT-1) or int(id) not in ids or int(id) in done: return false
			done.append(int(id))
		result[key]={"tier":int(r.tier),"runs":int(r.runs),"sites":ids,"taken":done}
	state.restoration=result
	return true

func write(r:Dictionary):
	var table:Dictionary=g.state.get("restoration",{}).duplicate(true)
	table[str(index)]=r
	g.state.restoration=table

func current()->Dictionary: return record(g.state,index)
func tier()->int: return current().tier

func clear():
	index=-1
	steward=null
	plate=null
	plaza=null
	built=null
	marker=null
	sites.clear()
	positions.clear()

func spawn(region:int,resource_positions:Array[Vector3]):
	index=region
	positions=resource_positions.duplicate()
	var people:int=g.FactionArt.REGION_PEOPLE[index]
	steward=g.licensed_actor(STEWARD_POS,"Barbarian",1.03) if people==0 else g.FactionArt.create(g,STEWARD_POS,people,"Cleric",1,6)
	steward.rotation.y=-PI/2
	steward.set_meta("restoration_steward",true)
	plate=g.floating(steward,Vector3(0,3.18 if people==4 else 2.8,0),STEWARDS[index]+" • Steward",COLOR)
	plate.pixel_size=.0047
	plate.visibility_range_end=24
	marker=g.ring(steward,Vector3(0,.11,0),.7,COLOR)
	plaza=g.node(g.world,PLAZA_POS)
	g.obstacles.append(Vector3(PLAZA_POS.x,2.45,PLAZA_POS.z))
	var trim:=ART.color(index,"trim")
	var stone:=ART.color(index,"wall")
	g.cylinder(plaza,Vector3(0,.13,0),2.25,2.45,.26,trim)
	g.cylinder(plaza,Vector3(0,.30,0),2.13,2.2,.13,stone)
	for side in [-1,1]:
		g.box(plaza,Vector3(side*1.9,.36,0),Vector3(.24,.25,.9),trim)
	build_project()
	spawn_route()
	refresh_marker()

func build_project():
	if is_instance_valid(built):
		built.hide()
		built.queue_free()
	built=g.node(plaza,Vector3.ZERO)
	built.set_meta("restoration_tier",tier())
	var stone:=ART.color(index,"wall")
	var trim:=ART.color(index,"trim")
	var accent:=ART.color(index,"roof")
	var light:=ART.color(index,"light")
	g.cylinder(built,Vector3(0,.48,0),1.05,1.27,.29,stone)
	# On each stage the silhouette changes visibly; the collision footprint stays fixed.
	if tier()==0:
		for i in range(5):
			var p:=Vector3(cos(i*TAU/5)*1.0,.53,sin(i*TAU/5)*1.0)
			var rubble:Node3D=g.box(built,p,Vector3(.72,.40,.57),trim.lightened(.18))
			rubble.rotation=Vector3(.15*i,i*.7,.2)
		g.cylinder(built,Vector3(0,.94,0),.38,.60,.84,stone.darkened(.13))
		var plate_node:Label3D=g.floating(built,Vector3(0,2.18,0),"Restoration site",Color("#b9c2bf"))
		plate_node.visibility_range_end=18
		return
	for side in [-1,1]:
		g.cylinder(built,Vector3(side*1.70,1.16,.65),.13,.26,1.64,trim)
		g.box(built,Vector3(side*1.70,2.05,.65),Vector3(.44,.43,.44),light,true)
		g.cylinder(built,Vector3(side*1.70,2.32,.65),0,.34,.28,accent)
	g.ring(built,Vector3(0,.39,0),1.8,light)
	g.cylinder(built,Vector3(0,.90,0),.58,.91,.74,stone)
	if tier()>=2:
		for i in range(3):
			var crate:Node3D=g.node(built,Vector3(-1.36+float(i)*1.36,.74,1.43))
			g.box(crate,Vector3.ZERO,Vector3(.72,.65,.69),trim.lightened(.16))
			g.box(crate,Vector3(0,.33,0),Vector3(.78,.10,.74),accent)
			g.box(crate,Vector3(0,0,.35),Vector3(.13,.59,.06),stone)
			g.box(crate,Vector3(0,.13,.39),Vector3(.24,.16,.05),light,true)
		for side in [-1,1]:
			g.cylinder(built,Vector3(side*1.68,1.52,-1.05),.10,.14,2.38,trim)
		var awning:Node3D=g.box(built,Vector3(0,2.78,-1.03),Vector3(3.65,.15,1.26),accent)
		awning.rotation.x=.10
		g.box(built,Vector3(0,2.64,-.43),Vector3(3.46,.18,.08),light)
	if tier()<3:
		ART.gem(g,built,Vector3(0,1.78,0),.33,.72,light)
		return
	# Each culture earns its own original landmark rather than a recolored generic statue.
	match index:
		0:
			g.cylinder(built,Vector3(0,2.03,0),.49,.79,1.77,stone)
			g.cylinder(built,Vector3(0,3.12,0),.79,.79,.22,trim)
			for i in range(6):
				var angle:=i*TAU/6
				g.cylinder(built,Vector3(cos(angle)*.59,3.60,sin(angle)*.59),.08,.08,.88,trim)
			g.ball(built,Vector3(0,3.57,0),.39,light,true)
			g.cylinder(built,Vector3(0,4.25,0),0,.94,.76,accent)
		1:
			g.cylinder(built,Vector3(0,1.98,0),.35,.58,1.65,trim)
			for i in range(6):
				var a:=i*TAU/6
				var branch:Node3D=g.cylinder(built,Vector3(cos(a)*.56,2.88,sin(a)*.56),.08,.18,1.5,trim)
				branch.rotation=Vector3(sin(a)*.72,0,-cos(a)*.72)
				g.ball(built,Vector3(cos(a)*1.03,3.20,sin(a)*1.03),.55,accent.lightened(.14))
			ART.gem(g,built,Vector3(0,3.67,0),.55,1.3,light)
		2:
			g.cylinder(built,Vector3(0,2.05,0),.47,.72,1.7,trim)
			for i in range(3):
				var a:=i*TAU/3
				var ring:Node3D=g.ring(built,Vector3(0,3.04,0),.95,light)
				ring.rotation=Vector3(PI*.30,a,PI*.24)
				var antenna:Node3D=g.box(built,Vector3(cos(a)*.83,3.03,sin(a)*.83),Vector3(.16,1.5,.16),accent)
				antenna.rotation.z=cos(a)*.22
			g.ball(built,Vector3(0,3.08,0),.43,light,true)
		3:
			for side in [-1,1]:
				g.cylinder(built,Vector3(side*.53,2.22,0),.16,.31,2.2,stone)
				g.cylinder(built,Vector3(side*.53,3.55,0),0,.32,.66,accent)
			g.cylinder(built,Vector3(0,2.73,0),.65,.35,.36,trim)
			for i in range(3):
				ART.gem(g,built,Vector3((i-1)*.30,3.25+(.3 if i==1 else 0),0),.20,1.07,light)
		4:
			var diamond:Node3D=ART.gem(g,built,Vector3(0,3.10,0),.73,2.1,light)
			diamond.rotation.z=.16
			for i in range(3):
				var orbit:Node3D=g.ring(built,Vector3(0,2.50+i*.42,0),1.08-i*.11,accent.lightened(.45))
				orbit.rotation.z=(i-1)*.27
		5:
			g.box(built,Vector3(0,1.54,0),Vector3(1.27,.71,.83),trim)
			g.box(built,Vector3(0,2.42,0),Vector3(1.0,1.30,.65),stone)
			var sigil:Node3D=g.box(built,Vector3(0,2.48,.36),Vector3(.53,.53,.08),light,true)
			sigil.rotation.z=PI/4
			g.cylinder(built,Vector3(0,3.23,0),.21,.64,.52,trim)
		6:
			for side in [-1,1]:
				g.box(built,Vector3(side*.85,1.98,0),Vector3(.34,2.07,.58),stone)
				g.box(built,Vector3(side*.85,2.05,.31),Vector3(.14,1.62,.08),light,true)
			var gate_ring:Node3D=g.ring(built,Vector3(0,2.88,0),1.04,light)
			gate_ring.rotation.x=PI/2
			ART.gem(g,built,Vector3(0,3.34,0),.33,.95,light)
	var name_plate:Label3D=g.floating(built,Vector3(0,4.93,0),LANDMARK[index],light)
	name_plate.visibility_range_end=20
	name_plate.pixel_size=.005

func near()->bool:
	return index>=0 and is_instance_valid(steward) and is_instance_valid(g.hero) and g.hero.position.distance_to(steward.position)<2.5

func has_survey()->bool:
	var kinds:Dictionary={}
	for id in C.gathered(g.state,index): kinds[C.kind(id)]=true
	return kinds.size()==3

func project_reason()->String:
	if index<0 or tier()>=3: return "All projects complete"
	if not near(): return "Visit the steward"
	if not has_survey(): return "Discover all three resource types"
	for id in C.MATERIALS:
		if C.count(g.state,id)<PROJECT_COST[tier()]: return "Need more "+C.MATERIAL_NAMES[id]
	return ""

func contribute(expected_tier:int)->bool:
	if index<0 or expected_tier!=tier() or not project_reason().is_empty(): return false
	var r:=current()
	var cost:int=PROJECT_COST[r.tier]
	var mats:Dictionary=g.state.get("materials",{}).duplicate(true)
	for id in C.MATERIALS: mats[id]=C.count(g.state,id)-cost
	g.state.materials=mats
	var reward:int=30+index*6+int(r.tier)*10
	var xp:int=35+index*5+int(r.tier)*15
	r.tier+=1
	write(r)
	g.state.gold+=reward
	g.award_xp(xp)
	build_project()
	g.save_game()
	g.tone(720,.24)
	g.say("Restoration complete • "+BENEFITS[r.tier-1],5)
	return true

func status()->String:
	if index<0 or not has_survey(): return "locked"
	var r:=current()
	if r.sites.is_empty(): return "available"
	return "ready" if r.taken.size()==3 else "active"

func accept()->bool:
	if not near() or status()!="available" or not has_survey(): return false
	var r:=current()
	var prior:=C.gathered(g.state,index)
	prior.sort()
	var selected:Array=[]
	for i in range(3):
		var options:=prior.filter(func(id): return int(id)%3==i)
		if options.is_empty(): return false
		selected.append(options[posmod(r.runs+i,options.size())])
	r.sites=selected
	r.taken=[]
	write(r)
	spawn_route()
	refresh_marker()
	g.save_game()
	g.say("Reclamation route accepted • follow green diamonds on the map",4)
	return true

func spawn_route():
	for site in sites:
		if is_instance_valid(site.n): site.n.hide();site.n.queue_free()
	sites.clear()
	if status()!="active": return
	var r:=current()
	for id in r.sites:
		if id in r.taken: continue
		if id<0 or id>=positions.size(): continue
		var p:=positions[id]
		var n:Node3D=g.node(g.world,p)
		var color:Color=g.resource_color(C.kind(id))
		# Reclaimed supply marker is a field crate, not a respawned original survey deposit.
		g.box(n,Vector3(0,.31,0),Vector3(.78,.62,.76),Color("#264941"))
		g.box(n,Vector3(0,.64,0),Vector3(.86,.15,.84),Color("#64877a"))
		for side in [-1,1]:
			g.box(n,Vector3(side*.23,.37,.40),Vector3(.12,.55,.08),color)
		g.box(n,Vector3(0,.46,.45),Vector3(.20,.20,.05),color,true)
		g.ring(n,Vector3(0,.08,0),.79,COLOR)
		var nameplate:Label3D=g.floating(n,Vector3(0,1.26,0),"Reclaim "+C.MATERIAL_NAMES[C.kind(id)],COLOR)
		nameplate.visibility_range_end=13
		nameplate.pixel_size=.0048
		sites.append({"n":n,"id":id})

func refresh_marker():
	if not is_instance_valid(plate): return
	plate.text=("?  " if status()=="ready" else "")+STEWARDS[index]+" • Steward"
	plate.modulate=g.GOLD if status()=="ready" else COLOR

func collect(id:int)->bool:
	if index<0 or not g.active or status()!="active": return false
	var r:=current()
	if id not in r.sites or id in r.taken: return false
	var picked:Dictionary={}
	for site in sites:
		if int(site.id)==id and g.hero.position.distance_to(site.n.position)<2.65: picked=site;break
	if picked.is_empty(): return false
	var qty:=3 if tier()==3 else 2
	var kind:=C.kind(id)
	var mats:Dictionary=g.state.get("materials",{}).duplicate(true)
	mats[kind]=C.count(g.state,kind)+qty
	g.state.materials=mats
	r.taken.append(id)
	write(r)
	picked.n.hide()
	picked.n.queue_free()
	sites.erase(picked)
	g.start_action("gather",.58)
	refresh_marker()
	g.tone(485,.18)
	g.say("Route complete • claim at "+STEWARDS[index]+" (gold ?)" if status()=="ready" else "Reclaimed %d × %s • %d / 3"%[qty,C.MATERIAL_NAMES[kind],r.taken.size()],4)
	g.save_game()
	return true

func claim()->bool:
	if not near() or status()!="ready": return false
	var r:=current()
	r.runs+=1
	r.sites=[]
	r.taken=[]
	write(r)
	g.state.gold+=14+index*4+(8 if r.tier>=1 else 0)
	g.award_xp(20+index*5)
	refresh_marker()
	g.save_game()
	g.tone(690,.22)
	g.say("Reclamation rewarded • materials retained",3)
	return true

func prompt()->String:
	if near(): return "E   Claim reclamation reward" if status()=="ready" else "E   "+STEWARDS[index]+" • Restoration steward"
	for site in sites:
		if g.hero.position.distance_to(site.n.position)<2.65: return "E   Reclaim "+C.MATERIAL_NAMES[C.kind(site.id)]
	return ""

func interact()->bool:
	if index<0: return false
	if near(): menu();return true
	for site in sites.duplicate():
		if collect(site.id): return true
	return false

func target()->Vector3:
	if status()=="ready" or sites.is_empty(): return STEWARD_POS
	var p:Vector3=sites[0].n.position
	for site in sites:
		if g.hero.position.distance_squared_to(site.n.position)<g.hero.position.distance_squared_to(p): p=site.n.position
	return p

func summary()->String:
	if status()=="ready": return "Claim: "+STEWARDS[index]
	if status()=="active": return "Reclaim supplies  %d / 3"%current().taken.size()
	return "Restoration  %d / 3"%tier()

func distance()->String:
	if index<0: return ""
	var d:Vector3=target()-g.hero.position
	var dir:="N" if d.z<0 else "S"
	if absf(d.x)>absf(d.z): dir="E" if d.x>0 else "W"
	return "%dm %s  •  M map"%[int(d.length()),dir]

func menu():
	if index<0: return
	var r:=current()
	var v:VBoxContainer=g.menu(ART.palette(index).settlement+" • Restoration",STEWARDS[index]+" • "+PURPOSE[index],840,true)
	var where:="At the steward" if near() else "Visit the steward (R on map)"
	g.label(v,"Projects  %d / 3     •     %s"%[r.tier,where],17,COLOR)
	for i in range(3):
		var row:=HBoxContainer.new()
		v.add_child(row)
		var text:=VBoxContainer.new()
		text.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		row.add_child(text)
		g.label(text,("✓  " if i<r.tier else "◆  " if i==r.tier else "◇  ")+TITLES[index][i],18,COLOR if i<=r.tier else Color("#a8bdc4"))
		g.label(text,BENEFITS[i]+(" • %d each ore, herb, quartz"%PROJECT_COST[i] if i>=r.tier else ""),14,Color("#b8cbd8"))
		if i==r.tier:
			var expected:=i
			var b:Button=g.button(row,"Contribute",func(): confirmation(expected))
			b.disabled=not project_reason().is_empty()
	if r.tier<3:
		g.label(v,"Your materials: "+g.material_summary(),14,g.GOLD)
		var reason:=project_reason()
		if not reason.is_empty(): g.label(v,reason,15)
	if has_survey():
		var line:=HSeparator.new()
		v.add_child(line)
		g.label(v,"Reclamation route • "+str(r.runs)+" completed",18,COLOR)
		g.label(v,("Reclaim %d of each material; reward %d gold + %d XP."%[3 if r.tier==3 else 2,14+index*4+(8 if r.tier>=1 else 0),20+index*5]) if status()=="available" else summary()+"  •  "+distance(),15)
		var route_state:=status()
		var route_runs:int=r.runs
		var b:Button=g.button(v,"Accept reclamation route" if route_state=="available" else "Claim reclamation reward" if route_state=="ready" else "Route in progress",func():
			if current().runs!=route_runs or status()!=route_state: return
			if route_state=="available" and accept(): g.close_menu()
			elif route_state=="ready" and claim(): menu())
		b.disabled=not near() or status()=="active"
	if not has_survey(): g.label(v,"Discover one of each wilderness resource to unlock renewable supply routes.",15,COLOR)
	g.button(v,"Local map",g.waystone_menu)
	g.button(v,"Return to game",g.close_menu)

func confirmation(expected:int):
	if index<0 or expected!=tier() or not project_reason().is_empty(): return
	var cost:int=PROJECT_COST[expected]
	var v:VBoxContainer=g.menu(TITLES[index][expected],"Contribute crafting materials to visibly rebuild the settlement?",690,true)
	g.label(v,"Spend: %d Ironroot Ore, %d Dawnleaf, %d Echo Quartz."%[cost,cost,cost],19,g.GOLD)
	g.label(v,"Unlock: "+BENEFITS[expected],18,COLOR)
	g.label(v,"Reward: %d gold • %d XP"%[30+index*6+expected*10,35+index*5+expected*15],17)
	g.button(v,"Confirm contribution",func():
		contribute(expected)
		menu())
	g.button(v,"Cancel",menu)
