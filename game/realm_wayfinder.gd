extends RefCounted
## Client-only route guidance. All targets derive from accepted realm snapshots
## and shared gameplay coordinates. It cannot travel, claim a reward or send E.
const Sim=preload("res://trial_sim.gd")
const Atlas=preload("res://realm_atlas.gd")
const Frontier=preload("res://realm_frontier.gd")
const Reservoir=preload("res://realm_reservoir.gd")
const River=preload("res://river_guide.gd")
const Regional=preload("res://regional_chart.gd")
const Trails=preload("res://wilderness_paths.gd")
const KEYS=["story","commission","atlas","ashglass","convergence","heartwood","tideglass","return","sun","frost","cinder","free","rescue","river"]
const NAMES=["Main story","Lumen Commission","Echo Atlas","Ashglass Verge","Convergence Trial","Heartwood Frontier","Tideglass Reservoir","Return to Waystation"]+Sim.HUNT_NAMES+["Explore freely","Neri’s call","Riverstride boots"]
const COLORS=[Color("#b4dfed"),Color("#efcb90"),Color("#9ae7dd"),Color("#ecaa76"),Color("#c0b0f7"),Frontier.COLOR,Reservoir.COLOR,Color("#b6d5e0")]+Sim.HUNT_COLORS+[Color("#aac1cd"),River.ROSE,River.PEARL]

static func zone(phase:String)->int:
	return Sim.zone_for_phase(phase)

static func title(z:int)->String:
	return ["Eldryth Waystation","Ashglass Verge","Convergence Trial","Heartwood Frontier","Tideglass Reservoir"][clampi(z,0,4)]

static func dest(p:Variant,line:String)->Dictionary:
	return {"p":p,"line":line}

static func nearest(origin:Vector3,points:Array)->Variant:
	var best:Variant=null
	for p in points:
		if best==null or origin.distance_squared_to(p)<origin.distance_squared_to(best): best=p
	return best

static func closest_enemy(s:Dictionary,me:Dictionary)->Variant:
	var points:Array=[]
	for e in s.get("foes",{}).values(): points.append(e.p)
	return nearest(me.p,points)

static func return_route(s:Dictionary)->Dictionary:
	match zone(s.phase):
		0: return dest(null,"Already in the Waystation")
		1: return dest(null,"E to return now") if s.phase in Sim.RESULT_PHASES else dest(Sim.WILD_CAMP,"Return beacon • E to travel")
		2: return dest(null,"E to return now" if s.phase in Sim.RESULT_PHASES else "Finish the trial to return")
		3: return dest(Frontier.CAMP,"Return camp • E to travel")
		4: return dest(null,"E to return now") if Reservoir.result(s.reservoir_state) else dest(Reservoir.CAMP,"Return camp • E to travel")
	return dest(null,"Connecting")

# Follow personal credit, never inferred kills or another player's progress.
# Only guide to an unnamed signal beyond the currently discovered towns.
static func chapter(s:Dictionary,pos:Vector3,preferred:=-1)->int:
	var book:Array=s.get("story",Sim.Story.EMPTY)
	if Sim.Story.finished(book): return 6
	# A chosen chapter stays chosen until claimed or the player explicitly
	# retracks. Crossing another town or a nearest-distance boundary is not
	# a new quest selection.
	if preferred>=0 and preferred<7 and not (int(book[preferred])&Sim.Story.CLAIM): return preferred
	var here:=Sim.Land.Sites.nearby(pos) if s.phase=="outpost" else -1
	if here>=0 and not (book[here]&Sim.Story.CLAIM): return here
	var best:=-1
	var score:=INF
	for i in range(7):
		var b:int=book[i]
		if b&Sim.Story.CLAIM: continue
		var rank:=0 if Sim.Story.ready(b,i) else 1 if b else 2 if i==0 or int(s.get("towns",0))&(1<<i) else 3
		var cost:float=rank*100000.+pos.distance_to(Sim.Land.SITES[i])
		if cost<score:
			score=cost
			best=i
	return best

static func unknown(s:Dictionary,i:int)->bool:
	return i>0 and not s.get("story",Sim.Story.EMPTY)[i] and not (int(s.get("towns",0))&(1<<i))

static func story_route(s:Dictionary,pos:Vector3,preferred:=-1,previous:Variant=null)->Dictionary:
	var i:=chapter(s,pos,preferred)
	var goal:=story_step(s,pos,i,previous if i==preferred else null)
	goal["chapter"]=i
	return goal

static func story_step(s:Dictionary,pos:Vector3,i:int,previous:Variant)->Dictionary:
	var story=Sim.Story
	var book:Array=s.get("story",story.EMPTY)
	if book[7]: return dest(null,"Story complete  •  M   Choose a new journey")
	var b:int=book[i]
	var site:Vector3=Sim.Land.SITES[i]
	var guide:Vector3=site+story.GUIDE
	var npc:String=story.Lore.REGIONS[i].npc
	var close:=pos.distance_to(guide)<=Sim.Story.REACH
	if story.finished(book): return dest(guide,"L   Choose the fate of the light" if close else "Return to the Echo at Sanctum Prime")
	if unknown(s,i):
		var clue:=dest(site,"Seek an echo of the Order")
		clue.approximate=true
		return clue
	if story.ready(b,i): return dest(guide,("E   Claim reward from " if close else "Return to ")+npc)
	if not (b&story.TALK): return dest(guide,("E   Speak to " if close else "Find the " if i==0 else "Find ")+npc)
	var fragments:Array=[]
	for j in range(3):
		if not (b&(1<<j)): fragments.append(site+story.SHARDS[j])
	if not fragments.is_empty():
		var shard:Vector3=previous if previous in fragments else nearest(pos,fragments)
		var clue:=dest(shard,"E   Recover memory fragment" if pos.distance_to(shard)<=story.REACH else "Search for a glowing fragment")
		clue.approximate=true
		return clue
	var guards:Array=[]
	for j in range(story.Lore.REGIONS[i].count):
		if not (b&(8<<j)): guards.append(story.home(i,j))
	var target:Vector3=previous if previous in guards else nearest(pos,guards)
	var goal:=dest(target,"1 / 2   Attack the guardian" if pos.distance_to(target)<7 else "Hunt the remaining guardians")
	goal.hostile=true
	goal.approximate=true
	return goal

# A clue is direction, not a precision map pin. At close range the tangible
# landmark/fragment becomes the interaction target. Roads also use only
# broad bearings; their actual destination is reported separately.
static func precision(goal:Dictionary,pos:Vector3)->bool:
	var p:Variant=goal.get("p")
	return p is Vector3 and not goal.get("trail",false) and (not goal.get("approximate",false) or Vector2(p.x-pos.x,p.z-pos.z).length()<=12.)

static func bearing_hint(origin:Vector3,target:Vector3)->String:
	var gap:=Vector2(target.x-origin.x,target.z-origin.z).length()
	var heading:String=["N","NE","E","SE","S","SW","W","NW"][posmod(roundi(atan2(target.x-origin.x,origin.z-target.z)/(PI*.25)),8)]
	return "%s • %s"%[heading,"%d m"%roundi(gap) if gap<1000. else "%.1f km"%(gap*.001)]

static func forge_route(s:Dictionary,pos:Vector3)->Dictionary:
	var best:=Sim.WORKSHOP
	var title_:="Waystation • Renn’s forge"
	if s.get("camp_services",false):
		for i in range(Sim.Camps.POINTS.size()):
			var camp:Vector3=Sim.Camps.POINTS[i]
			var at:Vector3=camp+Sim.Camps.FORGE_OFFSET
			# Nearby or actually surveyed only; do not reveal camps in fog.
			if pos.distance_to(camp)>65. and not Regional.known(s,camp): continue
			if pos.distance_squared_to(at)<pos.distance_squared_to(best):
				best=at
				title_=Sim.Camps.NAMES[i]+" • Trail forge"
	return dest(best,title_)

# Choose only resources advertised to this hero and still required.
static func missing_supply(s:Dictionary,pos:Vector3,need:Array)->Dictionary:
	var candidates:Array=[]
	for cell in s.get("near_herbs",{}):
		if not cell is Vector2i or s.near_herbs[cell]:continue
		var kind:=Sim.Herbs.kind(cell)
		var at:=Sim.Herbs.point(cell)
		if need[kind]>0 and pos.distance_squared_to(at)<=Sim.Herbs.RANGE*Sim.Herbs.RANGE:
			candidates.append({"p":at,"kind":kind,"reach":Sim.Herbs.REACH,"gather":true})
	for drop in s.get("near_loot",{}).values():
		var kind:int=drop.get("kind",Sim.Loot.RESIN)
		if kind not in [Sim.Loot.LEAF,Sim.Loot.RESIN] or need[kind]<=0:continue
		if pos.distance_squared_to(drop.p)<=Sim.Loot.RANGE*Sim.Loot.RANGE:
			candidates.append({"p":drop.p,"kind":kind,"reach":Sim.Loot.REACH,"gather":false})
	# Deterministic tie break: choose the same closest target regardless of
	# packet arrival order. The original journey card and marker are reused.
	var best:Dictionary={}
	for candidate in candidates:
		if best.is_empty():
			best=candidate
			continue
		var a:float=pos.distance_squared_to(candidate.p)
		var b:float=pos.distance_squared_to(best.p)
		if a<b or (a==b and (candidate.p.x<best.p.x or (candidate.p.x==best.p.x and candidate.p.z<best.p.z))):best=candidate
	return best

# Existing healing recipe, using only the receiving hero's acknowledged
# supply packet and locally advertised plant/salvage visibility. No predicted
# spawn or partner's inventory can become a guide target; no action is sent.
static func tonic_route(s:Dictionary,me:Dictionary,stock:Array)->Dictionary:
	if not Sim.Supplies.valid(stock):return dest(null,"Reading your supplies…")
	if stock[2]>0:
		return dest(null,"Tonic ready • 5 when injured")
	var need:Array=[maxi(0,Sim.Supplies.COST[0]-int(stock[0])),maxi(0,Sim.Supplies.COST[1]-int(stock[1]))]
	var count:="Dawnleaf %d/2 • Sunresin %d/1"%[mini(stock[0],2),mini(stock[1],1)]
	if Sim.Supplies.can_brew(stock):
		var goal:=forge_route(s,me.p)
		if me.p.distance_to(goal.p)<=Sim.USE_REACH:goal.line="I   Inventory • Brew tonic"
		goal.detail=count
		return goal
	var best:=missing_supply(s,me.p,need)
	if best.is_empty():
		var missing:String="Dawnleaf or Sunresin" if need[0]>0 and need[1]>0 else Sim.Supplies.NAMES[0 if need[0]>0 else 1]
		var empty:=dest(null,"Explore nearby for "+missing)
		empty.detail=count
		return empty
	var close:bool=me.p.distance_to(best.p)<=best.reach
	var line:="E   Gather " if close and best.gather else "E   Recover " if close else "Find "
	var goal:=dest(best.p,line+Sim.Supplies.NAMES[best.kind])
	goal.approximate=true
	goal.detail=count
	return goal

# First equipment recipes already exist in the authoritative forge. The
# planner only follows personal accepted ownership, currencies and resources.
# Named starter hunts are the existing M destinations, not invented spawn pins.
static func equipment_route(mode:String,s:Dictionary,me:Dictionary,stock:Array)->Dictionary:
	var armor:bool=mode=="armor_recipe"
	var owned:Variant=me.get("armor" if armor else "weapon_choice")
	if not (Sim.Armor.valid(owned) if armor else Sim.Choices.valid(owned)) or not Sim.Supplies.valid(stock):
		return dest(null,"Reading your equipment…")
	if int(owned[0])!=0:
		return dest(null,"Chest piece earned • I to equip" if armor else "Weapon style earned • I to equip")
	if int(me.get("commissions",0))<2:
		return dest(null,"Finish two commissions first • J to track")
	var cost:int=Sim.Armor.ITEMS[1].cost if armor else Sim.Choices.COST[1]
	var resin:int=Sim.Armor.ITEMS[1].resin if armor else Sim.Choices.RESIN[1]
	var aether:int=int(me.get("aether",0))
	var count:="Aether %d/%d • Sunresin %d/%d"%[mini(aether,cost),cost,mini(stock[1],resin),resin]
	var goal:Dictionary
	if aether>=cost and stock[1]>=resin:
		goal=forge_route(s,me.p)
		if me.p.distance_to(goal.p)<=Sim.USE_REACH:goal.line="I   Forge Sunward Vest" if armor else "I   Forge Duelist or Channeler"
	elif stock[1]<resin:
		var best:=missing_supply(s,me.p,[0,resin-int(stock[1])])
		# When Aether is still lacking, collect nearby resin without detours
		# then use an existing low-health starter hunt. No Cinder Crown shortcut.
		if not best.is_empty() and (aether>=cost or me.p.distance_to(best.p)<=15.):
			var close:bool=me.p.distance_to(best.p)<=best.reach
			goal=dest(best.p,("E   Gather Sunresin" if best.gather else "E   Recover Sunresin") if close else "Find Sunresin")
			goal.approximate=true
		elif aether>=cost:
			goal=dest(null,"Explore nearby for Sunresin")
	if goal.is_empty():
		var site:=0 if me.p.distance_squared_to(Sim.HUNTS[0])<=me.p.distance_squared_to(Sim.HUNTS[1]) else 1
		goal=dest(Sim.HUNTS[site],"Hunt for Aether • "+Sim.HUNT_NAMES[site])
		goal.approximate=true
	goal.detail=count
	return goal

# Select only an actionable shelter advertised to this hero. A ready
# packet is personal eligibility; resting includes spectators and claimants.
# No fog disclosure, input, reward prediction or persisted route state.
static func shelter_site(s:Dictionary,me:Dictionary,stock:Array)->int:
	if s.get("phase","")!="outpost" or not Sim.Supplies.valid(stock):return -1
	var best:=-1
	var gap:=INF
	for i in s.get("near_relays",{}):
		var mask:int=s.near_relays[i].mask
		if mask==Sim.Relays.RESTING or stock[Sim.Relays.KINDS[i]]>=Sim.Supplies.LIMITS[Sim.Relays.KINDS[i]]:continue
		var distance:float=me.p.distance_squared_to(Sim.Relays.POINTS[i])
		if distance>Sim.Relays.RANGE*Sim.Relays.RANGE:continue
		if distance<gap or (distance==gap and i<best):
			best=i
			gap=distance
	return best

static func shelter_route(s:Dictionary,me:Dictionary,stock:Array)->Dictionary:
	var site:=shelter_site(s,me,stock)
	if site<0:return dest(null,"No eligible nearby shelter • J to choose another route")
	var state:Dictionary=s.near_relays[site]
	var mask:int=state.mask
	var part:int=Sim.Relays.CACHE
	if mask!=Sim.Relays.READY:
		if mask==0:
			part=Sim.Relays.WEST if me.p.distance_squared_to(Sim.Relays.point(site,Sim.Relays.WEST))<=me.p.distance_squared_to(Sim.Relays.point(site,Sim.Relays.EAST)) else Sim.Relays.EAST
		else:part=Sim.Relays.EAST if mask==1 else Sim.Relays.WEST
	var at:=Sim.Relays.point(site,part)
	var close:bool=me.p.distance_to(at)<=Sim.Relays.REACH
	var line:String=("E   Recover " if close else "Recover your ")+Sim.Supplies.NAMES[Sim.Relays.KINDS[site]] if part==Sim.Relays.CACHE else ("E   Light " if close else "Find ")+("west signal" if part==Sim.Relays.WEST else "east signal")
	var goal:=dest(at,line)
	goal.detail="Each friend lights one post" if mask==0 else "%ds • claim your own cache"%state.seconds if mask==Sim.Relays.READY else "%ds • light the remaining post"%state.seconds
	return goal

static func resolve(mode:String,s:Dictionary,me:Dictionary,preferred:=-1,previous:Variant=null,stock:Array=[])->Dictionary:
	if me.is_empty() or not s.get("realm",false): return {}
	var z:=zone(s.phase)
	if s.get("hub_fault",false): return dest(null,"Realm progression paused")
	if s.get("award_state",0)==2: return dest(null,"Reward storage paused")
	if me.hp<=0: return dest(null,"Downed • regroup or await revive")
	if mode=="story":
		if z!=0: return return_route(s)
		if not s.has("story"): return dest(null,"Reading your progress…")
		return story_route(s,me.p,preferred,previous)
	if mode=="free": return {}
	if mode in ["rescue","river"]:
		if z!=0: return return_route(s)
		if mode=="rescue": return River.rescue(s.get("ray",0),me.p)
		return River.boots(me.glass,me.p,Sim.WORKSHOP,Sim.USE_REACH)
	if mode=="signal_shelter":
		if z!=0:return return_route(s)
		return shelter_route(s,me,stock)
	if mode=="tonic":
		if z!=0:return return_route(s)
		return tonic_route(s,me,stock)
	if mode in ["armor_recipe","weapon_recipe"]:
		if z!=0:return return_route(s)
		return equipment_route(mode,s,me,stock)
	if mode=="forge":
		if z!=0: return return_route(s)
		return forge_route(s,me.p)
	if z==0 and mode=="return": return dest(Sim.WORKSHOP,"Waystation • Renn's forge")
	if mode in ["sun","frost","cinder"]:
		if z!=0: return return_route(s)
		var i:=KEYS.find(mode)-8
		return dest(Sim.HUNTS[i],Sim.HUNT_NAMES[i]+" • Hunt for Aether")
	if mode=="auto" and z==0 and me.p.length()<=23 and Sim.Dial.ready(me.get("glass",0)):
		return dest(Sim.WORKSHOP,"Bring sunweave to Renn")
	if mode=="auto" and z==0 and me.p.length()>23:
		return dest(null,"Free exploration")
	if mode=="auto": mode=["commission","ashglass","convergence","heartwood","tideglass"][z]
	if mode=="return": return return_route(s)
	var wanted:int={"commission":0,"atlas":0,"ashglass":1,"convergence":2,"heartwood":3,"tideglass":4}.get(mode,-1)
	if mode=="atlas":
		if me.atlas==Atlas.COMPLETE: return dest(null,"Echo Atlas complete • Compass equipped")
		wanted=1 if me.atlas>0 and me.atlas<Atlas.READY else 0
		if z in [0,1]:
			if z==0 and wanted==1 and not Sim.discovered(me,1): return dest(Sim.PASSES[1],"Follow the west shore to Ashglass")
			var point:Variant=Atlas.target(me.atlas,s.phase,me.p)
			if point is Vector3: return dest(point,Atlas.objective(me.atlas,s.phase))
			if z==1 and me.atlas==0: return return_route(s)
	if wanted<0: return {}
	if z!=wanted:
		if z!=0: return return_route(s)
		if not Sim.discovered(me,wanted): return dest(Sim.PASSES[wanted],"Explore "+Sim.DIRECTIONS[wanted]+" • "+title(wanted))
		var gate:Vector3=nearest(me.p,[Sim.PORTALS[wanted],Sim.PASSES[wanted]])
		var blocked:bool=s.world_counts[wanted]>=Sim.MAX_PLAYERS or (wanted==2 and s.world_counts[2]>0) or (wanted==1 and not s.field_open) or (wanted==4 and not Reservoir.admitted(s.reservoir_state))
		if wanted==1 and gate==Sim.PASSES[1] and not blocked: return dest(gate,"Walk north through the Ashglass arch")
		return dest(gate,title(wanted)+(" • gate unavailable" if blocked else " • E at gate"))
	match mode:
		"commission":
			# Reveal only nearby or previously surveyed camps, not undiscovered locations.
			var camp:=-1
			var gap:float=me.p.distance_to(Sim.STEWARD)
			if s.get("field_mask",-1)>=0:
				for i in range(Sim.Camps.POINTS.size()):
					var point:Vector3=Sim.Camps.POINTS[i]
					var distance:float=me.p.distance_to(point)
					if distance<gap and (distance<=65. or (distance<=Sim.Camps.RANGE and Regional.known(s,point))):
						camp=i
						gap=distance
			if camp>=0:
				var point:Vector3=Sim.Camps.POINTS[camp]
				var name_:String=Sim.Camps.KEEPERS[camp]
				if not me.commission_active: return dest(point+Sim.Camps.KEEPER_OFFSET,name_+" • Accept commission")
				if me.seal==1: return dest(point+Sim.Camps.KEEPER_OFFSET,name_+" • Deliver seal")
				if me.ore==3: return dest(point+Sim.Camps.FORGE_OFFSET,"Field forge • Shape Conduit Seal")
				var sources:Array=[]
				for n in range(camp*3,camp*3+3):
					if not (s.field_mask&(1<<n)): sources.append(Sim.FieldJobs.point(n))
				if sources.is_empty(): return dest(null,"Veins reforming • Explore off the trail")
				return dest(null,"Find luminous crystal clusters • %d/3"%me.ore)
			if not me.commission_active: return dest(Sim.STEWARD,"Ilyra • accept commission")
			if me.seal==1: return dest(Sim.STEWARD,"Ilyra • deliver seal")
			if me.ore==3: return dest(Sim.WORKSHOP,"Renn • forge the seal")
			var available:Array=[]
			for i in range(Sim.LUMEN_NODES.size()):
				if s.node_cd[i]<=.01: available.append(Sim.LUMEN_NODES[i])
			return dest(null,"Search for luminous crystal clusters • %d/3"%me.ore if not available.is_empty() else "Veins reforming • Explore away from town")
		"ashglass":
			if s.phase in Sim.RESULT_PHASES: return return_route(s)
			var ready:Array=[]
			var pending:Array=[]
			for i in range(Sim.WILD_SITES.size()):
				if (s.wild_attuned&(1<<i))==0:
					pending.append(Sim.WILD_SITES[i])
					if (s.wild_defeated&(1<<i))!=0: ready.append(Sim.WILD_SITES[i])
			return dest(nearest(me.p,ready if not ready.is_empty() else pending),"Restore an unguarded signal" if not ready.is_empty() else "Defeat signal guardians")
		"heartwood":
			if s.frontier_state==Frontier.READY: return dest(Frontier.WARDEN,"Elowen • awaken ward")
			if Frontier.active(s.frontier_state): return dest(closest_enemy(s,me),"Defeat the Colossus" if s.frontier_state==Frontier.BOSS else "Defeat woodland guardians")
			return dest(Frontier.WARDEN,"Ward reforming • wait or return")
		"tideglass":
			if Reservoir.result(s.reservoir_state): return return_route(s)
			if s.reservoir_state==Reservoir.READY: return dest(Reservoir.ENGINEER,"Sola • restore the pumps")
			if s.reservoir_state==Reservoir.BOSS: return dest(closest_enemy(s,me),"Defeat the Custodian")
			if s.guard_mask!=3: return dest(closest_enemy(s,me),"Defeat pump guardians")
			var valves:Array=[]
			for i in range(2):
				if (s.valve_mask&(1<<i))==0: valves.append(Reservoir.VALVES[i])
			return dest(nearest(me.p,valves),"E • operate remaining valve" if s.valve_mask!=0 else "E • operate first valve")
		"convergence":
			if s.phase in Sim.RESULT_PHASES: return return_route(s)
			if s.phase in Sim.RELAY_PHASES:
				var relays:Array=[]
				for i in range(s.link_required):
					if (s.link_mask&(1<<i))==0: relays.append(Sim.RELAYS[i])
				return dest(nearest(me.p,relays),"Stand on an unlinked relay" if not relays.is_empty() else "Hold your relay")
			return dest(closest_enemy(s,me),"Defeat trial foes" if s.phase=="wave" else "Prepare for the next wave")
	return dest(null,"Follow the realm objective")

# Convert only long, non-hostile overland goals into a single trail turn.
# The final objective stays in the snapshot-derived text and is never exposed
# as a chain of GPS pins. Combat targets and local town objectives stay exact.
static func trail_guide(goal:Dictionary,s:Dictionary,me:Dictionary,modern:=true)->Dictionary:
	if goal.is_empty() or s.get("phase","")!="outpost" or me.is_empty(): return goal
	var destination:Variant=goal.get("p")
	if not destination is Vector3 or goal.get("hostile",false): return goal
	if me.p.distance_to(destination)<180.: return goal
	var turn:=Trails.next_waypoint(me.p,destination,modern)
	if turn==destination: return goal
	var guided:=goal.duplicate()
	guided["destination"]=destination
	guided["p"]=turn
	guided["trail"]=true
	guided["detail"]="Follow the trade trail • destination "+bearing_hint(me.p,destination)
	return guided

static func extent(z:int)->Vector2:
	return Sim.REACH if z==0 else Frontier.EXTENT if z==3 else Reservoir.EXTENT if z==4 else Vector2(16,19)

static func features(z:int)->Array:
	match z:
		0:
			var points:Array=[[Sim.STEWARD,"Ilyra",0],[Sim.WORKSHOP,"Forge",0],[Atlas.CARTOGRAPHER,"Vey",1],[Sim.WILDS_GATE,"Ashglass",2],[Sim.TRIAL_GATE,"Trial",2],[Frontier.GATE,"Heartwood",2],[Reservoir.GATE,"Tideglass",2]]
			for p in Sim.LUMEN_NODES: points.append([p,"",3])
			return points
		1:
			var points:Array=[[Sim.WILD_CAMP,"Return",2],[Atlas.SCOUT,"Maelin",0]]
			for i in range(3): points.append([Sim.WILD_SITES[i],"Signal %d"%(i+1),1]); points.append([Atlas.POINTS[i],"",3])
			return points
		2:
			var points:Array=[]
			for i in range(3): points.append([Sim.RELAYS[i],"Relay %d"%(i+1),1])
			return points
		3: return [[Frontier.CAMP,"Return",2],[Frontier.WARDEN,"Elowen",0],[Frontier.CHAMPION,"Colossus",1]]
		4: return [[Reservoir.CAMP,"Return",2],[Reservoir.ENGINEER,"Sola",0],[Reservoir.VALVES[0],"Valve 1",1],[Reservoir.VALVES[1],"Valve 2",1],[Reservoir.CHAMPION,"Custodian",1]]
	return []

static func row_info(mode:String,s:Dictionary,me:Dictionary)->String:
	match mode:
		"story": return "The Eternal Order"
		"free": return "Hide route guidance"
		"rescue": return "Rescue   •   2 Aether"
		"river": return "Fitted" if me.glass&Sim.Dial.BOOTS else "Sunweave   %d / 2"%Sim.Dial.count(me.glass)
		"return": return "Safe hub"
		"commission": return "Optional  •  %d completed"%me.commissions
		"ashglass": return "Optional  •  %d clears"%me.expeditions
		"atlas": return "Compass earned" if me.atlas==Atlas.COMPLETE else "Echoes %d/3"%Atlas.count(me.atlas)
	if mode in ["sun","frost","cinder"]: return "Hunt  •  1 Aether"
	var z:int={"ashglass":1,"convergence":2,"heartwood":3,"tideglass":4}.get(mode,0)
	if z>0 and not Sim.discovered(me,z): return "Explore "+Sim.DIRECTIONS[z]+"  •  uncharted"
	return "%d / 4 inside"%s.world_counts[z]
