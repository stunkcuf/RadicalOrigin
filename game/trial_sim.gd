extends RefCounted
## Server-only simulation. Clients submit bounded movement intent and named actions,
## never transforms, damage, rewards or health. Independent of the offline campaign.
const RayEvent=preload("res://sky_ray.gd")
var ray:=RayEvent.new()
const Dial=preload("res://sundial.gd")
const Combat=preload("res://enemy_combat.gd")
const Atlas=preload("res://realm_atlas.gd")
const Gear=preload("res://realm_gear.gd")
const Reservoir=preload("res://realm_reservoir.gd")
const Frontier=preload("res://realm_frontier.gd")
const STYLES=["Warrior","Mage","Rogue","Cleric"]
const Recall=preload("res://realm_recall.gd")
const Progress=preload("res://realm_progression.gd")
const Target=preload("res://realm_target.gd")
const Revive=preload("res://realm_revive.gd")
const Report=preload("res://realm_combat_report.gd")
const Kit=preload("res://realm_combat_kit.gd")
const Armor=preload("res://realm_armor.gd")
const Choices=preload("res://realm_weapon_choice.gd")
const Weapon=preload("res://realm_weapon.gd")
const ACTIONS=[1,2,3,4,5,Kit.ALTERNATE] # strike, signature, class sustain, dodge, interact
const Armguard=preload("res://realm_armguard.gd")
const Counter=preload("res://realm_counter.gd")
const Loadouts=preload("res://realm_loadout_sets.gd")
const Resonance=preload("res://realm_resonance.gd")
const TICK=.05
const PURSUIT_MISS=.75
const PURSUIT_HIT=.30
const HUNT_SUPPORT_BUILD=3054
const HUNT_SUPPORT_TICKS=160 # Eight seconds from a real enemy hit.
const HUNT_SUPPORT_MIN=5. # Actual wound HP restored, not nominal spell power.
const PILLARS=[Vector3(-12,0,-8),Vector3(12,0,-8),Vector3(-12,0,8),Vector3(12,0,8)]
const PILLAR_RADIUS=1.04
const BEACON=Vector3(0,0,13)
const MAX_PLAYERS=4 # combat zone / private trial cap
const REALM_CAPACITY=8 # total simultaneous dedicated realm residents
const HUB_ZONE=0
const FIELD_ZONE=1
const TRIAL_ZONE=2
const FRONTIER_ZONE=3
const RESERVOIR_ZONE=4
# Numbered, non-overlapping floor stations. Their positions are shared by
# simulation, presentation and bot QA, never claimed by a client RPC.
const RELAYS=[Vector3(-6,0,1),Vector3(6,0,1),Vector3(0,0,-5)]
const RELAY_RADIUS=2.1
const LINK_TIME=3.0
const RELAY_PHASES=["alignment","shield"]
# Shared dedicated-realm waystation. All interacting positions are fixed on
# the server, and movement uses the same bounded collision as the arena.
# Windreach surrounds the original plaza. Coordinates are shared with the
# client mesh and atlas. Combat and movement stay authoritative on the XZ plane.
# Windreach uses world coordinates, Ashglass keeps local battle coordinates.
# One shared datum places its open south rim in the coastal terrain.
const Story=preload("res://realm_story.gd")
var story_spawns:=Story.new()
const Land=preload("res://eldryth_land.gd")
const REACH=Land.EXTENT
const CENTER=Land.CENTER
const VERGE=Vector3(-144,0,-14)
const MOUTH=3.1
const LIP=19.0
const COAST_X=-88.0
const HUNTS=[Vector3(-55,0,-24),Vector3(50,0,-45),Vector3(6,0,55)]
const HUNT_NAMES=["Sunfall Grove","Glassfrost Vale","Cinder Crown"]
const HUNT_COLORS=[Color("#ffc264"),Color("#8deaff"),Color("#ff937b")]
const PASSES=[Vector3.ZERO,VERGE+Vector3(0,0,22),Vector3(0,0,-77),Vector3(0,0,78),Vector3(85,0,3)]
const PORTALS=[Vector3.ZERO,Atlas.ENTRY,Vector3(0,0,-14),Frontier.GATE,Reservoir.GATE]
const DIRECTIONS=["","west","north","south","east"]
const PASS_NAMES=["","Ashglass Verge","Convergence Trial","Heartwood Frontier","Tideglass Reservoir"]
const WILD_HEALTH=[122.,148.,184.]
const HUNT_REST=1200
const WildEncounters=preload("res://wild_encounters.gd")
const Champions=preload("res://realm_champions.gd")
const ChampionLink=preload("res://realm_champion_link.gd")
const Ecology=preload("res://wilderness_ecology.gd")
const Camps=preload("res://frontier_camps.gd")
const FieldJobs=preload("res://trail_commissions.gd")
const Veins=preload("res://wilderness_veins.gd")
const Supplies=preload("res://realm_supplies.gd")
const Herbs=preload("res://wilderness_supplies.gd")
const Loot=preload("res://realm_loot.gd")
const Landmarks=preload("res://wilderness_landmarks.gd")
var landmark_return:Dictionary={}
const Relays=preload("res://trail_relays.gd")
const Dispatch=preload("res://trail_dispatches.gd")
var relay_states:Dictionary={}
var personal_loot:Dictionary={}
# Expiring private node claims, scoped to the authenticated hero, not peer.
var herb_return:Dictionary={}
# Expiring, server-only commission claims. Scope is the authenticated
# hero digest (not peer ID) on real managed realms, so reconnects cannot
# reset a node claim. Outer commission deposits and herbs use the same scope.
var commission_return:Dictionary={}
# Completed courier claims survive authenticated socket changes, including
# departure from the basin. Like other node claims they are runtime-only.
var dispatch_return:Dictionary={}
const CAMP_COMMISSION_BASE=4
var hunt_return:Array[int]=[]
var wildlife_return:Dictionary={}
var vein_return:Dictionary={}
const STEWARD=Vector3(-8,0,11)
const WORKSHOP=Vector3(8,0,11)
const TRIAL_GATE=Vector3(0,0,-14)
const WILDS_GATE=Atlas.ENTRY
const WILD_SITES=[Vector3(-8,0,3),Vector3(8,0,-3),Vector3(0,0,-13)]
const WILD_HOMES=[Vector3(-8,0,6),Vector3(8,0,-6),Vector3(0,0,-10)]
const WILD_NAMES=["Briar signal","Ash signal","Obsidian signal"]
const WILD_PHASES=["wilds","wilds_victory","wilds_defeat"]
const RESULT_PHASES=["victory","defeat","wilds_victory","wilds_defeat"]
const WILD_CAMP=Atlas.RETURN_POINT
const WILD_RETREAT_REACH=4.5
const WILD_AGGRO=9.0
const WILD_LEASH=12.0
const MAX_EXPEDITIONS=999999
const LUMEN_NODES=[Vector3(-7,0,2),Vector3(7,0,2),Vector3(-5,0,-6),Vector3(5,0,-6)]
const NODE_REGEN=5.0
const USE_REACH=2.7
const GATE_REACH=4.5
const MAX_COMMISSIONS=999999
var players:Dictionary={}
var capacity:=MAX_PLAYERS # only the dedicated hub raises this
var leader_id:=0
var realm:=false
var award_state:=0 # 0: none, 1: durable clear, 2: write failed
var run_number:=0
var foes:Dictionary={}
var phase:="lobby"
var wave:=0
var countdown:=0.0
var tick:=0
var next_enemy:=1
var rejected:=0
var link_required:=0
var link_mask:=0
var link_progress:=0.0
var alignments:=0
var node_cd:Array[float]=[0.0,0.0,0.0,0.0]
var realm_transact:Callable
var hub_fault:=false
var wild_defeated:=0
var wild_attuned:=0
# Set only by the dedicated world router. Listen-host mode keeps its existing flow.
var managed:=false
var realm_travel:Callable
var realm_recall:Callable

func _init():
	hunt_return.resize(HUNTS.size()+WildEncounters.HOMES.size()+WildEncounters.PATROL_HOMES.size()+Champions.HOMES.size())
	hunt_return.fill(0)

static func clean_name(value:String)->String:
	var result:=""
	for character in value.left(24):
		if character in "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789 -_": result+=character
	result=result.strip_edges()
	return result if not result.is_empty() else "Reincarnate"

static func arrival_position(slot:int)->Vector3:
	# Four-column plaza, two rows for the expanded hub; first four remain
	# exactly the legacy trial positions.
	return Vector3(-4.5+float(slot%MAX_PLAYERS)*3.0,0,13.0+floorf(float(slot)/float(MAX_PLAYERS))*2.8)

func add_player(id:int,name:String,people:int,style:int)->bool:
	if id<=0 or players.has(id) or players.size()>=capacity or phase not in ["lobby","victory","defeat","outpost"]: return false
	if people<0 or people>=5 or style<0 or style>=STYLES.size(): return false
	var slot:=0
	var used:Array=[]
	for p in players.values(): used.append(p.slot)
	while slot in used: slot+=1
	var max_hp:=base_hp(style)
	if leader_id==0: leader_id=id
	players[id]={"weapon_choice":Choices.EMPTY.duplicate(),"armor":Armor.EMPTY.duplicate(),"advancement":Progress.EMPTY.duplicate(),"supplies":Supplies.EMPTY.duplicate(),"story":Story.EMPTY.duplicate(),"id":id,"name":clean_name(name),"people":people,"style":style,"slot":slot,"ready":id==leader_id,"clears":0,"ore":0,"seal":0,"commission_active":false,"commissions":0,"expeditions":0,"atlas":0,"heartwood":0,"tidal":0,"routes":0,"glass":0,"aether":0,"relics":0,"relic":0,"hub_cd":0.0,"travel_lock":0.0,"recall_combat":0.0,"recall_request":0.0,"trial_opted":false,"field_contrib":false,
		"p":arrival_position(slot),"yaw":0.0,"hp":max_hp,"max_hp":max_hp,
		"move":Vector2.ZERO,"last_input":0,"last_action":0,"last_input_tick":tick,"queued":[],
		"basic":0.0,"power":0.0,"heal":0.0,"dodge":0.0,"invuln":0.0,"action":0,"action_id":0,"hits":0,"revives":0,"fx":Vector3.ZERO}
	return true

# A transfer keeps the exact same authoritative player dictionary (including
# input sequences, progression and identity), but never its old transforms.
func receive_player(p:Dictionary):
	Dispatch.cancel(p)
	var used:Array=[]
	for member in players.values(): used.append(member.slot)
	var slot:=0
	while slot in used: slot+=1
	var id:int=p.id
	if leader_id==0: leader_id=id
	p.slot=slot
	p.ready=id==leader_id
	p.trial_opted=false
	p.field_contrib=false
	p.travel_lock=1.0
	p.p=arrival_position(slot)
	p.yaw=0.0
	p.hp=p.max_hp
	p.erase("hunt_wound")
	p.erase("champion_link_receipt")
	p.move=Vector2.ZERO
	p.queued=[]
	p.combat_receipts=[]
	Counter.clear(p)
	p.combat_rejected={}
	p.last_input_tick=tick
	p.action=0
	p.fx=p.p
	p.hits=0
	p.revives=0
	for key in ["basic","power","heal","dodge","invuln","hub_cd"]: p[key]=0.0
	players[id]=p

static func zone_for_phase(value:String)->int:
	return HUB_ZONE if value=="outpost" else FIELD_ZONE if value in WILD_PHASES else FRONTIER_ZONE if value=="frontier" else RESERVOIR_ZONE if value=="reservoir" else TRIAL_ZONE

func remove_player(id:int):
	# Unauthenticated local callers keep the original peer-bound cleanup.
	# Authenticated heroes retain unclaimed salvage until its original expiry.
	personal_loot.erase(id)
	players.erase(id)
	ray.helpers.erase(id)
	if phase=="outpost":
		for e in foes.values():
			e.contributors.erase(id)
			ChampionLink.depart(e,id)
	if id==leader_id:
		leader_id=0
		if not players.is_empty():
			var order:=players.values()
			order.sort_custom(func(a,b):return a.slot<b.slot)
			leader_id=order[0].id
			players[leader_id].ready=true
	if players.is_empty():
		foes.clear()
		phase="outpost" if realm else "lobby"
		wave=0
		countdown=0.0
		clear_links()
		award_state=0
		wild_defeated=0
		wild_attuned=0

static func base_hp(style:int)->float:
	return [150.0,110.0,120.0,130.0][clampi(style,0,3)]

static func sustain_name(style:int)->String:
	return ["Brace","Phase Ward","Feint","Restoring Light"][clampi(style,0,3)]

static func sustain_window(style:int,heartwood:int,relic:int)->float:
	var base:float=[1.25,.85,.55,0.0][clampi(style,0,3)]
	if style==3: return 0.0
	return base+float(Frontier.recovery_bonus(heartwood)+Gear.recovery(relic))*.01

static func sustain_heal(style:int,heartwood:int,relic:int)->int:
	return 40+Frontier.recovery_bonus(heartwood)+Gear.recovery(relic) if style==3 else 0

static func ward_bonus(commissions:int)->int:
	return mini(3,maxi(0,commissions))*6

static func sigil_bonus(expeditions:int)->int:
	return mini(3,maxi(0,expeditions))*4

static func at_gate(pos:Vector3)->bool:
	return pos.distance_to(TRIAL_GATE)<=GATE_REACH or pos.distance_to(WILDS_GATE)<=GATE_REACH

static func discovered(p:Dictionary,z:int)->bool:
	return z in [1,2,3,4] and (p.routes&(1<<(z-1)))!=0

static func entrance(p:Dictionary,z:int)->bool:
	if z not in [1,2,3,4] or p.hp<=0 or not discovered(p,z): return false
	var radius:float=[0,GATE_REACH,GATE_REACH,Frontier.GATE_REACH,Reservoir.GATE_REACH][z]
	return p.p.distance_to(PASSES[z])<=4.5 or p.p.distance_to(PORTALS[z])<=radius

func survey(p:Dictionary):
	if hub_fault or not realm_transact.is_valid(): return
	for z in range(1,5):
		if discovered(p,z) or p.p.distance_to(PASSES[z])>6: continue
		var profile:Dictionary=realm_transact.call(p.id,"pass_"+str(z))
		if not profile.is_empty(): p.routes=profile.routes

static func hub_context(pos:Vector3)->Dictionary:
	if pos.distance_to(Reservoir.GATE)<=Reservoir.GATE_REACH: return {"kind":"reservoir_gate","p":Reservoir.GATE}
	if pos.distance_to(Frontier.GATE)<=Frontier.GATE_REACH: return {"kind":"frontier_gate","p":Frontier.GATE}
	if pos.distance_to(WILDS_GATE)<=GATE_REACH: return {"kind":"wild_gate","p":WILDS_GATE}
	if pos.distance_to(TRIAL_GATE)<=GATE_REACH: return {"kind":"gate","p":TRIAL_GATE}
	if pos.distance_to(Atlas.CARTOGRAPHER)<=Atlas.REACH: return {"kind":"atlas","p":Atlas.CARTOGRAPHER}
	if pos.distance_to(STEWARD)<=USE_REACH: return {"kind":"steward","p":STEWARD}
	if pos.distance_to(WORKSHOP)<=USE_REACH: return {"kind":"workshop","p":WORKSHOP}
	for i in range(LUMEN_NODES.size()):
		if pos.distance_to(LUMEN_NODES[i])<=USE_REACH: return {"kind":"ore","p":LUMEN_NODES[i],"index":i}
	return {}

func story_commit(p:Dictionary,op:String):
	if hub_fault or not realm_transact.is_valid() or op.is_empty(): return
	var next:Dictionary=realm_transact.call(p.id,op)
	if next.is_empty(): return
	p.story=next.story.duplicate()
	p.advancement=next.get("advancement",p.advancement).duplicate()
	p.aether=next.aether

func apply_profile(p:Dictionary,profile:Dictionary,restore_hp:=true):
	var missing:float=maxf(0.,p.max_hp-p.hp)
	p.weapon_choice=profile.get("weapon_choice",Choices.EMPTY).duplicate()
	p.armor=profile.get("armor",Armor.EMPTY).duplicate()
	p.advancement=profile.get("advancement",Progress.EMPTY).duplicate()
	p.story=profile.get("story",Story.EMPTY).duplicate()
	p.supplies=profile.get("supplies",Supplies.EMPTY).duplicate()
	for key in ["clears","ore","seal","commission_active","commissions","expeditions","atlas","heartwood","tidal","routes","glass","aether","relics","relic"]: p[key]=profile[key]
	p.max_hp=base_hp(p.style)+ward_bonus(p.commissions)+Gear.health(p.relic)
	if phase=="outpost":
		if restore_hp:
			p.hp=p.max_hp
			p.erase("hunt_wound")
		else:
			p.hp=clampf(p.max_hp-missing,1.,p.max_hp)

func commission_scope(p:Dictionary)->String:
	return str(p.get("commission_owner","peer:"+str(p.id)))

func node_claims(p:Dictionary,claims:Dictionary)->Dictionary:
	return claims.get(commission_scope(p),{})

func node_wait(p:Dictionary,claims:Dictionary,index:Variant)->int:
	return maxi(0,int(node_claims(p,claims).get(index,0))-tick)

func reserve_node(p:Dictionary,claims:Dictionary,index:Variant,duration:int):
	var key:=commission_scope(p)
	if not claims.has(key): claims[key]={}
	claims[key][index]=tick+duration

func trim_node_claims(claims:Dictionary):
	for key in claims.keys():
		var owned:Dictionary=claims[key]
		for index in owned.keys():
			if int(owned[index])<=tick: owned.erase(index)
		if owned.is_empty(): claims.erase(key)

func commission_wait(p:Dictionary,index:int)->int:
	return node_wait(p,commission_return,index)

func reserve_commission(p:Dictionary,index:int,duration:int):
	reserve_node(p,commission_return,index,duration)

func trim_commissions():
	trim_node_claims(commission_return)
	trim_node_claims(herb_return)
	trim_node_claims(vein_return)
	trim_node_claims(dispatch_return)

func node_timers(p:Dictionary)->Array[float]:
	if not managed: return node_cd.duplicate()
	var timers:Array[float]=[]
	for i in range(LUMEN_NODES.size()): timers.append(commission_wait(p,i)*TICK)
	return timers

func hub_use(p:Dictionary):
	if not realm or hub_fault or p.hub_cd>0 or p.hp<=0: return
	var context:=hub_context(p.p)
	if context.is_empty(): return
	p.hub_cd=.30
	if context.kind=="reservoir_gate":
		if managed: realm_travel.call(p.id,RESERVOIR_ZONE)
		return
	if context.kind=="frontier_gate":
		if managed: realm_travel.call(p.id,FRONTIER_ZONE)
		return
	if context.kind in ["gate","wild_gate"]:
		if managed:
			realm_travel.call(p.id,FIELD_ZONE if context.kind=="wild_gate" else TRIAL_ZONE)
			return
		if p.id==leader_id:
			if party_ready(context.p) and award_state!=2:
				if context.kind=="wild_gate": start_wilds()
				else: reset_trial()
		else: p.ready=not p.ready
		return
	var operation:=""
	match context.kind:
		"atlas": operation=Atlas.hub_operation(p.atlas,p.p)
		"steward":
			if not p.commission_active: operation="accept"
			elif p.seal==1: operation="deliver"
		"workshop":
			if p.commission_active and p.ore==3 and p.seal==0: operation="craft"
		"ore":
			if p.commission_active and p.ore<3 and p.seal==0 and (commission_wait(p,context.index)==0 if managed else node_cd[context.index]<=0): operation="harvest"
	if operation.is_empty() or not realm_transact.is_valid(): return
	# Only the server chooses the operation and writes the profile. Commit
	# before updating visible inventory or recording a personal claim.
	var profile:Dictionary=realm_transact.call(p.id,operation)
	if profile.is_empty(): return
	apply_profile(p,profile,false)
	if operation=="harvest":
		if managed: reserve_commission(p,context.index,roundi(NODE_REGEN/TICK))
		else: node_cd[context.index]=NODE_REGEN
		face_harvest(p,context.p)
	p.action=5
	p.fx=context.p
	p.action_id+=1

func face_harvest(p:Dictionary,at:Vector3):
	var delta:Vector3=at-p.p
	if delta.length_squared()>.05: p.yaw=atan2(-delta.x,-delta.z)
	p.move=Vector2.ZERO

func field_mask(p:Dictionary={})->int:
	var mask:=0
	if p.is_empty(): return mask
	for i in range(FieldJobs.COUNT):
		if commission_wait(p,CAMP_COMMISSION_BASE+i)>0: mask|=1<<i
	return mask

func field_use(p:Dictionary)->bool:
	if not managed or not realm or phase!="outpost" or hub_fault or not realm_transact.is_valid() or p.hp<=0 or p.travel_lock>0: return false
	var keeper:=Camps.keeper(p.p)
	var vein:=FieldJobs.at(p.p)
	var forge:=Camps.forge(p.p)
	var local_vein:Variant=null
	var op:=""
	var at:Vector3=p.p
	if keeper>=0:
		at=Camps.POINTS[keeper]+Camps.KEEPER_OFFSET
		if not p.commission_active: op="accept"
		elif p.seal==1: op="deliver"
	elif vein>=0:
		at=FieldJobs.point(vein)
		if FieldJobs.harvestable(p) and commission_wait(p,CAMP_COMMISSION_BASE+vein)==0: op="harvest"
	elif forge>=0 and FieldJobs.craftable(p):
		at=Camps.POINTS[forge]+Camps.FORGE_OFFSET
		op="craft"
	else:
		local_vein=Veins.at(p.p)
		if local_vein==null or not FieldJobs.harvestable(p): return false
		at=Veins.point(local_vein)
		if node_wait(p,vein_return,local_vein)==0: op="harvest"
	if op.is_empty() or p.hub_cd>0: return true
	var result:Dictionary=realm_transact.call(p.id,op)
	if result.is_empty(): return true
	apply_profile(p,result,false)
	if op=="harvest":
		if local_vein!=null: reserve_node(p,vein_return,local_vein,Veins.REST)
		else: reserve_commission(p,CAMP_COMMISSION_BASE+vein,FieldJobs.COOLDOWN)
		face_harvest(p,at)
	p.hub_cd=.30
	p.action=5
	p.fx=at
	p.action_id+=1
	return true

# Only admission installs commission_owner, a server-side ledger hash.
# No client-supplied name, peer number, or packet can select another stash.
func loot_owner(p:Dictionary)->Variant:
	return p.get("commission_owner",p.id)

func loot_cache(p:Dictionary)->Dictionary:
	return personal_loot.get(loot_owner(p),{})

func forget_loot(owner:String):
	# Successful permanent character deletion must revoke the old hero's
	# transient rewards even when the same invitation creates a new hero.
	personal_loot.erase(owner)
	Relays.revoke(relay_states,owner,tick)

func loot_use(p:Dictionary)->bool:
	if not managed or not realm or phase!="outpost" or hub_fault or not realm_transact.is_valid() or p.hp<=0 or p.travel_lock>0: return false
	var cache:Dictionary=loot_cache(p)
	Loot.prune(cache,tick)
	var drop:=Loot.nearest(p.p,cache)
	if drop==0: return false
	var kind:int=cache[drop].get("kind",Loot.RESIN)
	if p.hub_cd>0 or p.supplies[kind]>=Supplies.LIMITS[kind]: return true
	# Reuse v11's existing material award; the operation is selected only
	# after server-side ownership/range/expiry checks. Remove only on commit.
	var result:Dictionary=realm_transact.call(p.id,Loot.OPERATIONS[kind])
	if result.is_empty(): return true
	var at:Vector3=cache[drop].p
	cache.erase(drop)
	p.supplies=result.supplies.duplicate()
	face_harvest(p,at)
	p.hub_cd=.6
	p.action=5
	p.fx=at
	p.action_id+=1
	return true

func landmark_use(p:Dictionary)->bool:
	if not managed or not realm or phase!="outpost" or hub_fault or not realm_transact.is_valid() or p.hp<=0 or p.travel_lock>0: return false
	var site:=Landmarks.nearby(p.p,Landmarks.REACH)
	if site<0: return false
	var kind:int=Landmarks.KINDS[site]
	if p.hub_cd>0 or int(landmark_return.get(site,0))>tick or p.supplies[kind]>=Supplies.LIMITS[kind]: return true
	# Shared renewable provisions, no currency/quest credit; only consume on
	# committed durable material award. Site identity is server-derived.
	var result:Dictionary=realm_transact.call(p.id,Loot.OPERATIONS[kind])
	if result.is_empty(): return true
	p.supplies=result.supplies.duplicate()
	landmark_return[site]=tick+Landmarks.REST
	face_harvest(p,Landmarks.POINTS[site])
	p.hub_cd=.6
	p.action=5
	p.fx=Landmarks.POINTS[site]
	p.action_id+=1
	return true

func relay_use(p:Dictionary)->bool:
	if not managed or not realm or phase!="outpost" or hub_fault or not realm_transact.is_valid() or not p.get("relay_view",false) or p.hp<=0 or p.travel_lock>0: return false
	var hit:=Relays.interaction(p.p)
	if hit.x<0: return false
	var state:=Relays.current(relay_states,hit.x,tick)
	if p.hub_cd>0 or state.mask==Relays.RESTING: return true
	if hit.y==Relays.CACHE:
		var kind:int=Relays.KINDS[hit.x]
		if not Relays.can_recover(state,loot_owner(p)) or p.supplies[kind]>=Supplies.LIMITS[kind]: return true
		# Only this contributor’s personal claim is consumed after durable award.
		var result:Dictionary=realm_transact.call(p.id,Loot.OPERATIONS[kind])
		if result.is_empty(): return true
		p.supplies=result.supplies.duplicate()
		Relays.recovered(relay_states,hit.x,tick,loot_owner(p))
	elif not Relays.light(relay_states,hit.x,hit.y,tick,loot_owner(p)): return true
	var at:=Relays.point(hit.x,hit.y)
	face_harvest(p,at)
	p.hub_cd=.6
	p.action=5
	p.fx=at
	p.action_id+=1
	return true

func restore_dispatch_rest(p:Dictionary):
	# A fresh peer gets only the authenticated hero's unexpired receipts.
	# The packet continues using its existing per-player dictionary.
	var owned:Dictionary=node_claims(p,dispatch_return)
	p.dispatch_rest={}
	for route_ in owned:
		if int(owned[route_])>tick: p.dispatch_rest[route_]=owned[route_]

func forget_dispatch(owner:String):
	dispatch_return.erase(owner)

func dispatch_use(p:Dictionary)->bool:
	if not managed or not realm or phase!="outpost" or hub_fault or not realm_transact.is_valid() or not p.get("dispatch_view",false) or p.hp<=0 or p.travel_lock>0:return false
	var hit:=Dispatch.interaction(p.p)
	if hit.x<0:return false
	# Invisible endpoints must not steal a normal E interaction.
	var state:=Dispatch.current(p,tick)
	if hit.y!=Dispatch.START and (state.is_empty() or state.route!=hit.x):return false
	if p.hub_cd>0:return true
	if hit.y==Dispatch.START:
		if node_wait(p,dispatch_return,hit.x)>0 or not Dispatch.accept(p,hit.x,tick):return true
	elif hit.y==Dispatch.CHECKPOINT:
		if not Dispatch.checkpoint(p,hit.x,tick):return true
	else:
		if not Dispatch.ready(p,hit.x,tick) or p.aether>=Gear.MAX_AETHER:return true
		var awarded:Dictionary=realm_transact.call(p.id,"hunt")
		if awarded.is_empty():return true
		p.aether=awarded.aether
		p.advancement=awarded.advancement.duplicate()
		Dispatch.complete(p,hit.x,tick)
		reserve_node(p,dispatch_return,hit.x,Dispatch.REST)
	face_harvest(p,Dispatch.ROUTES[hit.x][hit.y])
	p.hub_cd=.6;p.action=5;p.fx=p.p;p.action_id+=1
	return true

func herb_use(p:Dictionary)->bool:
	if not managed or not realm or phase!="outpost" or hub_fault or not realm_transact.is_valid() or p.hp<=0: return false
	var c:Variant=Herbs.at(p.p)
	if c==null: return false
	if p.hub_cd>0 or p.travel_lock>0 or node_wait(p,herb_return,c)>0 or p.supplies[Herbs.kind(c)]>=Supplies.LIMITS[Herbs.kind(c)]: return true
	var result:Dictionary=realm_transact.call(p.id,"gather_dawnleaf" if Herbs.kind(c)==0 else "gather_sunresin")
	if result.is_empty(): return true
	p.supplies=result.supplies.duplicate()
	reserve_node(p,herb_return,c,Herbs.REST)
	face_harvest(p,Herbs.point(c))
	p.hub_cd=.6
	p.action=5
	p.fx=Herbs.point(c)
	p.action_id+=1
	return true

func brew(p:Dictionary):
	if not can_forge(p) or p.hub_cd>0 or not Supplies.can_brew(p.supplies) or not realm_transact.is_valid(): return
	var result:Dictionary=realm_transact.call(p.id,"brew_tonic")
	if result.is_empty(): return
	p.supplies=result.supplies.duplicate()
	p.advancement=result.get("advancement",p.advancement).duplicate()
	p.hub_cd=.5
	p.action=5
	p.fx=p.p
	p.action_id+=1

func drink(p:Dictionary):
	if not managed or not realm or hub_fault or phase not in ["wave","intermission","alignment","shield","wilds","frontier","reservoir","outpost"] or p.hp<=0 or p.hp>=p.max_hp or p.heal>0 or p.supplies[2]<=0 or not realm_transact.is_valid(): return
	var result:Dictionary=realm_transact.call(p.id,"drink_tonic")
	if result.is_empty(): return
	p.supplies=result.supplies.duplicate()
	heal_player(p,Supplies.HEAL,p)
	p.heal=Supplies.RECOVERY
	p.action=3
	p.fx=p.p
	p.action_id+=1

func can_forge(p:Dictionary)->bool:
	return managed and realm and phase=="outpost" and not hub_fault and p.hp>0 and p.travel_lock<=0 and (p.p.distance_to(WORKSHOP)<=USE_REACH or Camps.forge(p.p)>=0)

func river_use(p:Dictionary,forge:bool)->bool:
	if not managed or not realm or hub_fault or not realm_transact.is_valid() or p.hub_cd>0: return false
	var op:=Dial.at(p.p,p.glass)
	if forge:
		if not can_forge(p) or p.p.distance_to(WORKSHOP)>USE_REACH or not Dial.ready(p.glass): return false
		op="riverstride"
	if op.is_empty(): return false
	var updated:Dictionary=realm_transact.call(p.id,op)
	if updated.is_empty(): return false
	# Picking a bloom should never heal the traveler or change a loadout.
	p.glass=updated.glass
	p.hub_cd=.3
	p.action=5
	p.fx=p.p
	p.action_id+=1
	return true

# Shared by the authoritative permission packet and the action validator.
# Do not equip during an encounter, near a living hostile, or within the
# same eight-second safety window as town return.
func relic_safe(p:Dictionary)->bool:
	return managed and realm and phase=="outpost" and not hub_fault and p.hp>0 and p.travel_lock<=0 and p.recall_combat<=0 and not foes.values().any(func(e):return e.hp>0 and p.p.distance_to(e.p)<Recall.SAFE_DISTANCE)

func can_change_relic(p:Dictionary,item:int)->bool:
	if not relic_safe(p) or item<Gear.NONE or item>Gear.HEARTROOT: return false
	return item==Gear.NONE or Gear.owns(p.relics,item) or can_forge(p)

func forge_relic(p:Dictionary,item:int):
	# Revalidate both safety and ownership/forge range at execution.
	if not can_change_relic(p,item) or p.hub_cd>0 or not realm_transact.is_valid(): return
	p.hub_cd=.30
	var profile:Dictionary=realm_transact.call(p.id,"relic_"+str(item))
	if profile.is_empty(): return
	var old_hp:float=p.hp
	var was_full:bool=old_hp>=p.max_hp
	var camp:=Camps.forge(p.p)
	apply_profile(p,profile,false)
	# Equipping at full health can increase the capacity. Injured players
	# keep actual HP (clamped down when stowing); cycling cannot heal.
	p.hp=p.max_hp if was_full else minf(old_hp,p.max_hp)
	p.action=5
	p.fx=Camps.POINTS[camp]+Camps.FORGE_OFFSET if camp>=0 else WORKSHOP if can_forge(p) else p.p
	p.action_id+=1

func can_change_weapon(p:Dictionary,item:int)->bool:
	if not Choices.enabled() or not relic_safe(p) or item not in [0,1,2] or item==Choices.current(p): return false
	return Choices.owns(p.weapon_choice[0],item) or (can_forge(p) and Choices.can_craft(p,p.supplies,item))

func fit_weapon(p:Dictionary,item:int):
	if not can_change_weapon(p,item) or p.hub_cd>0 or not realm_transact.is_valid(): return
	p.hub_cd=.30
	var profile:Dictionary=realm_transact.call(p.id,"weapon_"+str(item))
	if profile.is_empty(): return
	p.weapon_choice=profile.weapon_choice.duplicate()
	p.aether=profile.aether
	p.supplies=profile.supplies.duplicate()
	p.action=5
	p.fx=p.p
	p.action_id+=1

func can_change_armor(p:Dictionary,item:int)->bool:
	if not Armor.enabled() or not relic_safe(p) or item not in [0,1,2] or item==Armor.current(p): return false
	return item==0 or Armor.owns(p.armor[0],item) or (can_forge(p) and Armor.affordable(p,p.supplies,item))

func fit_armor(p:Dictionary,item:int):
	if not can_change_armor(p,item) or p.hub_cd>0 or not realm_transact.is_valid(): return
	p.hub_cd=.30
	var profile:Dictionary=realm_transact.call(p.id,"armor_"+str(item))
	if profile.is_empty(): return
	# No HP reset: armor does not change capacity or grant healing.
	p.armor=profile.armor.duplicate()
	p.aether=profile.aether
	p.supplies=profile.supplies.duplicate()
	p.action=5
	p.fx=p.p
	p.action_id+=1

func return_outpost():
	phase="outpost"
	wild_defeated=0
	wild_attuned=0
	wave=0
	countdown=0
	alignments=0
	award_state=0
	foes.clear()
	clear_links()
	for p in players.values():
		p.p=arrival_position(int(p.slot))
		p.hp=p.max_hp
		p.ready=p.id==leader_id
		p.trial_opted=false
		p.field_contrib=false
		p.move=Vector2.ZERO
		p.queued=[]
		p.hub_cd=0.0
		for key in ["basic","power","heal","dodge","invuln"]: p[key]=0.0

func movement(id:int,seq:int,dir:Vector2)->bool:
	if not players.has(id): rejected+=1;return false
	var p:Dictionary=players[id]
	if seq<=int(p.last_input) or seq>int(p.last_input)+10000 or not dir.is_finite() or dir.length_squared()>1.02:
		rejected+=1;return false
	p.last_input=seq
	p.move=dir.limit_length(1.0)
	p.last_input_tick=tick
	return true

func action(id:int,seq:int,code:int)->bool:
	if not players.has(id): rejected+=1;return false
	var p:Dictionary=players[id]
	if seq<=int(p.last_action) or seq>int(p.last_action)+10000 or (code not in ACTIONS and code not in [11,12,13,Recall.ACTION,Supplies.BREW,Supplies.DRINK] and not Gear.is_action(code) and not Armor.is_action(code) and not Choices.is_action(code) and not Progress.is_action(code) and code!=Dial.FORGE and Target.decode(code)==Vector2i.ZERO and Revive.decode(code)==0) or p.queued.size()>=4:
		rejected+=1;return false
	if Progress.is_action(code) and not can_train(p,code-Progress.FIRST_ACTION):
		rejected+=1;return false
	if code==Recall.ACTION and (not managed or phase!="outpost" or not realm_recall.is_valid() or p.recall_request>0):
		rejected+=1;return false
	if code==Recall.ACTION: p.recall_request=1.0
	if code in [11,12,13] and (not managed or phase!="outpost" or p.hp<=0 or Story.use(p.story,p.p,code).is_empty()):
		rejected+=1;return false
	if code==Dial.FORGE and (not can_forge(p) or not Dial.ready(p.glass)):
		rejected+=1;return false
	if Choices.is_action(code) and not can_change_weapon(p,code-Choices.FIRST_ACTION):
		rejected+=1;return false
	if Armor.is_action(code) and not can_change_armor(p,code-Armor.FIRST_ACTION):
		rejected+=1;return false
	if Gear.is_action(code) and not can_change_relic(p,Gear.action_item(code)):
		rejected+=1;return false
	p.last_action=seq
	p.queued.append(code)
	return true

func walk(p:Vector3,delta:Vector3,radius:=.55)->Vector3:
	var dest:=p+delta
	var bounds:=Land.Wild.EXTENT if phase=="outpost" else Vector2(16,19)
	var cx:=Land.Wild.CENTER.x if phase=="outpost" else 0.0
	var cz:=Land.Wild.CENTER.z if phase=="outpost" else 0.0
	dest.x=clampf(dest.x,cx-bounds.x+radius,cx+bounds.x-radius)
	dest.z=clampf(dest.z,cz-bounds.y+radius,cz+bounds.y-radius)
	if phase=="outpost":
		dest=Land.Wild.Capital.walk(p,dest,radius)
		# The basalt walls wrap three sides of the Verge. The opening
		# itself is reserved for the router, even during a dodge.
		var local:=dest-VERGE
		if absf(local.x)<21+radius and local.z> -26-radius and local.z<LIP+radius:
			var prev:=p-VERGE
			if absf(prev.x)>=21+radius: dest.x=p.x
			else: dest.z=p.z
	for obstacle in PILLARS:
		if Vector2(dest.x-obstacle.x,dest.z-obstacle.z).length()<PILLAR_RADIUS+radius: return p
	return dest

func walking_across(p:Dictionary)->bool:
	if p.hp<=0 or p.travel_lock>0 or not managed: return false
	if phase=="outpost":
		var at:Vector3=p.p-VERGE
		return discovered(p,FIELD_ZONE) and absf(at.x)<MOUTH and at.z<=LIP+.86 and at.z>=LIP and p.move.y<-.2
	return phase=="wilds" and absf(p.p.x)<MOUTH and p.p.z>=LIP-.86 and p.move.y>.2

func attack_target(p:Vector3,reach:float,id:int)->Dictionary:
	if id==0: return nearest_foe(p,reach)
	var e:Dictionary=foes.get(id,{})
	return e if foe_reachable(p,e,reach) else {}

func combat_line_clear(origin:Vector3,target:Vector3)->bool:
	# Derived encounter authorities supply their own collision maps.
	if phase in ["frontier","reservoir"]: return true
	return Target.clear_line(origin,target,PILLARS,PILLAR_RADIUS)

func foe_reachable(p:Vector3,e:Dictionary,reach:float)->bool:
	if e.is_empty() or e.hp<=0 or p.distance_to(e.p)>reach: return false
	if phase in ["outpost","wilds"] and p.distance_to(e.home)>hunt_leash(e): return false
	return combat_line_clear(p,e.p)

func nearest_foe(p:Vector3,reach:float)->Dictionary:
	var nearest:Dictionary={}
	for e in foes.values():
		if not foe_reachable(p,e,reach): continue
		var distance:=p.distance_to(e.p)
		if distance<=reach and (nearest.is_empty() or distance<p.distance_to(nearest.p)): nearest=e
	return nearest

func nearest_player(p:Vector3)->Dictionary:
	var nearest:Dictionary={}
	for other in players.values():
		if other.hp<=0: continue
		if nearest.is_empty() or p.distance_to(other.p)<p.distance_to(nearest.p): nearest=other
	return nearest

func start_wilds():
	run_number+=1
	award_state=0
	phase="wilds"
	wave=0
	countdown=0
	wild_defeated=0
	wild_attuned=0
	alignments=0
	clear_links()
	foes.clear()
	for p in players.values():
		p.hp=p.max_hp
		Counter.clear(p)
		p.p=arrival_position(int(p.slot))
		p.move=Vector2.ZERO
		p.queued=[]
		p.hits=0
		p.revives=0
		p.field_contrib=false
		for key in ["basic","power","heal","dodge","invuln","hub_cd"]: p[key]=0.0
	var scale_:float=1.0+float(maxi(0,players.size()-1))*.30
	for i in range(WILD_HOMES.size()):
		var profile:Dictionary=Combat.profile(1,0) if i==0 else Combat.profile(3,1) if i==1 else Combat.profile(5,1)
		var maximum:float=WILD_HEALTH[i]*scale_
		var id:=next_enemy
		next_enemy+=1
		var home:Vector3=WILD_HOMES[i]
		foes[id]={"id":id,"profile":profile,"p":home,"home":home,"site":i,"alert":false,"hp":maximum,"max_hp":maximum,"yaw":PI,"cast":{},"wind":0.0,"cd":.6,"sequence":0}

# Residents may join and leave an active expedition. Preserve each remaining
# guardian's damage fraction; no defeated guardian is respawned by a transfer.
func resize_wilds():
	if phase!="wilds": return
	var scale_:float=1.0+float(maxi(0,players.size()-1))*.30
	for e in foes.values():
		var ratio:float=float(e.hp)/float(e.max_hp)
		e.max_hp=WILD_HEALTH[e.site]*scale_
		e.hp=e.max_hp*ratio

static func wild_context(pos:Vector3)->int:
	for i in range(WILD_SITES.size()):
		if pos.distance_to(WILD_SITES[i])<=USE_REACH: return i
	return -1

# Personal map readings do not modify shared signal state or expedition credit.
# Each successful stage is durably committed immediately, including a retreat.
func atlas_field_use(p:Dictionary)->bool:
	if not managed or not realm or hub_fault or p.hp<=0 or p.hub_cd>0 or phase not in ["wilds","wilds_victory"] or not realm_transact.is_valid(): return false
	var operation:=Atlas.field_operation(p.atlas,p.p)
	if operation.is_empty(): return false
	if phase=="wilds_victory" and operation=="atlas_brief": return false
	p.hub_cd=.3
	var profile:Dictionary=realm_transact.call(p.id,operation)
	if not profile.is_empty():
		apply_profile(p,profile)
		p.action=5
		p.action_id+=1
		p.fx=Atlas.SCOUT if operation=="atlas_brief" else Atlas.POINTS[Atlas.field_index(p.p)]
	return true

func wild_use(p:Dictionary):
	if phase!="wilds" or p.hp<=0 or p.hub_cd>0 or hub_fault: return
	if atlas_field_use(p): return
	if managed and p.p.distance_to(WILD_CAMP)<=WILD_RETREAT_REACH:
		realm_travel.call(p.id,HUB_ZONE)
		return
	if not managed and p.id==leader_id and p.p.distance_to(WILD_CAMP)<=WILD_RETREAT_REACH and players.values().all(func(member):return member.hp<=0 or member.p.distance_to(WILD_CAMP)<=WILD_RETREAT_REACH):
		return_outpost()
		return
	var site:=wild_context(p.p)
	if site<0 or (wild_defeated&(1<<site))==0 or (wild_attuned&(1<<site))!=0: return
	p.hub_cd=.3
	wild_attuned|=1<<site
	p.field_contrib=true
	p.action=5
	p.action_id+=1
	p.fx=WILD_SITES[site]
	if wild_attuned==7: finish("wilds_victory")

func update_hunts():
	story_spawns.populate(self)
	var sites:=HUNTS+WildEncounters.HOMES+WildEncounters.PATROL_HOMES+Champions.HOMES
	var active:Dictionary={}
	# Idle creatures despawn if no traveler is remotely close. The cooldown
	# never resets on a walk-away or a player reconnect.
	for e in foes.values():
		if e.has("chapter"): continue
		var radius:=Champions.DESPAWN if e.has("champion") else Ecology.DESPAWN if e.has("wildlife") else WildEncounters.PATROL_DESPAWN if e.has("patrol") else WildEncounters.DESPAWN
		if not players.values().any(func(p):return p.hp>0 and p.p.distance_to(e.home)<radius):
			foes.erase(e.id)
			continue
		if not e.has("wildlife"): active[e.site]=true
	for i in range(sites.size()):
		if tick<hunt_return[i] or active.has(i): continue
		var home:Vector3=sites[i]
		var remote:=i-HUNTS.size()
		var champion:=remote-WildEncounters.HOMES.size()-WildEncounters.PATROL_HOMES.size()
		var roaming:=champion<0 and WildEncounters.patrol_site(remote)
		var radius:=Champions.SPAWN if champion>=0 else WildEncounters.PATROL_SPAWN if roaming else WildEncounters.SPAWN
		if not players.values().any(func(p):return p.hp>0 and p.p.distance_to(home)<radius): continue
		var patrol:=remote-WildEncounters.HOMES.size()
		var region:int=Champions.REGION[champion] if champion>=0 else WildEncounters.PATROL_REGION[patrol] if roaming else [1,3,5][i] if remote<0 else WildEncounters.REGION[remote]
		var variant:int=Champions.VARIANT[champion] if champion>=0 else WildEncounters.PATROL_VARIANT[patrol] if roaming else 0 if region==1 else 1
		var profile:=Combat.profile(region,variant)
		var maximum:float=Champions.HEALTH[champion] if champion>=0 else WildEncounters.PATROL_HEALTH[patrol] if roaming else [152.0,178.0,420.0][i] if remote<0 else WildEncounters.HEALTH[remote]
		var pos:=WildEncounters.patrol_target(patrol,tick) if roaming else home
		var foe:Dictionary={"id":next_enemy,"profile":profile,"p":pos,"home":home,"site":i,"alert":false,
			"hp":maximum,"max_hp":maximum,"yaw":PI,"cast":{},"wind":0.0,"cd":.6,"sequence":0,"contributors":{}}
		if roaming: foe.patrol=patrol
		if champion>=0: foe.champion=champion
		foes[next_enemy]=foe
		next_enemy+=1

	# Re-evaluate at two Hz, not against the full continent each tick.
	if tick%Ecology.REFRESH==0:
		update_wildlife(sites)

func update_wildlife(named:Array):
	for key in wildlife_return.keys():
		if tick>=int(wildlife_return[key]): wildlife_return.erase(key)
	var active:Dictionary={}
	for e in foes.values():
		if e.has("wildlife"): active[e.wildlife]=true
	var possible:Dictionary={}
	for p in players.values():
		if p.hp<=0: continue
		possible.merge(Ecology.candidates(p.p,named))
	var ordered:Array=possible.keys()
	var distances:Dictionary={}
	for key in ordered:
		var dist:=INF
		for p in players.values():
			if p.hp>0: dist=minf(dist,p.p.distance_squared_to(possible[key]))
		distances[key]=dist
	ordered.sort_custom(func(a,b):return (a.x<b.x or (a.x==b.x and a.y<b.y)) if is_equal_approx(distances[a],distances[b]) else distances[a]<distances[b])
	for key in ordered:
		if active.size()>=Ecology.CAP: break
		if active.has(key) or wildlife_return.has(key): continue
		var home:Vector3=possible[key]
		var region:=Ecology.region(key,home)
		var maximum:=Ecology.health(home)
		var profile:=Combat.profile(region,0 if region==1 else 1)
		foes[next_enemy]={"id":next_enemy,"profile":profile,"p":Ecology.wander(key,tick,home),
			"home":home,"site":-1,"wildlife":key,"alert":false,"hp":maximum,"max_hp":maximum,
			"yaw":PI,"cast":{},"wind":0.,"cd":.6,"sequence":0,"contributors":{}}
		active[key]=true
		next_enemy+=1

func hunt_leash(e:Dictionary)->float:
	return Champions.LEASH if e.has("champion") else Ecology.LEASH if e.has("wildlife") else WildEncounters.PATROL_LEASH if e.has("patrol") else WILD_LEASH

func resolve_hunt(e:Dictionary):
	if e.has("wildlife"): wildlife_return[e.wildlife]=tick+Ecology.REST
	else: hunt_return[e.site]=tick+(Champions.REST if e.has("champion") else WildEncounters.PATROL_REST if e.has("patrol") else HUNT_REST if e.site<HUNTS.size() else WildEncounters.REST)
	var linked:=ChampionLink.participants(e,players) if e.has("champion") else []
	for id in e.contributors:
		if hub_fault or not realm_transact.is_valid(): return
		if not players.has(id) or players[id].hp<=0 or players[id].p.distance_to(e.home)>hunt_leash(e): continue
		var bonus:bool=linked.size()>=2 and id in linked
		var profile:Dictionary=realm_transact.call(id,"champion_link" if bonus else "champion" if e.has("champion") else "hunt")
		if not profile.is_empty():
			players[id].aether=profile.aether
			if bonus: players[id].champion_link_receipt={"champion":e.champion,"until":tick+ChampionLink.RECEIPT}
			players[id].advancement=profile.get("advancement",players[id].advancement).duplicate()
			if Loot.eligible(e):
				var owner:Variant=loot_owner(players[id])
				if not personal_loot.has(owner): personal_loot[owner]={}
				Loot.award(personal_loot[owner],e,tick)

var encounter_views:Dictionary={}

func wild_target(e:Dictionary)->Dictionary:
	var result:Dictionary={}
	for p in players.values():
		if p.hp<=0 or p.p.distance_to(e.home)>hunt_leash(e): continue
		if phase=="outpost" and managed and encounter_views.has(p.id) and not encounter_views[p.id].has(e.id): continue
		if not e.alert and p.p.distance_to(e.p)>(Champions.AGGRO if e.has("champion") else Ecology.AGGRO if e.has("wildlife") else WildEncounters.PATROL_AGGRO if e.has("patrol") else WILD_AGGRO): continue
		if result.is_empty() or p.p.distance_to(e.p)<result.p.distance_to(e.p): result=p
	return result

func walk_enemy(e:Dictionary,target:Vector3,speed:float):
	var diff:Vector3=target-e.p
	if diff.length()<.06: return
	var direction:=diff.normalized()
	e.yaw=atan2(-direction.x,-direction.z)
	for angle in [0.0,.50,-.50,1.0,-1.0]:
		var dest:=walk(e.p,direction.rotated(Vector3.UP,angle)*minf(diff.length(),speed*TICK),1.0)
		if dest!=e.p: e.p=dest;break

func wild_idle(e:Dictionary):
	# A disengaged guardian returns to its territory and restores health.
	# Idle patrol stays close to its signal; it will not chase across the map.
	e.cast={}
	e.wind=0.0
	e.pursuit=0.0
	e.pressure=false
	if e.alert:
		walk_enemy(e,e.home,float(e.profile.speed)*1.35)
		if e.p.distance_to(e.home)<.15:
			e.hp=e.max_hp
			if phase=="outpost":
				e.contributors.clear()
				ChampionLink.reset(e)
				e.reset_tick=tick
			e.alert=false
		return
	if e.has("wildlife"):
		walk_enemy(e,Ecology.wander(e.wildlife,tick,e.home),1.6)
		return
	if e.has("patrol"):
		walk_enemy(e,WildEncounters.patrol_target(e.patrol,tick),1.9)
		return
	var angle:=tick*TICK*.4+float(e.site)*2.0
	var patrol:Vector3=e.home+Vector3(cos(angle)*1.25,0,sin(angle)*1.25)
	walk_enemy(e,patrol,1.15)

# Collect actual HP deltas while executing one accepted attack. The receipt
# is private and ephemeral; profile/checkpoint/snapshot data never contains it.
func record_damage(p:Dictionary,before:float,after:float):
	if not p.get("combat_recording",false) or before<=after or before<=0.: return
	p.combat_damage=float(p.combat_damage)+before-after
	p.combat_hits=int(p.combat_hits)+1
	if after<=0.: p.combat_kills=int(p.combat_kills)+1

func combat_denial(p:Dictionary,code:int)->int:
	var skill:=Target.skill(code)
	var chosen:=Target.decode(code).y
	if p.hp<=0.: return Report.DOWNED
	if hub_fault or p.travel_lock>0.: return Report.UNAVAILABLE
	if (phase=="outpost" and p.p.length()<23.) or (phase=="frontier" and Frontier.safe(p.p)) or (phase=="reservoir" and Reservoir.safe(p.p)): return Report.SAFE
	if phase not in ["wave","wilds","frontier","reservoir","outpost"] and not (p.style==3 and skill in [2,Kit.ALTERNATE] and phase in ["intermission","alignment","shield"]): return Report.UNAVAILABLE
	if (p.basic if skill==1 else p.power)>0.: return Report.COOLDOWN
	if skill==Kit.ALTERNATE and p.style==3:
		return Report.NO_TARGET if chosen==0 else Report.UNAVAILABLE
	var reach:=Target.reach(p.style,skill)
	if not attack_target(p.p,reach,chosen).is_empty(): return Report.UNAVAILABLE
	if p.style==3 and skill==2 and chosen==0: return Report.UNAVAILABLE
	var targets:=Target.ordered(foes,p.p) if chosen==0 else [foes[chosen]] if foes.has(chosen) and foes[chosen].hp>0. and p.p.distance_to(foes[chosen].p)<=Target.SELECT_RANGE else []
	if targets.is_empty(): return Report.NO_TARGET
	# An exact selected target never silently falls back to a different foe.
	for e in targets:
		if p.p.distance_to(e.p)<=reach:
			if not combat_line_clear(p.p,e.p): return Report.COVER
			return Report.UNAVAILABLE
	return Report.RANGE

func perform_reported(p:Dictionary,code:int):
	var skill:=Target.skill(code)
	if skill not in [1,2,Kit.ALTERNATE]:
		perform(p,code)
		return
	var reason:=combat_denial(p,code)
	var before:int=p.action_id
	p.combat_recording=true
	p.combat_damage=0.
	p.combat_hits=0
	p.combat_kills=0
	perform(p,code)
	p.combat_recording=false
	var result:=Report.DAMAGE if float(p.combat_damage)>=.05 else Report.CAST if int(p.action_id)!=before else reason
	# A single tiny positive delta rounds to zero; never claim damage that
	# cannot be represented by the bounded receipt.
	var damage:float=p.combat_damage if result==Report.DAMAGE else 0.
	var hits:int=p.combat_hits if result==Report.DAMAGE else 0
	var kills:int=p.combat_kills if result==Report.DAMAGE else 0
	if result>=Report.COOLDOWN:
		var recent:Dictionary=p.get("combat_rejected",{})
		if tick-int(recent.get(result,-100))<8: return
		recent[result]=tick
		p.combat_rejected=recent
	var sequence:int=int(p.get("combat_sequence",0))+1
	if sequence>Report.MAX_SEQUENCE: return
	p.combat_sequence=sequence
	var events:Array=p.get("combat_receipts",[])
	if events.size()<4: events.append(Report.packet(zone_for_phase(phase),sequence,skill,result,damage,hits,kills))
	p.combat_receipts=events

func enemy_damage(e:Dictionary,amount:float,p:Dictionary,counter_hit:=false):
	# The Sentinel cannot be burst past its cooperative shield mechanic.
	if phase not in ["wave","wilds","outpost"]: return
	if phase in ["wilds","outpost"]:
		# Strike cannot exploit the return-to-home state from outside territory.
		if p.p.distance_to(e.home)>hunt_leash(e): return
		e.alert=true
		if phase=="outpost":
			e.contributors[p.id]=true
			p.recall_combat=Recall.COMBAT_LOCK
		else: p.field_contrib=true
	var minimum:=float(e.max_hp)*.5 if wave==3 and alignments<2 else 0.0
	var before:float=e.hp
	e.hp=maxf(minimum,float(e.hp)-amount*Kit.damage_multiplier(sigil_bonus(p.expeditions)+Gear.damage(p.relic)+Armor.damage(p)))
	if counter_hit and e.hp<before and managed and realm and phase=="outpost" and not hub_fault: ChampionLink.mark(e,p,players,tick)
	record_damage(p,before,e.hp)
	p.hits+=1
	if minimum>0 and e.hp<=minimum:
		begin_links("shield")
	elif e.hp<=0:
		if phase=="outpost":
			if e.has("chapter"): story_spawns.defeat(self,e)
			else: resolve_hunt(e)
		if phase=="wilds": wild_defeated|=1<<int(e.site)
		foes.erase(e.id)

# Actual support qualifies for the same personal encounter credit as direct
# damage, including story guardians. Story rewards still require personal
# fragments and the guide; this never grants a separate hunt reward.
# The server-only wound identifies the attack and is single-use.
func heal_player(other:Dictionary,amount:float,healer:Dictionary):
	var restored:=minf(amount,float(other.max_hp)-float(other.hp))
	if restored<=0.: return
	other.hp+=restored
	var wound:Dictionary=other.get("hunt_wound",{})
	other.erase("hunt_wound")
	if phase!="outpost" or other.id==healer.id or wound.is_empty() or restored<HUNT_SUPPORT_MIN or wound.loss<HUNT_SUPPORT_MIN: return
	if tick-int(wound.tick)>HUNT_SUPPORT_TICKS or not foes.has(wound.foe): return
	var e:Dictionary=foes[wound.foe]
	if not e.alert or e.hp<=0. or int(wound.tick)<=int(e.get("reset_tick",-1)): return
	# Only a direct attacker qualifies as the recipient. Support cannot
	# generate a chain of other support-only contributors.
	if not e.contributors.get(other.id,false): return
	if other.p.distance_to(e.home)>hunt_leash(e) or healer.p.distance_to(e.home)>hunt_leash(e): return
	if not combat_line_clear(healer.p,other.p): return
	if managed and encounter_views.has(healer.id) and not encounter_views[healer.id].has(e.id): return
	if not e.contributors.has(healer.id): e.contributors[healer.id]=false
	healer.recall_combat=Recall.COMBAT_LOCK

# Counterplay uses exactly the cast geometry that is already authoritative.
# A dodge from inside an active warning qualifies even when it lands outside.
# No credit for spectators, safe camps, cover, or a generic immunity window.
func counter_eligible(p:Dictionary,e:Dictionary)->bool:
	if not managed or not realm or hub_fault or p.hp<=0 or p.travel_lock>0 or not p.get("counter_view",false): return false
	if phase=="outpost":
		if p.p.length()<23. or not e.get("alert",false) or p.p.distance_to(e.home)>hunt_leash(e): return false
		if encounter_views.has(p.id) and not encounter_views[p.id].has(e.id): return false
	elif phase=="wilds":
		if not e.get("alert",false) or p.p.distance_to(e.home)>hunt_leash(e): return false
	elif phase=="frontier":
		if Frontier.safe(p.p): return false
	elif phase=="reservoir":
		if Reservoir.safe(p.p): return false
	elif phase!="wave": return false
	return e.hp>0

func counter_arm(p:Dictionary):
	if not p.get("counter_view",false): return
	var active:Dictionary={}
	for e in foes.values():
		if not e.cast.is_empty() and e.wind>0. and counter_eligible(p,e) and Combat.contains(e.cast,p.p) and combat_line_clear(e.cast.origin,p.p):
			active[e.id]=e.sequence
	Counter.arm(p,active,tick,Armguard.guard(p))

func counter_resolve(p:Dictionary,e:Dictionary):
	if counter_eligible(p,e):
		Counter.resolve(p,e,tick)

func counter_packet(p:Dictionary)->PackedInt32Array:
	var c:Dictionary=p.get("counter",{})
	var e:Dictionary=foes.get(c.get("foe",0),{})
	var eligible:bool=not hub_fault and p.get("counter_view",false) and phase in ["wave","wilds","outpost","frontier","reservoir"]
	if c.get("state")==Counter.READY: eligible=eligible and not e.is_empty() and counter_eligible(p,e)
	return Counter.packet(p,foes,zone_for_phase(phase),tick,eligible)

func hit_player(p:Dictionary,amount:float):
	if p.hp>0 and p.invuln<=0:
		if phase=="outpost": p.recall_combat=Recall.COMBAT_LOCK
		p.hp=maxf(0,float(p.hp)-amount*Armor.incoming(p)*Loadouts.incoming_factor(Loadouts.active(p)))
		Counter.clear(p)
		if p.hp==0: p.move=Vector2.ZERO;Dispatch.cancel(p)

func hit_player_from_foe(p:Dictionary,amount:float,foe:Dictionary):
	var before:float=p.hp
	hit_player(p,amount)
	if p.hp>=before: return
	p.erase("hunt_wound")
	if phase=="outpost" and p.hp>0.:
		p.hunt_wound={"foe":foe.id,"tick":tick,"loss":before-p.hp}

func party_ready(gate:Vector3=TRIAL_GATE)->bool:
	return not players.is_empty() and players.values().all(func(p): return p.ready and (phase!="outpost" or p.p.distance_to(gate)<=GATE_REACH))

func clear_links():
	link_required=0
	link_mask=0
	link_progress=0.0

func begin_links(next_phase:String):
	clear_links()
	phase=next_phase
	# The floor indicators appear immediately, even before the next tick.
	link_required=mini(RELAYS.size(),living_count())

func living_count()->int:
	var n:=0
	for p in players.values():
		if p.hp>0: n+=1
	return n

func update_links():
	var required:=mini(RELAYS.size(),living_count())
	if required!=link_required:
		link_progress=0
		link_required=required
	link_mask=0
	for i in range(required):
		for p in players.values():
			if p.hp>0 and p.p.distance_to(RELAYS[i])<=RELAY_RADIUS:
				link_mask|=1<<i
				break
	if required>0 and link_mask==(1<<required)-1:
		link_progress=minf(LINK_TIME,link_progress+TICK)
	else:
		link_progress=maxf(0,link_progress-TICK*2)
	if link_progress<LINK_TIME-.0001: return
	alignments+=1
	clear_links()
	if phase=="alignment":
		# An earned regroup: recover health and bring downed members back,
		# without changing the separate campaign's progression.
		for p in players.values():
			p.hp=minf(float(p.max_hp),maxf(float(p.hp)+25,float(p.max_hp)*.35))
		wave+=1
		spawn_wave()
	else:
		phase="wave"
		# The shattered shield interrupts the Sentinel and creates a damage window.
		for e in foes.values():
			e.cast={}
			e.wind=0.0
			e.cd=3.2

func finish(next_phase:String):
	phase=next_phase
	if realm: countdown=8.0 if next_phase in WILD_PHASES else 6.0
	clear_links()
	foes.clear()
	for p in players.values():
		p.ready=p.id==leader_id
		p.move=Vector2.ZERO
		p.queued=[]

func reset_trial():
	run_number+=1
	wild_defeated=0
	wild_attuned=0
	award_state=0
	foes.clear()
	clear_links()
	alignments=0
	for p in players.values():
		p.hp=p.max_hp
		Counter.clear(p)
		p.p=arrival_position(int(p.slot))
		for key in ["basic","power","heal","dodge","invuln"]: p[key]=0.0
		p.queued=[]
		p.move=Vector2.ZERO
		p.hits=0
		p.revives=0
		p.trial_opted=false
		p.field_contrib=false
	wave=1
	spawn_wave()

func spawn_wave():
	phase="wave"
	var count:=2 if wave==1 else 3 if wave==2 else 1
	var size_scale:=1.0+float(maxi(0,players.size()-1))*.45
	for i in range(count):
		var profile:Dictionary=Combat.profile(2,i) if wave==1 else Combat.profile(4,i) if wave==2 else {"id":"vault","role":"Convergence Sentinel","attack":"vault_pulse","speed":2.45,"plate":4.7,"ring":1.45,"variant":0}
		var maximum:float=(96 if wave==1 else 128 if wave==2 else 320)*size_scale
		var id:=next_enemy
		next_enemy+=1
		foes[id]={"id":id,"profile":profile,"p":Vector3((float(i)-float(count-1)/2)*5.0,0,-7.5),"hp":maximum,"max_hp":maximum,"yaw":PI,"cast":{},"wind":0.0,"cd":.65+float(i)*.15,"sequence":0}

func contribution_active()->bool:
	return phase=="wilds"

func can_train(p:Dictionary,index:int)->bool:
	return managed and realm and phase=="outpost" and not hub_fault and p.hp>0 and p.travel_lock<=0 and p.recall_combat<=0 and Progress.can_train(p.advancement,index)

func rescue_ally(p:Dictionary,ally_id:int)->bool:
	if not managed or not realm or hub_fault or phase not in Revive.PHASES: return false
	var other:Dictionary=players.get(ally_id,{})
	if not Revive.eligible(p,other,combat_line_clear): return false
	other.hp=float(other.max_hp)*.4
	Counter.clear(other)
	other.invuln=2.5
	p.revives+=1
	if contribution_active() and (phase!="reservoir" or not Reservoir.safe(p.p)): p.field_contrib=true
	p.action=5
	p.fx=other.p
	p.action_id+=1
	return true

func perform(p:Dictionary,code:int):
	var rescue_id:=Revive.decode(code)
	if rescue_id>0:
		rescue_ally(p,rescue_id)
		return
	var intent:=Target.decode(code)
	if intent.x: code=intent.x
	if managed and p.travel_lock>0: return
	if Progress.is_action(code):
		var index:=code-Progress.FIRST_ACTION
		if can_train(p,index) and realm_transact.is_valid():
			var trained:Dictionary=realm_transact.call(p.id,"train_"+str(index))
			if not trained.is_empty(): p.advancement=trained.advancement.duplicate()
		return
	if code==Supplies.BREW:
		brew(p)
		return
	if code==Supplies.DRINK:
		drink(p)
		return
	if phase=="outpost":
		if code==Recall.ACTION and managed and realm_recall.is_valid():
			realm_recall.call(p.id)
			return
		if p.hp<=0:
			if code==5:
				p.p=arrival_position(p.slot)
				p.hp=p.max_hp
				Counter.clear(p)
				p.erase("hunt_wound")
				p.move=Vector2.ZERO
				p.invuln=2.0
			return
		if managed and code in [5,11,12,13]:
			var op:=Story.use(p.story,p.p,code)
			if not op.is_empty():
				story_commit(p,op)
				return
			if code!=5: return
		if code==Dial.FORGE:
			river_use(p,true)
			return
		if Choices.is_action(code):
			fit_weapon(p,code-Choices.FIRST_ACTION)
			return
		if Armor.is_action(code):
			fit_armor(p,code-Armor.FIRST_ACTION)
			return
		if Gear.is_action(code):
			forge_relic(p,Gear.action_item(code))
			return
		if code==5 and managed:
			if not hub_fault and (Land.Sites.hearth(p.p) or Camps.rest(p.p)>=0):
				p.hp=p.max_hp
				Counter.clear(p)
				p.erase("hunt_wound")
				return
			if loot_use(p): return
			if landmark_use(p): return
			if relay_use(p): return
			if dispatch_use(p): return
			if field_use(p): return
			if herb_use(p): return
			if not hub_fault and ray.cut(p,players): return
			if river_use(p,false): return
			for z in range(1,5):
				if p.p.distance_to(PASSES[z])<=4.5:
					realm_travel.call(p.id,z)
					return
		if p.p.length()<23 or not managed:
			if code==5: hub_use(p)
			return
	if realm and phase in RESULT_PHASES:
		# Let the result and earned reward be visible; the leader may return
		# sooner, but a failed durable write must not silently clear itself.
		if code==5 and award_state!=2:
			if phase=="wilds_victory" and atlas_field_use(p): return
			if managed: realm_travel.call(p.id,HUB_ZONE)
			elif p.id==leader_id: return_outpost()
		return
	if code==5:
		# Host controls encounter start/reset; any live player can revive a nearby ally.
		if phase in ["lobby","victory","defeat"]:
			if p.id==leader_id:
				if party_ready() and award_state!=2: reset_trial()
			else: p.ready=not p.ready
			return
		if p.hp<=0:
			if managed and phase=="wilds": realm_travel.call(p.id,HUB_ZONE)
			return
		if managed:
			var ally:=Revive.nearest(p,players,combat_line_clear)
			if not ally.is_empty() and rescue_ally(p,ally.id): return
		else:
			for other in players.values():
				if other.id!=p.id and other.hp<=0 and p.p.distance_to(other.p)<=3.0:
					other.hp=float(other.max_hp)*.4
					Counter.clear(other)
					other.invuln=2.5
					p.revives+=1
					if phase=="wilds": p.field_contrib=true
					p.action=5
					p.fx=other.p
					p.action_id+=1
					return
		if phase=="wilds": wild_use(p)
		return
	if p.hp<=0 or phase not in ["wave","intermission","alignment","shield","wilds","frontier","reservoir","outpost"]: return
	var style:int=p.style
	var fx_at:Vector3=p.p
	match code:
		1:
			if p.basic>0 or phase not in ["wave","wilds","frontier","reservoir","outpost"]: return
			var target:=attack_target(p.p,Target.reach(style,1),intent.y)
			if target.is_empty(): return
			var diff:Vector3=target.p-p.p
			p.yaw=atan2(-diff.x,-diff.z)
			fx_at=target.p
			var counter:bool=Counter.ready(p,target,tick) and counter_eligible(p,target)
			var rank_:=Resonance.active(p) if counter else 0
			var before:float=target.hp
			enemy_damage(target,Kit.base_damage(style,1)*Progress.factor(p.advancement,0)*Weapon.factor(p)*Choices.factor(p,1)*(Resonance.counter_factor(rank_) if counter else 1.),p,counter)
			if counter and target.hp<before:
				Counter.spend(p,target,tick)
				Resonance.on_hit(p,rank_)
			p.basic=Kit.cd(style,1)
		2:
			if p.power>0 or (phase not in ["wave","wilds","frontier","reservoir","outpost"] and style!=3): return
			var target:=attack_target(p.p,Target.reach(style,2),intent.y)
			if (style!=3 or intent.y>0) and target.is_empty(): return
			if not target.is_empty() and style!=3:
				var diff:Vector3=target.p-p.p
				p.yaw=atan2(-diff.x,-diff.z)
				fx_at=target.p if style!=0 else p.p
			if style==3:
				for other in players.values():
					if other.hp>0 and p.p.distance_to(other.p)<Kit.SANCTUARY_RADIUS:
						if other.id!=p.id and other.hp<other.max_hp and contribution_active() and (phase!="frontier" or not Frontier.safe(other.p)) and (phase!="reservoir" or not Reservoir.safe(other.p)): p.field_contrib=true
						heal_player(other,Kit.SANCTUARY_HEAL,p)
				if not target.is_empty(): enemy_damage(target,Kit.base_damage(style,2)*Choices.factor(p,2),p)
			elif style==2:
				enemy_damage(target,Kit.base_damage(style,2,target.hp<target.max_hp*Kit.EXECUTE_FRACTION)*Choices.factor(p,2),p)
			else:
				var center:Vector3=p.p if style==0 else target.p
				for enemy in foes.values():
					if enemy.hp>0 and center.distance_to(enemy.p)<Kit.AREA_RADIUS and combat_line_clear(center,enemy.p):
						enemy_damage(enemy,Kit.base_damage(style,2)*Choices.factor(p,2),p)
			p.power=Kit.cd(style,2)*Progress.factor(p.advancement,1)*Loadouts.signature_factor(Loadouts.active(p))
		Kit.ALTERNATE:
			# One alternative per class, always sharing the signature cooldown.
			# Keep the existing animation/snapshot action for older clients.
			if hub_fault or p.travel_lock>0 or p.power>0 or (phase not in ["wave","wilds","frontier","reservoir","outpost"] and style!=3): return
			if style==3:
				# Pure ally healing is untargeted; never damage or revive a foe.
				if intent.y>0: return
				var injured:=false
				for other in players.values():
					if other.hp>0 and other.hp<other.max_hp and p.p.distance_to(other.p)<Kit.SANCTUARY_RADIUS:
						injured=true
						if other.id!=p.id and contribution_active() and (phase!="frontier" or not Frontier.safe(other.p)) and (phase!="reservoir" or not Reservoir.safe(other.p)): p.field_contrib=true
						heal_player(other,Kit.PULSE_HEAL,p)
				if not injured: return
			else:
				var target:=attack_target(p.p,Target.reach(style,Kit.ALTERNATE),intent.y)
				if target.is_empty(): return
				var diff:Vector3=target.p-p.p
				p.yaw=atan2(-diff.x,-diff.z)
				fx_at=target.p
				enemy_damage(target,Kit.alternate_damage(style,target.hp>target.max_hp*Kit.OPENER_FRACTION)*Choices.factor(p,2),p)
				if style==0: p.invuln=maxf(float(p.invuln),Kit.BULWARK_GUARD)
			p.power=Kit.cd(style,2)*Progress.factor(p.advancement,1)*Loadouts.signature_factor(Loadouts.active(p))
		3:
			if p.heal>0 or (style==3 and p.hp>=p.max_hp): return
			if style==3:
				heal_player(p,sustain_heal(style,p.heartwood,p.relic),p)
			else:
				# Non-healers gain a short, deliberate defensive window. It is
				# server-owned and shares the sustain cooldown with a tonic, so
				# pressing it is a choice rather than free health regeneration.
				p.invuln=maxf(float(p.invuln),sustain_window(style,p.heartwood,p.relic))
				if style==2: p.dodge=maxf(0.0,float(p.dodge)-.65)
			p.heal=[8.0,7.0,6.0,10.0][style]*Loadouts.sustain_factor(Loadouts.active(p))
		4:
			if p.dodge>0: return
			counter_arm(p)
			var d:=Vector3(p.move.x,0,p.move.y).normalized()
			if d.length_squared()<.01: d=Vector3(0,0,-1).rotated(Vector3.UP,p.yaw)
			for i in range(10): p.p=walk(p.p,d*.38)
			p.invuln=Armguard.guard(p)
			p.dodge=(1.8-Reservoir.dodge_bonus(p.tidal))*Progress.factor(p.advancement,2)*Loadouts.dodge_factor(Loadouts.active(p))
		_: return
	p.action=2 if code==Kit.ALTERNATE else code
	p.fx=fx_at
	p.action_id+=1
	if code==Kit.ALTERNATE: p.alternate_action_id=p.action_id

func step():
	tick+=1
	if managed and phase=="outpost":
		ray.step()
		if tick%20==0: trim_commissions()
		if tick%10==0:
			for id in personal_loot.keys():
				Loot.prune(personal_loot[id],tick)
				if personal_loot[id].is_empty(): personal_loot.erase(id)
	for i in range(node_cd.size()): node_cd[i]=maxf(0,node_cd[i]-TICK)
	for p in players.values():
		for key in ["basic","power","heal","dodge","invuln","hub_cd","travel_lock","recall_combat","recall_request"]: p[key]=maxf(0,float(p[key])-TICK)
		if tick-int(p.last_input_tick)>12: p.move=Vector2.ZERO
		if p.hp>0:
			var direction:=Vector3(p.move.x,0,p.move.y)
			var velocity:=direction*Atlas.speed(p.atlas)
			if phase=="outpost":
				var fitted:bool=(p.glass&Dial.BOOTS)!=0 and Land.Wild.edge(p.p)>0
				if fitted: velocity*=1.35
				var flow:=Land.Wild.River.velocity(p.p,velocity)
				velocity=velocity.lerp(flow,.3) if fitted else flow
			if velocity.length_squared()>.001: p.p=walk(p.p,velocity*TICK)
			if direction.length_squared()>.001: p.yaw=atan2(-direction.x,-direction.z)
		if phase=="outpost":
			if p.id!=leader_id and not at_gate(p.p): p.ready=false
			if managed and p.hp>0: survey(p)
			if not entrance(p,TRIAL_ZONE): p.trial_opted=false
		if walking_across(p) and realm_travel.is_valid():
			realm_travel.call(p.id,FIELD_ZONE if phase=="outpost" else HUB_ZONE)
		if p.hp<=0 or p.travel_lock>0 or hub_fault or phase!="outpost": Dispatch.cancel(p)
		if p.hp<=0 or p.travel_lock>0 or hub_fault or phase not in ["wave","wilds","outpost","frontier","reservoir"]:
			Counter.clear(p)
		elif int(p.get("counter_dodge_until",0))<=tick:
			p.erase("counter_casts")
			p.erase("counter_dodge_until")
		p.combat_receipts=[]
		var queued:Array=p.queued.duplicate()
		p.queued=[]
		for code in queued:
			var before:=phase
			perform_reported(p,int(code))
			# Never replay queued input across a zone boundary or successful expedition.
			if (before=="outpost" and phase!="outpost") or (before in RESULT_PHASES+WILD_PHASES and phase=="outpost") or phase=="wilds_victory" and before!="wilds_victory": return
	if realm and phase in RESULT_PHASES:
		if award_state!=2:
			countdown=maxf(0,countdown-TICK)
			if countdown<=0:
				if managed:
					for id in players: realm_travel.call(id,HUB_ZONE)
				else: return_outpost()
		return
	if phase=="intermission":
		countdown=maxf(0,countdown-TICK)
		if countdown<=0:
			wave+=1
			spawn_wave()
		return
	if phase=="outpost" and realm and managed:
		update_hunts()
		encounter_views.clear()
		for p in players.values():
			encounter_views[p.id]=Story.visible(foes,p.p,p.get("expanded_view",false))
	elif phase not in ["wave","alignment","shield","wilds"]: return
	if phase!="outpost" and living_count()==0:
		finish("wilds_defeat" if phase=="wilds" else "defeat")
		return
	if phase=="alignment":
		update_links()
		return
	for e in foes.values():
		e.cd=maxf(0,float(e.cd)-TICK)
		var target:Dictionary={}
		if phase in ["outpost","wilds"]:
			if e.p.distance_to(e.home)<=hunt_leash(e): target=wild_target(e)
			if target.is_empty():
				wild_idle(e)
				continue
			e.alert=true
		if not e.cast.is_empty():
			e.wind=maxf(0,float(e.wind)-TICK)
			if e.wind<=0:
				var landed:=false
				for p in players.values():
					if e.has("champion") and p.p.distance_to(e.home)>Champions.LEASH: continue
					counter_resolve(p,e)
					if Combat.contains(e.cast,p.p) and combat_line_clear(e.cast.origin,p.p):
						# New roadside patrols are optional even while another
						# party fights them. A warned charge must not splash
						# a passer-by outside the patrol's combat territory.
						if phase=="outpost" and e.get("patrol",-1)>=WildEncounters.ROADSIDE_FIRST and p.p.distance_to(e.home)>WildEncounters.PATROL_LEASH: continue
						if phase=="outpost" and managed and encounter_views.has(p.id) and not encounter_views[p.id].has(e.id): continue
						# Cinder Crown guards the direct southern approach. A wide
						# detour stays outside its leash, without a level check.
						var power:=16. if wave<3 else 20.
						if phase=="outpost" and not e.has("chapter"):
							if e.has("wildlife"): power=Ecology.power(e.home)
							elif e.has("champion"): power=Champions.POWER[e.champion]
							elif e.site==2: power=58.
							elif e.has("patrol"): power=WildEncounters.PATROL_POWER[e.patrol]
							elif e.site>=HUNTS.size(): power=WildEncounters.POWER[e.site-HUNTS.size()]
						hit_player_from_foe(p,power*float(e.cast.damage),e)
						landed=true
				e.cast={}
				e.pursuit=PURSUIT_HIT if landed else PURSUIT_MISS
				e.pressure=not landed
			continue
		var p:=target if phase in ["outpost","wilds"] else nearest_player(e.p)
		if p.is_empty(): continue
		var diff:Vector3=p.p-e.p
		var distance:=diff.length()
		if distance>.02: e.yaw=atan2(-diff.x,-diff.z)
		var pursuit:float=float(e.get("pursuit",0.0))
		if pursuit>0.0:
			e.pursuit=maxf(0.0,pursuit-TICK)
			if distance>1.15: walk_enemy(e,p.p,float(e.profile.speed)*(1.75 if e.get("pressure",false) else 1.35))
			continue
		var kind:=Champions.attack(e,distance) if e.has("champion") else WildEncounters.patrol_attack(e,distance) if e.has("patrol") else Combat.attack_for(e,distance)
		var clear:=combat_line_clear(e.p,p.p)
		if distance<=float(Combat.ATTACKS[kind].range) and e.cd<=0 and clear:
			var pressed:bool=bool(e.get("pressure",false))
			e.cast=Combat.cast(kind,e.p,p.p,pressed or (e.has("champion") or wave==3 or e.profile.id=="warden") and e.hp<=e.max_hp*.5)
			e.wind=e.cast.duration
			e.cd=float(e.cast.duration)+float(e.cast.recover)
			e.sequence+=1
			e.pressure=false
		elif distance>float(Combat.ATTACKS[kind].range)*.75 or not clear:
			walk_enemy(e,p.p,float(e.profile.speed))
	if phase!="outpost" and living_count()==0:
		finish("wilds_defeat" if phase=="wilds" else "defeat")
		return
	if phase in ["wilds","outpost"]: return
	if phase=="shield":
		update_links()
		return
	if foes.is_empty():
		if wave==3: finish("victory")
		elif wave==1: begin_links("alignment")
		else:
			phase="intermission"
			countdown=3.5
			for p in players.values():
				if p.hp>0: p.hp=minf(float(p.max_hp),float(p.hp)+25)

func snapshot()->Dictionary:
	var roster:Dictionary={}
	for id in players:
		var p:Dictionary=players[id]
		var entry:Dictionary={}
		for field in ["id","name","people","style","ready","clears","ore","seal","commission_active","commissions","expeditions","atlas","heartwood","tidal","routes","glass","aether","relics","relic","trial_opted","field_contrib","travel_lock","p","yaw","hp","max_hp","basic","power","heal","dodge","invuln","action","action_id","hits","revives","fx"]: entry[field]=p[field]
		entry["alternate_pose"]=p.action==2 and int(p.get("alternate_action_id",-1))==p.action_id
		roster[id]=entry
	var counts:Array[int]=[0,0,0,0,0]
	if realm: counts[zone_for_phase(phase)]=players.size()
	return {"field_mask":field_mask(),"ray":ray.packed(),"reservoir_state":0,"valve_mask":0,"guard_mask":0,"valve_time":0.0,"frontier_state":0,"world_counts":counts,"field_open":realm and not hub_fault and phase not in RESULT_PHASES,"tick":tick,"phase":phase,"wave":wave,"countdown":countdown,"leader_id":leader_id,"realm":realm,"award_state":award_state,"hub_fault":hub_fault,"node_cd":node_cd.duplicate(),"wild_defeated":wild_defeated,"wild_attuned":wild_attuned,"link_required":link_required,"link_mask":link_mask,"link_progress":link_progress,"alignments":alignments,"players":roster,"foes":foes.duplicate(true)}
