extends RefCounted
## Client-only route guidance. All targets derive from accepted realm snapshots
## and shared gameplay coordinates. It cannot travel, claim a reward or send E.
const Sim=preload("res://trial_sim.gd")
const Atlas=preload("res://realm_atlas.gd")
const Frontier=preload("res://realm_frontier.gd")
const Reservoir=preload("res://realm_reservoir.gd")
const KEYS=["auto","commission","atlas","ashglass","convergence","heartwood","tideglass","return","sun","frost","cinder"]
const NAMES=["Current objective","Lumen Commission","Echo Atlas","Ashglass Verge","Convergence Trial","Heartwood Frontier","Tideglass Reservoir","Return to Waystation"]+Sim.HUNT_NAMES
const COLORS=[Color("#b4dfed"),Color("#efcb90"),Color("#9ae7dd"),Color("#ecaa76"),Color("#c0b0f7"),Frontier.COLOR,Reservoir.COLOR,Color("#b6d5e0")]+Sim.HUNT_COLORS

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

static func resolve(mode:String,s:Dictionary,me:Dictionary)->Dictionary:
	if me.is_empty() or not s.get("realm",false): return {}
	var z:=zone(s.phase)
	if s.get("hub_fault",false): return dest(null,"Realm progression paused")
	if s.get("award_state",0)==2: return dest(null,"Reward storage paused")
	if me.hp<=0: return dest(null,"Downed • regroup or await revive")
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
			if not me.commission_active: return dest(Sim.STEWARD,"Ilyra • accept commission")
			if me.seal==1: return dest(Sim.STEWARD,"Ilyra • deliver seal")
			if me.ore==3: return dest(Sim.WORKSHOP,"Renn • forge the seal")
			var available:Array=[]
			for i in range(Sim.LUMEN_NODES.size()):
				if s.node_cd[i]<=.01: available.append(Sim.LUMEN_NODES[i])
			return dest(nearest(me.p,available if not available.is_empty() else Sim.LUMEN_NODES),"Gather Lumenstone %d/3"%me.ore if not available.is_empty() else "Lumenstone reforming • wait")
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
		"auto": return "Follows local objectives"
		"return": return "Safe hub"
		"commission": return "Ward • +%d HP"%Sim.ward_bonus(me.commissions)
		"atlas": return "Compass earned" if me.atlas==Atlas.COMPLETE else "Echoes %d/3"%Atlas.count(me.atlas)
	if mode in ["sun","frost","cinder"]: return "Hunt  •  1 Aether"
	var z:int={"ashglass":1,"convergence":2,"heartwood":3,"tideglass":4}.get(mode,0)
	if z>0 and not Sim.discovered(me,z): return "Explore "+Sim.DIRECTIONS[z]+"  •  uncharted"
	return "%d / 4 inside"%s.world_counts[z]
