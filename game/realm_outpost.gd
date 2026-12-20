extends RefCounted
const StoryArt=preload("res://realm_story_art.gd")
## Original Eldryth waystation architecture and interactive object presentation.
## No imported assets beyond existing tracked faction character rigs.
const Vista=preload("res://realm_vista.gd")
const Sim=preload("res://trial_sim.gd")
const RayArt=preload("res://sky_ray_art.gd")
const DialArt=preload("res://sundial_art.gd")
const GearArt=preload("res://realm_gear_art.gd")
const AtlasArt=preload("res://realm_atlas_art.gd")
const STONE=Color("#546778")
const BRASS=Color("#b49a68")
const LIGHT=Color("#7fded2")
const GOLD=Color("#efc880")

static func lamp(g:Node,p:Vector3):
	var n:Node3D=g.node(g.world,p)
	g.cylinder(n,Vector3(0,1.0,0),.13,.29,2.0,STONE)
	g.box(n,Vector3(0,2.0,0),Vector3(.78,.17,.78),BRASS)
	g.RegionArt.gem(g,n,Vector3(0,2.34,0),.23,.55,LIGHT)
	g.box(n,Vector3(0,2.72,0),Vector3(.8,.10,.8),STONE)

static func shelter(g:Node,p:Vector3,color:Color)->Node3D:
	var n:Node3D=g.node(g.world,p)
	g.box(g.world,p+Vector3(0,.06,0),Vector3(6,.12,4),STONE)
	for x in [-2.7,2.7]:
		for z in [-1.65,1.65]:
			g.cylinder(n,Vector3(x,1.7,z),.15,.23,3.4,BRASS)
	g.box(n,Vector3(0,3.45,0),Vector3(6.4,.24,4.3),color)
	g.box(n,Vector3(0,3.66,0),Vector3(5.7,.25,3.8),STONE)
	for x in [-2.1,0,2.1]: g.box(n,Vector3(x,3.1,1.9),Vector3(.8,.45,.13),LIGHT,true)

	return n

# Hide only the canopy crossing the camera arm. Keep the floor, character,
# forge, interact ring and NPC label in place while looking through a stall.
static func clear_view(art:Dictionary,camera:Vector3,focus:Vector3):
	Sim.Camps.clear_view(art.get("camps",[]),camera,focus)
	for cover in art.get("covers",[]):
		var bounds:=AABB(cover.position+Vector3(-3.46,0,-2.42),Vector3(6.92,4.05,4.84))
		cover.visible=bounds.intersects_segment(camera,focus)==null

	# The ring is wider than the stone base. Leave the far lantern visible.
	for post in art.get("hearth_posts",[]):
		if post.global_position.distance_squared_to(focus)>900.:
			if not post.visible: post.show()
			continue
		var bounds:=AABB(post.global_position+Vector3(-1.15,0,-1.15),Vector3(2.3,4.4,2.3))
		post.visible=bounds.intersects_segment(camera,focus)==null

const Reach=preload("res://reach_art.gd")

static func create(g:Node,story:=false,modern:=true)->Dictionary:
	Reach.create(g,modern)
	var posts:=Reach.towns(g)
	var landmarks:=preload("res://wilderness_landmarks.gd").art(g,Reach.height_at)
	var relays:=Sim.Relays.art(g,Reach.height_at)
	var dispatches:=Sim.Dispatch.art(g,Reach.height_at)
	Sim.WildEncounters.art(g,Reach.height_at)
	var champions:Array=[] if story else Sim.Champions.art(g,Reach.height_at)
	var camps:Array=[] if story else Sim.Camps.art(g,Reach.height_at)
	var field_deposits:Array=[] if story else Sim.FieldJobs.art(g,Reach.height_at)
	Vista.environment(g,false)
	var floor:MeshInstance3D=g.box(g.world,Vector3(0,-.24,0),Vector3(34,.48,40),Color("#687568"))
	g.ground_surface(floor,Color("#687568"),Color("#879381"),1.4,true)
	# Original central avenue and plaza with continuous open sight lines.
	var avenue:MeshInstance3D=g.box(g.world,Vector3(0,.035,-1),Vector3(4,.07,36),STONE)
	g.ground_surface(avenue,Color("#61667c"),Color("#9398a4"),.68,true)
	g.box(g.world,Vector3(0,.042,11),Vector3(26,.08,5),Color("#909b98"))
	# Eight inlaid arrival stations match authoritative spawn slots.
	g.box(g.world,Vector3(0,.055,14.4),Vector3(13.8,.10,5.4),Color("#79888b"))
	for slot in range(Sim.REALM_CAPACITY):
		var p:=Sim.arrival_position(slot)
		g.box(g.world,p+Vector3(0,.115,0),Vector3(2.48,.04,2.30),Color("#9aaca3"))
		g.ring(g.world,p+Vector3(0,.151,0),.84,BRASS)
		g.box(g.world,p+Vector3(0,.148,-.84),Vector3(.46,.035,.16),LIGHT,true)
	for z in range(-16,17,2):
		g.box(g.world,Vector3(-2.15,.08,z),Vector3(.16,.10,1.6),BRASS)
		g.box(g.world,Vector3(2.15,.08,z),Vector3(.16,.10,1.6),BRASS)
	for side in [-1,1]:
		for z in [-16,-2,15]: lamp(g,Vector3(side*14.8,0,z))
	# Four collision-matched columns mark the settlement's survey corners.
	for p in Sim.PILLARS:
		var n:Node3D=g.node(g.world,p)
		g.cylinder(n,Vector3(0,.18,0),1.04,1.04,.36,STONE)
		g.cylinder(n,Vector3(0,1.25,0),.56,.78,2.5,Color("#82968c"))
		g.ring(n,Vector3(0,2.5,0),.65,BRASS)
		g.RegionArt.gem(g,n,Vector3(0,3.05,0),.30,.86,LIGHT)
	# The named steward and actual workshop have matching server interact points.
	var covers:=[shelter(g,Sim.STEWARD+Vector3(-1.6,0,1.0),Color("#4e676a")),
		shelter(g,Sim.WORKSHOP+Vector3(1.8,0,1.0),Color("#5a677f"))]
	if story: return {}
	var steward:Node3D=g.FactionArt.create(g,Sim.STEWARD,3,"Cleric",0)
	var steward_label:Label3D=g.floating(steward,Vector3(0,3.4,0),"Steward Ilyra",GOLD)
	steward_label.pixel_size=.0052
	g.ring(g.world,Sim.STEWARD+Vector3(0,.11,0),Sim.USE_REACH,Color("#adbd85"))
	var artisan:Node3D=g.FactionArt.create(g,Sim.WORKSHOP+Vector3(2,0,1.6),1,"Warrior",0)
	g.floating(artisan,Vector3(0,3.4,0),"Artificer Renn",GOLD).pixel_size=.005
	var forge:Node3D=g.node(g.world,Sim.WORKSHOP)
	g.box(forge,Vector3(0,.38,0),Vector3(1.7,.76,1.05),STONE)
	g.box(forge,Vector3(0,.85,0),Vector3(2.1,.18,1.3),BRASS)
	g.cylinder(forge,Vector3(0,1.02,0),.56,.68,.25,Color("#283e50"))
	g.RegionArt.gem(g,forge,Vector3(0,1.42,0),.26,.60,LIGHT)
	g.ring(g.world,Sim.WORKSHOP+Vector3(0,.11,0),Sim.USE_REACH,Color("#adbd85"))
	g.floating(forge,Vector3(0,2.65,0),"Conduit forge",GOLD).pixel_size=.0052
	GearArt.display(g,forge)
	# Each gate routes to an independently simulated destination.
	var gate:Node3D=g.node(g.world,Sim.TRIAL_GATE)
	g.ring(gate,Vector3(0,.13,0),Sim.GATE_REACH,LIGHT)
	g.box(gate,Vector3(0,.13,-1.5),Vector3(7,.26,3.4),STONE)
	for side in [-1,1]:
		g.cylinder(gate,Vector3(side*3.25,2.6,-2),.62,.92,5.2,STONE)
		g.RegionArt.gem(g,gate,Vector3(side*3.25,5.65,-2),.48,1.05,GOLD)
	g.box(gate,Vector3(0,5.25,-2),Vector3(7.4,.65,.9),BRASS)
	g.box(gate,Vector3(0,4.8,-1.95),Vector3(5.6,.16,.23),LIGHT,true)
	var arch:=Vista.iris(g,gate,Vector3(0,2.49,-1.99),2.18,Color("#be97ff"))
	for side in [-1,1]: Vista.pennant(g,gate,Vector3(side*3.2,5.3,-.91),Color("#573c79"))
	var trial_label:Label3D=g.floating(gate,Vector3(0,6.3,-2),"Convergence gate",GOLD)
	trial_label.pixel_size=.0056
	var trial_ready:Node3D=g.node(gate,Vector3.ZERO)
	var trial_busy:Node3D=g.node(gate,Vector3.ZERO)
	# Original waiting/busy indicator pylons: show server occupancy, not a
	# decorative fake portal. The trial cannot be joined while occupied.
	for side in [-1,1]:
		g.RegionArt.gem(g,trial_ready,Vector3(side*2.2,4.1,-1.9),.23,.75,LIGHT)
		g.RegionArt.gem(g,trial_busy,Vector3(side*2.2,4.1,-1.9),.23,.75,Color("#df7d83"))
	trial_busy.hide()
	# A separately marked portal leads to the open-field expedition.
	var wild:Node3D=g.node(g.world,Sim.WILDS_GATE)
	var amber:=Color("#e1a16d")
	g.ring(wild,Vector3(0,.13,0),Sim.GATE_REACH,amber)
	g.box(wild,Vector3(0,.13,-1.7),Vector3(6.1,.26,3.1),STONE)
	for side in [-1,1]:
		var ob:Node3D=g.node(wild,Vector3(side*2.45,0,-2.0))
		g.cylinder(ob,Vector3(0,2.0,0),.38,.78,4.0,STONE)
		g.RegionArt.gem(g,ob,Vector3(0,4.1,0),.48,1.25,amber)
	g.box(wild,Vector3(0,3.65,-2),Vector3(5.7,.42,.66),BRASS)
	g.ring(wild,Vector3(0,.20,-1.5),1.7,amber)
	var ash_portal:=Vista.iris(g,wild,Vector3(0,1.91,-1.84),1.53,amber)
	var wild_label:Label3D=g.floating(wild,Vector3(0,5.1,-2.0),"Ashglass Verge",amber)
	wild_label.pixel_size=.0057
	var wild_open:Node3D=g.node(wild,Vector3.ZERO)
	var wild_closed:Node3D=g.node(wild,Vector3.ZERO)
	for side in [-1,1]:
		g.RegionArt.gem(g,wild_open,Vector3(side*1.55,2.9,-1.9),.19,.63,LIGHT)
		g.RegionArt.gem(g,wild_closed,Vector3(side*1.55,2.9,-1.9),.19,.63,Color("#df7d83"))
	wild_closed.hide()
	# Wayfinding stones form two clearly differentiated approaches.
	for i in range(5):
		var path_pos:=Vector3(-10.8,.05,-2.0-i*1.9)
		g.box(g.world,path_pos,Vector3(.85,.08,.36),amber,true)
		g.box(g.world,Vector3(0,.055,-2.0-i*1.9),Vector3(.85,.08,.36),LIGHT,true)
	# The jade gate leads to the independent forest public-event zone.
	var frontier:Node3D=g.node(g.world,Sim.Frontier.GATE)
	var jade:=Color("#9fe0a0")
	g.ring(frontier,Vector3(0,.13,0),Sim.Frontier.GATE_REACH,jade)
	for side in [-1,1]:
		g.cylinder(frontier,Vector3(side*1.9,1.9,-1.25),.27,.60,3.8,STONE)
		g.RegionArt.gem(g,frontier,Vector3(side*1.9,4.17,-1.25),.32,.90,jade)
	g.box(frontier,Vector3(0,3.65,-1.25),Vector3(4.5,.43,.58),BRASS)
	g.ring(frontier,Vector3(0,.16,-.8),1.45,jade)
	var forest_portal:=Vista.iris(g,frontier,Vector3(0,1.83,-1.24),1.44,jade)
	var frontier_label:Label3D=g.floating(frontier,Vector3(0,4.9,-1.1),"Heartwood Frontier",jade)
	frontier_label.pixel_size=.0054
	var cistern:Node3D=g.node(g.world,Sim.Reservoir.GATE)
	g.ring(cistern,Vector3(0,.13,0),Sim.Reservoir.GATE_REACH,Sim.Reservoir.COLOR)
	for side in [-1,1]:
		g.cylinder(cistern,Vector3(side*1.65,1.85,-1.4),.38,.70,3.7,BRASS)
		g.RegionArt.gem(g,cistern,Vector3(side*1.65,4.1,-1.4),.34,.82,Sim.Reservoir.COLOR)
	g.box(cistern,Vector3(0,3.6,-1.4),Vector3(4.2,.48,.7),STONE)
	var tide_portal:=Vista.iris(g,cistern,Vector3(0,1.88,-1.32),1.35,Sim.Reservoir.COLOR)
	var reservoir_label:Label3D=g.floating(cistern,Vector3(0,4.85,-1.4),"Tideglass Reservoir",Sim.Reservoir.COLOR)
	reservoir_label.pixel_size=.0054
	var deposits:Array=[]
	for i in range(Sim.LUMEN_NODES.size()):
		var n:Node3D=g.node(g.world,Sim.LUMEN_NODES[i])
		g.cylinder(n,Vector3(0,.11,0),1.10,1.30,.22,Color("#526561"))
		g.ring(n,Vector3(0,.11,0),1.29,Color("#91a890"))
		preload("res://field_craft.gd").new().grove(n,873+i,LIGHT,1.25)
		var crystals:Node3D=g.node(n,Vector3.ZERO)
		for j in range(3):
			var angle:=TAU*j/3+i*.5
			g.RegionArt.gem(g,crystals,Vector3(cos(angle)*.47,.60+(j%2)*.18,sin(angle)*.47),.28,.93+(j%2)*.32,LIGHT)
		var label:Label3D=g.floating(n,Vector3(0,2.25,0),"Lumenstone "+str(i+1),LIGHT)
		label.pixel_size=.005
		deposits.append({"root":n,"crystals":crystals,"label":label})
	return {"loot":{},"provisions":{},"herbs":{},"local_veins":{},"field_deposits":field_deposits,"camps":camps,"landmarks":landmarks,"relays":relays,"dispatches":dispatches,"champions":champions,"hearth_posts":posts,"covers":covers,"story":StoryArt.new(),"dial":DialArt.create(g,Reach.height_at),"portals":[arch,ash_portal,forest_portal,tide_portal],"artisan":artisan,"reservoir_label":reservoir_label,"frontier_label":frontier_label,"atlas":AtlasArt.cartographer(g),"deposits":deposits,"steward":steward,"steward_label":steward_label,"wild_gate":wild,"trial_label":trial_label,"wild_label":wild_label,"trial_ready":trial_ready,"trial_busy":trial_busy,"wild_open":wild_open,"wild_closed":wild_closed}

static func update(g:Node,art:Dictionary,frame:Dictionary,who:int,sampler:=Callable()):
	if not sampler.is_valid(): sampler=Reach.height_at
	if art.is_empty() or frame.get("phase","")!="outpost": return
	art.story.update(g,frame,who)
	var counts:Array=frame.world_counts
	var open:Array=[counts[2]==0,frame.field_open and counts[1]<Sim.MAX_PLAYERS,counts[3]<Sim.MAX_PLAYERS,Sim.Reservoir.admitted(frame.reservoir_state) and counts[4]<Sim.MAX_PLAYERS]
	for i in range(4):
		art.portals[i].visible=open[i] and not frame.hub_fault
		art.portals[i].rotation.z=g.clock*(.17+.025*i)
	art.trial_ready.visible=counts[2]==0
	art.trial_busy.visible=counts[2]>0
	art.wild_open.visible=frame.field_open and counts[1]<Sim.MAX_PLAYERS
	art.wild_closed.visible=not art.wild_open.visible
	art.trial_label.text="Convergence • ready" if counts[2]==0 else "Convergence • %d/4 inside"%counts[2]
	art.trial_label.modulate=GOLD if counts[2]==0 else Color("#df9a9a")
	art.reservoir_label.text="Tideglass • full 4/4" if counts[4]>=Sim.MAX_PLAYERS else "Tideglass • %d/4"%counts[4] if Sim.Reservoir.admitted(frame.reservoir_state) else "Tideglass • sealed"
	art.frontier_label.text="Heartwood • full 4/4" if counts[3]>=Sim.MAX_PLAYERS else "Heartwood • %d/4"%counts[3]
	art.wild_label.text="Ashglass • full 4/4" if counts[1]>=Sim.MAX_PLAYERS else "Ashglass • %d/4"%counts[1] if frame.field_open else "Ashglass • resolving"
	art.reservoir_label.modulate=Color("#df9a9a") if counts[4]>=Sim.MAX_PLAYERS else Color("#6ed9ef")
	art.frontier_label.modulate=Color("#df9a9a") if counts[3]>=Sim.MAX_PLAYERS else Color("#9fe0a0")
	if frame.players.has(who):
		var labels:=[art.trial_label,art.wild_label,art.frontier_label,art.reservoir_label]
		for i in range(4):
			var z:int=[2,1,3,4][i]
			if not Sim.discovered(frame.players[who],z):
				art.portals[i].hide()
				labels[i].text=Sim.PASS_NAMES[z].get_slice(" ",0)+" • explore "+Sim.DIRECTIONS[z]
				labels[i].modulate=GOLD
	var field_mask:int=frame.get("field_mask",-1)
	var owner:Dictionary=frame.players.get(who,{})
	var needs_ore:=not owner.is_empty() and Sim.FieldJobs.harvestable(owner)
	Sim.FieldJobs.update(art.get("field_deposits",[]),field_mask if needs_ore else -1)
	var local:Dictionary=art.get("local_veins",{})
	var nearby:Dictionary=frame.get("near_veins",{}) if needs_ore else {}
	for cell in local.keys():
		if not nearby.has(cell):
			local[cell].root.queue_free()
			local.erase(cell)
	for cell in nearby:
		if not local.has(cell): local[cell]=Sim.FieldJobs.deposit(g,Sim.Veins.point(cell),sampler,cell.x+cell.y)
		var entry:Dictionary=local[cell]
		entry.root.show()
		entry.crystals.visible=not nearby[cell]
		entry.label.text="Vein reforming" if nearby[cell] else "Lumenstone vein"

	var loot_art:Dictionary=art.loot
	var loot_view:Dictionary=frame.get("near_loot",{})
	for id in loot_art.keys():
		if not loot_view.has(id):
			loot_art[id].root.queue_free()
			loot_art.erase(id)
	for id in loot_view:
		if not loot_art.has(id): loot_art[id]=Sim.Loot.create(g,loot_view[id].p,sampler,loot_view[id].get("kind",Sim.Loot.RESIN))
		loot_art[id].label.visible=not owner.is_empty() and owner.p.distance_to(loot_view[id].p)<10.
	# Only the current authority's nearby site state may render harvestable
	# provisions. Old servers keep their original scenic landmark art.
	var provisions:Dictionary=art.provisions
	var sites:Dictionary=frame.get("near_landmarks",{})
	for i in provisions.keys():
		if not sites.has(i) or sites[i]:
			provisions[i].root.queue_free()
			provisions.erase(i)
	for i in sites:
		if sites[i]: continue
		if not provisions.has(i):
			provisions[i]=Sim.Loot.create(g,Sim.Landmarks.POINTS[i],sampler,Sim.Landmarks.KINDS[i],Sim.Landmarks.PROVISIONS[i])
		provisions[i].label.visible=not owner.is_empty() and owner.p.distance_to(Sim.Landmarks.POINTS[i])<12.
	var herbs:Dictionary=art.herbs
	var herb_view:Dictionary=frame.get("near_herbs",{})
	for c in herbs.keys():
		if not herb_view.has(c):
			herbs[c].root.queue_free()
			herbs.erase(c)
	for c in herb_view:
		if not herbs.has(c): herbs[c]=Sim.Herbs.create(g,c,sampler)
		var entry:Dictionary=herbs[c]
		entry.plant.visible=not herb_view[c]
		entry.label.visible=not owner.is_empty() and owner.p.distance_to(Sim.Herbs.point(c))<8.
		entry.label.text="Gathered • grows back" if herb_view[c] else Sim.Supplies.NAMES[Sim.Herbs.kind(c)]
	if field_mask>=0 and not owner.is_empty():
		for i in range(art.camps.size()):
			var label=art.camps[i].find_child("TrailKeeperLabel",true,false)
			if is_instance_valid(label): label.text=Sim.Camps.KEEPERS[i]+" • "+("✓ Deliver seal" if owner.seal==1 else "Commission" if owner.commission_active else "! Commission")
	var timers:Array=frame.node_cd
	for i in range(art.deposits.size()):
		var entry:Dictionary=art.deposits[i]
		entry.root.visible=needs_ore
		entry.crystals.visible=needs_ore and timers[i]<=.01
		entry.label.visible=needs_ore and owner.p.distance_to(Sim.LUMEN_NODES[i])<6.5
		entry.label.text="Lumenstone "+str(i+1) if timers[i]<=.01 else "Reforming • "+str(ceili(timers[i]))+"s"
		entry.label.modulate=LIGHT if timers[i]<=.01 else Color("#a3aeb4")
	var me:Dictionary=frame.players.get(who,{})
	if not me.is_empty():
		DialArt.update(art.dial,me,g.clock)
		RayArt.update(g,art,me.p,frame.get("ray",0),sampler)
		AtlasArt.update_hub(g,art.atlas,me.atlas)
		g.animate_actor(art.steward,false,false)
		g.animate_actor(art.artisan,false,false)
		art.steward_label.text="Steward Ilyra • "+("✓" if me.seal==1 else "!" if not me.commission_active else "Commission")
