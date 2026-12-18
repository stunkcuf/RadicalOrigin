extends RefCounted
## Dedicated realm router. Each location has an independent authoritative
## simulation. A peer is resident in exactly one; only that zone is replicated.
## No client RPC accepts a zone, position, reward, or another player's identity.
const Sim=preload("res://trial_sim.gd")
const HUB=Sim.HUB_ZONE
const FIELD=Sim.FIELD_ZONE
const TRIAL=Sim.TRIAL_ZONE
const FRONTIER=Sim.FRONTIER_ZONE
const RESERVOIR=Sim.RESERVOIR_ZONE
const ReservoirSim=preload("res://realm_reservoir_sim.gd")
const FrontierSim=preload("res://realm_frontier_sim.gd")
var zones:Array=[]
var residents:Dictionary={}
var players:Dictionary={}
var pending_travel:Dictionary={}
var tick:=0
var invalid:=0
var capacity_denied:=0
var hub_fault:=false
var result_award:Callable
var realm_transact:Callable:
	set(value):
		realm_transact=value
		zones[HUB].realm_transact=value
		zones[FIELD].realm_transact=value
var rejected:int:
	get:
		var total:=invalid
		for zone in zones: total+=int(zone.rejected)
		return total

func _init():
	for i in range(5):
		var zone:RefCounted=FrontierSim.new() if i==FRONTIER else ReservoirSim.new() if i==RESERVOIR else Sim.new()
		zone.realm=true
		zone.managed=true
		zone.capacity=Sim.REALM_CAPACITY if i==HUB else Sim.MAX_PLAYERS
		zone.phase="frontier" if i==FRONTIER else "reservoir" if i==RESERVOIR else "outpost"
		zone.realm_travel=request_travel
		zones.append(zone)

func zone_of(id:int)->int:
	return int(residents.get(id,-1))

func counts()->Array[int]:
	return [zones[HUB].players.size(),zones[FIELD].players.size(),zones[TRIAL].players.size(),zones[FRONTIER].players.size(),zones[RESERVOIR].players.size()]

func add_player(id:int,name_:String,people:int,style:int)->bool:
	if players.size()>=Sim.REALM_CAPACITY or players.has(id) or hub_fault: return false
	if not zones[HUB].add_player(id,name_,people,style): return false
	players[id]=zones[HUB].players[id]
	residents[id]=HUB
	return true

func apply_profile(p:Dictionary,profile:Dictionary):
	zones[zone_of(p.id)].apply_profile(p,profile)

func remove_player(id:int):
	var zone:=zone_of(id)
	if zone<0: return
	residents.erase(id)
	players.erase(id)
	pending_travel.erase(id)
	zones[zone].remove_player(id)
	if zone==FIELD: zones[FIELD].resize_wilds()

func movement(id:int,seq:int,dir:Vector2)->bool:
	var zone:=zone_of(id)
	if zone<0 or hub_fault: invalid+=1;return false
	return zones[zone].movement(id,seq,dir)

func action(id:int,seq:int,code:int)->bool:
	var zone:=zone_of(id)
	if zone<0 or hub_fault: invalid+=1;return false
	return zones[zone].action(id,seq,code)

func has_room(destination:int)->bool:
	return destination>=0 and destination<zones.size() and zones[destination].players.size()<zones[destination].capacity

func request_travel(id:int,destination:int):
	if hub_fault or not players.has(id): return
	var source:=zone_of(id)
	var p:Dictionary=players[id]
	if p.travel_lock>0: return
	if source==HUB:
		# Combat destinations retain bounded groups. The actual transfer
		# rechecks this at commit, since several requests can share a tick.
		if destination in [FIELD,FRONTIER,RESERVOIR] and not has_room(destination):
			capacity_denied+=1
			return
		if destination==RESERVOIR and p.p.distance_to(Sim.Reservoir.GATE)<=Sim.Reservoir.GATE_REACH and Sim.Reservoir.admitted(zones[RESERVOIR].reservoir_state):
			pending_travel[id]=RESERVOIR
		elif destination==FRONTIER and p.p.distance_to(Sim.Frontier.GATE)<=Sim.Frontier.GATE_REACH:
			pending_travel[id]=FRONTIER
		elif destination==FIELD and p.p.distance_to(Sim.WILDS_GATE)<=Sim.GATE_REACH:
			if zones[FIELD].phase not in Sim.RESULT_PHASES: pending_travel[id]=FIELD
		elif destination==TRIAL and p.p.distance_to(Sim.TRIAL_GATE)<=Sim.GATE_REACH and zones[TRIAL].players.is_empty():
			# Gate cohort, not realm-wide party: every hero in the ring opts in.
			p.trial_opted=not p.trial_opted
	elif destination==HUB:
		var zone:RefCounted=zones[source]
		if zone.phase in Sim.RESULT_PHASES and zone.award_state!=2:
			pending_travel[id]=HUB
		elif source==RESERVOIR and zone.award_state!=2 and (Sim.Reservoir.result(zone.reservoir_state) or (p.hp>0 and p.p.distance_to(Sim.Reservoir.CAMP)<=Sim.Reservoir.CAMP_REACH)):
			pending_travel[id]=HUB
		elif source==FRONTIER and p.hp>0 and p.p.distance_to(Sim.Frontier.CAMP)<=Sim.Frontier.CAMP_REACH:
			pending_travel[id]=HUB
		elif source==FIELD and zone.phase=="wilds" and (p.hp<=0 or p.p.distance_to(Sim.WILD_CAMP)<=Sim.WILD_RETREAT_REACH):
			pending_travel[id]=HUB

func transfer(id:int,destination:int)->bool:
	# Called only after all simulations have completed their tick. Never mutate
	# the renderer's roster or another zone during action iteration.
	if not players.has(id): return false
	var source:=zone_of(id)
	if source==destination or source<0: return false
	if not has_room(destination):
		capacity_denied+=1
		return false
	var p:Dictionary=players[id]
	var target:RefCounted=zones[destination]
	var empty:bool=target.players.is_empty()
	zones[source].remove_player(id)
	target.receive_player(p)
	residents[id]=destination
	if source==FIELD: zones[FIELD].resize_wilds()
	if destination==FIELD:
		if empty: target.start_wilds()
		else: target.resize_wilds()
	return true

func step():
	tick+=1
	for i in range(5):
		# A failed durable write anywhere freezes every simulation before
		# another zone can award or advance a result.
		if hub_fault: break
		var zone:RefCounted=zones[i]
		zone.hub_fault=hub_fault
		zone.step()
		# Commit result before any residents can see or leave its victory.
		if not hub_fault and i!=HUB and result_award.is_valid() and (zone.phase in ["victory","wilds_victory"] or (i==FRONTIER and zone.frontier_state==Sim.Frontier.VICTORY) or (i==RESERVOIR and zone.reservoir_state==Sim.Reservoir.VICTORY)) and zone.award_state==0:
			result_award.call(i,zone)
	if hub_fault:
		for zone in zones:
			zone.hub_fault=true
			for p in zone.players.values():
				p.move=Vector2.ZERO
				p.queued=[]
		pending_travel.clear()
		return
	for id in pending_travel.keys():
		var destination:int=pending_travel[id]
		var current:=zone_of(id)
		if current==HUB and destination==RESERVOIR and Sim.Reservoir.admitted(zones[RESERVOIR].reservoir_state) and players[id].p.distance_to(Sim.Reservoir.GATE)<=Sim.Reservoir.GATE_REACH:
			transfer(id,destination)
		elif current==HUB and destination==FRONTIER and players[id].p.distance_to(Sim.Frontier.GATE)<=Sim.Frontier.GATE_REACH:
			transfer(id,destination)
		elif current==HUB and destination==FIELD and zones[FIELD].phase not in Sim.RESULT_PHASES and players[id].p.distance_to(Sim.WILDS_GATE)<=Sim.GATE_REACH:
			transfer(id,destination)
		elif destination==HUB and current>HUB:
			var zone:RefCounted=zones[current]
			var p:Dictionary=players[id]
			if (zone.phase in Sim.RESULT_PHASES and zone.award_state!=2) or (current==FIELD and zone.phase=="wilds" and (p.hp<=0 or p.p.distance_to(Sim.WILD_CAMP)<=Sim.WILD_RETREAT_REACH)) or (current==FRONTIER and p.hp>0 and p.p.distance_to(Sim.Frontier.CAMP)<=Sim.Frontier.CAMP_REACH) or (current==RESERVOIR and zone.award_state!=2 and (Sim.Reservoir.result(zone.reservoir_state) or (p.hp>0 and p.p.distance_to(Sim.Reservoir.CAMP)<=Sim.Reservoir.CAMP_REACH))):
				transfer(id,HUB)
	pending_travel.clear()
	# Only the physically present opted-in cohort transfers. Other waystation
	# residents and Ashglass adventurers continue on their own clocks.
	if zones[TRIAL].players.is_empty():
		var cohort:Array=[]
		for p in zones[HUB].players.values():
			if p.p.distance_to(Sim.TRIAL_GATE)<=Sim.GATE_REACH: cohort.append(p)
		if not cohort.is_empty() and cohort.size()<=Sim.MAX_PLAYERS and cohort.all(func(p):return p.trial_opted and p.travel_lock<=0):
			for p in cohort: transfer(p.id,TRIAL)
			zones[TRIAL].reset_trial()
			for p in zones[TRIAL].players.values(): p.ready=true

func snapshot_for(id:int)->Dictionary:
	var zone:=zone_of(id)
	if zone<0: return {}
	var result:Dictionary=zones[zone].snapshot()
	result.tick=tick
	result.world_counts=counts()
	result.reservoir_state=zones[RESERVOIR].reservoir_state
	result.field_open=not hub_fault and zones[FIELD].phase not in Sim.RESULT_PHASES
	result.hub_fault=hub_fault
	return result

func snapshot()->Dictionary:
	var result:Dictionary=zones[HUB].snapshot()
	result.tick=tick
	result.world_counts=counts()
	result.reservoir_state=zones[RESERVOIR].reservoir_state
	result.field_open=not hub_fault and zones[FIELD].phase not in Sim.RESULT_PHASES
	result.hub_fault=hub_fault
	return result

func close():
	for zone in zones:
		zone.realm_travel=Callable()
		zone.realm_transact=Callable()
	result_award=Callable()
	realm_transact=Callable()
	zones.clear()
	players.clear()
	residents.clear()
	pending_travel.clear()
