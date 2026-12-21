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
const TRIAL_READY_TICKS=160 # eight seconds at the authoritative 20 Hz
var trial_depart_at:=-1
# Bounded same-process field return. Old authorities still understand every
# durable wilderness record; this transient cache never enters a save or RPC.
const LOCAL_RETURN_TICKS=2400 # 120 seconds of authoritative simulation
const RETURN_CLOCKS=["basic","power","heal","dodge","invuln","hub_cd","recall_combat","recall_request","travel_lock"]
var local_returns:Dictionary={}
const ReservoirSim=preload("res://realm_reservoir_sim.gd")
const FrontierSim=preload("res://realm_frontier_sim.gd")
const Survey=preload("res://realm_survey.gd")
var survey:=Survey.new()
var personal:Dictionary={}
var zones:Array=[]
var residents:Dictionary={}
var players:Dictionary={}
var pending_travel:Dictionary={}
var tick:=0
var invalid:=0
var capacity_denied:=0
var hub_fault:=false
var result_award:Callable
var recall_reply:Callable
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
		if i==HUB: zone.realm_recall=request_recall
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
	personal[id]=Survey.new()
	return true

func apply_profile(p:Dictionary,profile:Dictionary):
	zones[zone_of(p.id)].apply_profile(p,profile)

func save_trail(id:int):
	if zone_of(id)!=HUB or personal[id].path.is_empty(): return
	if not personal[id].observe({id:players[id]},id,true):
		hub_fault=true
		push_error("Wilderness checkpoint failed. Previous complete record retained.")

func remember_local_return(id:int):
	var p:Dictionary=players[id]
	var owner:String=str(p.get("commission_owner",""))
	if owner.is_empty(): return
	local_returns.erase(owner)
	# Outer wilderness keeps its existing durable checkpoint, including
	# Tidewatch's safe hearth on a cold/expired return. For a short live
	# reconnect, the entire original basin (including Tidewatch) uses the
	# same exact position and cooldown continuity. Never reinsert downed heroes.
	if p.hp<=0 or hub_fault: return
	var location:=zone_of(id)
	if location==FIELD:
		# Ashglass only: a living authenticated companion must be present
		# in this run. No seat reservation or offline result participation.
		var field:RefCounted=zones[FIELD]
		if field.phase!="wilds" or field.award_state!=0 or pending_travel.get(id,-1)==HUB: return
		var witnesses:Dictionary={}
		for other in field.players.values():
			var witness:String=str(other.get("commission_owner",""))
			if other.id!=id and other.hp>0 and not witness.is_empty():witnesses[other.id]=witness
		if witnesses.is_empty():return
		var field_clocks:Dictionary={}
		for key in RETURN_CLOCKS:field_clocks[key]=p[key]
		local_returns[owner]={"zone":FIELD,"run":field.run_number,"witnesses":witnesses,"tick":tick,"p":p.p,"yaw":p.yaw,"hp":p.hp,"clocks":field_clocks,"field_contrib":p.field_contrib}
		return
	if location!=HUB or Sim.Land.Wild.edge(p.p)>.02: return
	var clocks:Dictionary={}
	for key in RETURN_CLOCKS: clocks[key]=p[key]
	# Ordinary hunts and story guardian participation are server evidence,
	# not an input replay.
	# Leave no ghost contributor on the live foe; rebind only if the
	# authenticated hero returns before that very encounter resolves/resets.
	var hunts:Dictionary={}
	var hub:RefCounted=zones[HUB]
	for e in hub.foes.values():
		if e.has("champion") or not e.alert or e.hp<=0 or not e.contributors.has(id) or p.p.distance_to(e.home)>hub.hunt_leash(e): continue
		hunts[e.id]={"reset":int(e.get("reset_tick",-1)),"direct":bool(e.contributors[id])}
	# Courier stage and its original absolute deadline may return only with
	# this same safe field position. Never restart or extend a timer.
	var dispatch:Dictionary=Sim.Dispatch.current(p,hub.tick).duplicate()
	local_returns[owner]={"tick":tick,"p":p.p,"yaw":p.yaw,"hp":p.hp,"clocks":clocks,"hunts":hunts,"dispatch":dispatch}

func resume_local_return(id:int)->bool:
	if zone_of(id)!=HUB or not players.has(id): return false
	var p:Dictionary=players[id]
	var owner:String=str(p.get("commission_owner",""))
	if owner.is_empty(): return false
	var hub:RefCounted=zones[HUB]
	# Completed claims are independent of positional return eligibility.
	# Even a downed, outer-world or long-absent hero cannot reset a receipt.
	hub.restore_dispatch_rest(p)
	if not local_returns.has(owner): return false
	var saved:Dictionary=local_returns[owner]
	local_returns.erase(owner) # One authenticated admission consumes it.
	var elapsed:=tick-int(saved.tick)
	if elapsed<0 or elapsed>=LOCAL_RETURN_TICKS or hub_fault: return false
	if int(saved.get("zone",HUB))==FIELD:
		var field:RefCounted=zones[FIELD]
		if field.phase!="wilds" or field.award_state!=0 or field.run_number!=saved.run or not has_room(FIELD):return false
		# Require a still-connected original companion, not merely a peer
		# number recycled by a different account. A new run or finished
		# fight cannot inherit contribution, even with the same roster.
		var witnessed:=false
		for peer_id in saved.witnesses:
			var other:Dictionary=field.players.get(peer_id,{})
			if not other.is_empty() and other.hp>0 and other.get("commission_owner","")==saved.witnesses[peer_id]:
				witnessed=true
				break
		if not witnessed or not transfer(id,FIELD):return false
		p.field_contrib=bool(saved.field_contrib)
	p.p=saved.p
	p.fx=p.p
	p.yaw=saved.yaw
	p.hp=minf(p.max_hp,float(saved.hp))
	# Only time actually elapsed on the authority may run down cooldowns.
	# Fresh input sequence, movement, targeting and casts remain fresh:
	# a socket cannot replay an old attack or held movement.
	for key in RETURN_CLOCKS: p[key]=maxf(0.,float(saved.clocks[key])-elapsed*Sim.TICK)
	# Expedition returns restore exactly the earned contribution flag
	# but not queued inputs, casts, transient effects, or an award.
	if int(saved.get("zone",HUB))==FIELD:return true
	var dispatch:Dictionary=saved.get("dispatch",{})
	if int(dispatch.get("until",0))>hub.tick:
		p.dispatch=dispatch.duplicate()
	for foe_id in saved.hunts:
		if not hub.foes.has(foe_id): continue
		var e:Dictionary=hub.foes[foe_id]
		var mark:Dictionary=saved.hunts[foe_id]
		# A dead/despawned/reset foe is a different fight. Champion
		# counters must always be earned again on the live peer.
		if e.has("champion") or not e.alert or e.hp<=0 or int(e.get("reset_tick",-1))!=mark.reset or p.p.distance_to(e.home)>hub.hunt_leash(e): continue
		e.contributors[id]=mark.direct
	return true

func forget_local_return(owner:String):
	local_returns.erase(owner)
	# A deleted hero cannot be used as a continuous expedition witness.
	for saved in local_returns.values():
		for peer_id in saved.get("witnesses",{}).keys():
			if saved.witnesses[peer_id]==owner:saved.witnesses.erase(peer_id)

func drop_field_witness(id:int):
	# A real departure invalidates this peer as witness, even if the
	# same account later re-enters the still-running expedition.
	for saved in local_returns.values():
		if saved.has("witnesses"):saved.witnesses.erase(id)

func remove_player(id:int):
	var zone:=zone_of(id)
	if zone<0: return
	remember_local_return(id)
	if zone==FIELD:drop_field_witness(id)
	save_trail(id)
	residents.erase(id)
	personal.erase(id)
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

# Only the queued, validated action can reach this callback. Choose from
# the personal discovery mask, never the shared survey or client coordinates.
func request_recall(id:int):
	var result:=Sim.Recall.UNAVAILABLE
	if not hub_fault and zone_of(id)==HUB and players.has(id):
		var p:Dictionary=players[id]
		var zone:RefCounted=zones[HUB]
		if p.hp>0 and p.travel_lock<=0:
			var target:=Sim.Recall.destination(p.p,personal[id].towns)
			var arrival:=Sim.Recall.hearth(target,p.slot)
			if p.p.distance_to(arrival)<8.:
				result=Sim.Recall.ALREADY
			elif p.recall_combat>0 or zone.foes.values().any(func(e):return e.hp>0 and p.p.distance_to(e.p)<Sim.Recall.SAFE_DISTANCE):
				result=Sim.Recall.DANGER
			else:
				var old:Vector3=p.p
				p.p=arrival
				# Commit the actual destination before telling the client.
				if personal[id].observe({id:p},id,true):
					p.move=Vector2.ZERO
					p.fx=p.p
					p.travel_lock=.5
					Sim.Counter.clear(p)
					Sim.Dispatch.cancel(p)
					p.trial_opted=false
					pending_travel.erase(id)
					result=target
				else:
					p.p=old
					hub_fault=true
	if recall_reply.is_valid(): recall_reply.call(id,result)

func has_room(destination:int)->bool:
	return destination>=0 and destination<zones.size() and zones[destination].players.size()<zones[destination].capacity

func request_travel(id:int,destination:int):
	if hub_fault or not players.has(id): return
	var source:=zone_of(id)
	var p:Dictionary=players[id]
	if p.travel_lock>0: return
	if source==HUB:
		if not Sim.entrance(p,destination): return
		# Combat destinations retain bounded groups. The actual transfer
		# rechecks this at commit, since several requests can share a tick.
		if destination in [FIELD,FRONTIER,RESERVOIR] and not has_room(destination):
			capacity_denied+=1
			return
		if destination==RESERVOIR and Sim.Reservoir.admitted(zones[RESERVOIR].reservoir_state):
			pending_travel[id]=RESERVOIR
		elif destination==FRONTIER:
			pending_travel[id]=FRONTIER
		elif destination==FIELD:
			if zones[FIELD].phase not in Sim.RESULT_PHASES: pending_travel[id]=FIELD
		elif destination==TRIAL and zones[TRIAL].players.is_empty():
			# A voluntary, bounded departure window. Nearby spectators are
			# not members and cannot hold the cohort hostage.
			if p.trial_opted:
				p.trial_opted=false
				if ready_trial().is_empty(): trial_depart_at=-1
			elif ready_trial().size()<Sim.MAX_PLAYERS:
				if ready_trial().is_empty(): trial_depart_at=tick+TRIAL_READY_TICKS
				p.trial_opted=true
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

# A foot crossing changes simulation ownership without replacing the hero.
# Reset area participation like other travel, but carry movement, health and
# cooldowns through the opening so crossing cannot refresh abilities.
func cross_rim(id:int,destination:int)->bool:
	var p:Dictionary=players[id]
	var entering:=destination==FIELD
	var local:Vector3=p.p-Sim.VERGE if entering else p.p
	var movement_state:Dictionary={}
	for key in ["yaw","move","hp","basic","power","heal","dodge","invuln","hub_cd"]:
		movement_state[key]=p[key]
	if not transfer(id,destination): return false
	p.merge(movement_state,true)
	p.p=Vector3(local.x,0,Sim.LIP-.6) if entering else Sim.VERGE+Vector3(local.x,0,Sim.LIP+.6)
	p.fx=p.p
	p.travel_lock=.18
	return true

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
	if source==FIELD:drop_field_witness(id)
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
	if tick%20==0:
		for owner in local_returns.keys():
			if tick-int(local_returns[owner].tick)>=LOCAL_RETURN_TICKS: local_returns.erase(owner)
	for i in range(5):
		# A failed durable write anywhere freezes every simulation before
		# another zone can award or advance a result.
		if hub_fault: break
		var zone:RefCounted=zones[i]
		zone.hub_fault=hub_fault
		zone.step()
		if i==HUB and not hub_fault:
			if not survey.observe(zone.players): hub_fault=true
			for id in zone.players:
				if not hub_fault and not personal[id].observe({id:zone.players[id]},id): hub_fault=true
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
		if current==HUB and destination==RESERVOIR and Sim.Reservoir.admitted(zones[RESERVOIR].reservoir_state) and Sim.entrance(players[id],destination):
			transfer(id,destination)
		elif current==HUB and destination==FRONTIER and Sim.entrance(players[id],destination):
			transfer(id,destination)
		elif current==HUB and destination==FIELD and zones[FIELD].phase not in Sim.RESULT_PHASES and Sim.entrance(players[id],destination):
			if zones[HUB].walking_across(players[id]): cross_rim(id,FIELD)
			else: transfer(id,destination)
		elif destination==HUB and current>HUB:
			var zone:RefCounted=zones[current]
			var p:Dictionary=players[id]
			if current==FIELD and zone.walking_across(p):
				cross_rim(id,HUB)
				continue
			if (zone.phase in Sim.RESULT_PHASES and zone.award_state!=2) or (current==FIELD and zone.phase=="wilds" and (p.hp<=0 or p.p.distance_to(Sim.WILD_CAMP)<=Sim.WILD_RETREAT_REACH)) or (current==FRONTIER and p.hp>0 and p.p.distance_to(Sim.Frontier.CAMP)<=Sim.Frontier.CAMP_REACH) or (current==RESERVOIR and zone.award_state!=2 and (Sim.Reservoir.result(zone.reservoir_state) or (p.hp>0 and p.p.distance_to(Sim.Reservoir.CAMP)<=Sim.Reservoir.CAMP_REACH))):
				transfer(id,HUB)
	pending_travel.clear()
	depart_trial()

func ready_trial()->Array:
	return zones[HUB].players.values().filter(func(p):return p.trial_opted and p.travel_lock<=0 and Sim.entrance(p,TRIAL))

func depart_trial():
	# No durable queue, timer or implicit admission. Eligibility is checked
	# again on the actual departure tick, after movement and other transfers.
	if not zones[TRIAL].players.is_empty():
		trial_depart_at=-1
		for p in zones[HUB].players.values(): p.trial_opted=false
		return
	var cohort:=ready_trial()
	if cohort.is_empty():
		trial_depart_at=-1
		return
	if trial_depart_at<0: trial_depart_at=tick+TRIAL_READY_TICKS
	if tick<trial_depart_at: return
	trial_depart_at=-1
	# Admission never exceeds capacity even if a caller bypasses the ready
	# toggle (e.g. a stale internal flag); fail closed and clear those flags.
	if cohort.size()>Sim.MAX_PLAYERS:
		for p in cohort: p.trial_opted=false
		return
	for p in cohort: transfer(p.id,TRIAL)
	zones[TRIAL].reset_trial()
	for p in zones[TRIAL].players.values(): p.ready=true

func snapshot_for(id:int)->Dictionary:
	var zone:=zone_of(id)
	if zone<0: return {}
	var result:Dictionary=zones[zone].snapshot()
	result.tick=tick
	result.world_counts=counts()
	if zone==HUB:
		result.foes=Sim.Story.visible(result.foes,players[id].p)
		result.node_cd=zones[HUB].node_timers(players[id])
		result.field_mask=zones[HUB].field_mask(players[id])
	result.chart=personal[id].rows.duplicate()
	result.broad=personal[id].broad.duplicate()
	result.provinces=personal[id].provinces
	result.towns=personal[id].towns
	result.reservoir_state=zones[RESERVOIR].reservoir_state
	result.field_open=not hub_fault and zones[FIELD].phase not in Sim.RESULT_PHASES
	result.hub_fault=hub_fault
	return result

func snapshot()->Dictionary:
	var result:Dictionary=zones[HUB].snapshot()
	result.tick=tick
	result.world_counts=counts()
	result.chart=survey.rows.duplicate()
	result.provinces=survey.provinces
	result.reservoir_state=zones[RESERVOIR].reservoir_state
	result.field_open=not hub_fault and zones[FIELD].phase not in Sim.RESULT_PHASES
	result.hub_fault=hub_fault
	return result

func close():
	if not zones.is_empty(): zones[HUB].ray.award=Callable()
	for id in players: save_trail(id)
	for zone in zones:
		zone.realm_travel=Callable()
		zone.realm_recall=Callable()
		zone.realm_transact=Callable()
	result_award=Callable()
	recall_reply=Callable()
	realm_transact=Callable()
	zones.clear()
	players.clear()
	residents.clear()
	personal.clear()
	local_returns.clear()
	pending_travel.clear()
