extends "res://trial_sim.gd"
## A shared two-chamber dungeon with a physically locked floodgate.
## Both valves must be operated within the pressure window. Clear credit
## requires actual damage/support or a successful valve operation.
var reservoir_state:=Reservoir.READY
var valve_mask:=0
var guard_mask:=0
var valve_time:=0.0

func _init():
	realm=true
	managed=true
	phase="reservoir"

func receive_player(p:Dictionary):
	super.receive_player(p)
	p.p=Reservoir.CAMP+Vector3(-3.9+float(p.slot)*2.6,0,1.0)
	p.fx=p.p
	p.valve_operator=false
	rescale()

func remove_player(id:int):
	super.remove_player(id)
	if players.is_empty():
		phase="reservoir"
		reservoir_state=Reservoir.READY
		valve_mask=0
		guard_mask=0
		valve_time=0
		countdown=0
		award_state=0
	else: rescale()

func walk(p:Vector3,delta:Vector3,radius:=.55)->Vector3:
	var dest:=p+delta
	dest.x=clampf(dest.x,-Reservoir.EXTENT.x+radius,Reservoir.EXTENT.x-radius)
	dest.z=clampf(dest.z,-Reservoir.EXTENT.y+radius,Reservoir.EXTENT.y-radius)
	if reservoir_state in [Reservoir.READY,Reservoir.PUMPS]:
		dest.z=maxf(dest.z,Reservoir.FLOOD_Z+radius+.25)
	for ob in Reservoir.COLUMNS:
		if dest.distance_to(ob)<1.05+radius: return p
	return dest

func nearest_foe(p:Vector3,reach:float)->Dictionary:
	if Reservoir.safe(p) or not Reservoir.active(reservoir_state) or (reservoir_state==Reservoir.BOSS and p.z>Reservoir.FLOOD_Z): return {}
	return super.nearest_foe(p,reach)

func combat_line_clear(origin:Vector3,target:Vector3)->bool:
	return Target.clear_line(origin,target,Reservoir.COLUMNS,1.05)

func nearest_player(pos:Vector3)->Dictionary:
	var target:Dictionary={}
	for p in players.values():
		if p.hp<=0 or Reservoir.safe(p.p) or (reservoir_state==Reservoir.BOSS and p.p.z>Reservoir.FLOOD_Z): continue
		if target.is_empty() or p.p.distance_to(pos)<target.p.distance_to(pos): target=p
	return target

func rescale():
	if not Reservoir.active(reservoir_state): return
	var factor:=1.0+float(maxi(0,players.size()-1))*.32
	for e in foes.values():
		var fraction:float=e.hp/e.max_hp
		e.max_hp=e.base_hp*factor
		e.hp=e.max_hp*fraction

func summon(profile:Dictionary,pos:Vector3,base:float,site:int):
	var id:=next_enemy
	next_enemy+=1
	var hp_:float=base*(1.0+float(maxi(0,players.size()-1))*.32)
	foes[id]={"id":id,"profile":profile,"p":pos,"home":pos,"site":site,"base_hp":base,"hp":hp_,"max_hp":hp_,"yaw":PI,"cast":{},"wind":0.0,"cd":.8,"sequence":0}

func begin_event():
	if reservoir_state!=Reservoir.READY or players.is_empty() or hub_fault: return
	run_number+=1
	reservoir_state=Reservoir.PUMPS
	award_state=0
	countdown=Reservoir.EVENT_TIME
	valve_mask=0
	guard_mask=0
	valve_time=0
	for p in players.values():
		p.field_contrib=false
		p.valve_operator=false
		p.hits=0
		p.revives=0
	for i in range(2):
		summon(Combat.profile(0,i),Reservoir.HOMES[i],112.0+float(i)*12, i)

func finish_event(success:bool):
	reservoir_state=Reservoir.VICTORY if success else Reservoir.FAILED
	foes.clear()
	valve_time=0
	countdown=Reservoir.RESULT_TIME

func enemy_damage(e:Dictionary,amount:float,p:Dictionary,_counter_hit:=false):
	if not Reservoir.active(reservoir_state) or Reservoir.safe(p.p) or not foes.has(e.id) or (reservoir_state==Reservoir.BOSS and p.p.z>Reservoir.FLOOD_Z): return
	p.field_contrib=true
	var before:float=e.hp
	e.hp=maxf(0,e.hp-amount*Kit.damage_multiplier(sigil_bonus(p.expeditions)+Gear.damage(p.relic)+Armor.damage(p)))
	record_damage(p,before,e.hp)
	p.hits+=1
	if e.hp<=0:
		if reservoir_state==Reservoir.PUMPS: guard_mask|=1<<int(e.site)
		foes.erase(e.id)

func hit_player(p:Dictionary,amount:float):
	if not Reservoir.safe(p.p): super.hit_player(p,amount)

func contribution_active()->bool:
	return Reservoir.active(reservoir_state)

func perform(p:Dictionary,code:int):
	if p.travel_lock>0 or hub_fault: return
	if Reservoir.result(reservoir_state):
		if code==5 and award_state!=2: realm_travel.call(p.id,HUB_ZONE)
		return
	if code!=5:
		if Reservoir.safe(p.p) and Target.skill(code) in [1,2,Kit.ALTERNATE]: return
		super.perform(p,code)
		return
	if p.hub_cd>0: return
	p.hub_cd=.30
	if p.hp<=0:
		p.p=Reservoir.CAMP+Vector3(-3.9+float(p.slot)*2.6,0,1.0)
		p.hp=p.max_hp
		Counter.clear(p)
		p.move=Vector2.ZERO
		p.queued=[]
		p.field_contrib=false
		p.valve_operator=false
		p.travel_lock=1.0
		p.invuln=2.0
		p.action=0
		return
	for other in players.values():
		if other.id!=p.id and other.hp<=0 and p.p.distance_to(other.p)<=3.0:
			other.hp=other.max_hp*.4
			Counter.clear(other)
			other.invuln=2.5
			p.revives+=1
			if Reservoir.active(reservoir_state) and not Reservoir.safe(p.p): p.field_contrib=true
			p.action=5
			p.action_id+=1
			p.fx=other.p
			return
	if p.p.distance_to(Reservoir.CAMP)<=Reservoir.CAMP_REACH:
		realm_travel.call(p.id,HUB_ZONE)
		return
	if reservoir_state==Reservoir.READY and p.p.distance_to(Reservoir.ENGINEER)<=Reservoir.USE_REACH:
		begin_event()
		p.action=5
		p.action_id+=1
		p.fx=Reservoir.ENGINEER
		return
	var index:=Reservoir.valve_index(p.p)
	if reservoir_state!=Reservoir.PUMPS or index<0 or guard_mask!=3 or (valve_mask&(1<<index))!=0: return
	valve_mask|=1<<index
	p.action=5
	p.action_id+=1
	p.fx=Reservoir.VALVES[index]
	if valve_mask==3:
		# Both operations occurred within the pressure window. Commit the
		# physical gate change before creating the north-chamber guardian.
		reservoir_state=Reservoir.BOSS
		valve_time=0
		for member in players.values():
			if member.get("valve_operator",false): member.field_contrib=true
			member.valve_operator=false
		p.field_contrib=true
		summon(Reservoir.champion_profile(),Reservoir.CHAMPION,220, -1)
	else:
		p.valve_operator=true
		valve_time=Reservoir.VALVE_TIME

func step():
	super.step()
	if players.is_empty() or hub_fault: return
	for p in players.values():
		if p.hp>0 and Reservoir.safe(p.p): p.hp=minf(p.max_hp,p.hp+TICK*10.0)
	if Reservoir.result(reservoir_state):
		if award_state==2: return
		countdown=maxf(0,countdown-TICK)
		if countdown<=0:
			for id in players: realm_travel.call(id,HUB_ZONE)
		return
	if not Reservoir.active(reservoir_state): return
	if reservoir_state==Reservoir.BOSS and foes.is_empty():
		finish_event(true)
		return
	countdown=maxf(0,countdown-TICK)
	if countdown<=0:
		finish_event(false)
		return
	if reservoir_state==Reservoir.PUMPS and valve_mask!=0:
		valve_time=maxf(0,valve_time-TICK)
		if valve_time<=.001:
			valve_mask=0
			for p in players.values(): p.valve_operator=false
	for e in foes.values():
		e.cd=maxf(0,e.cd-TICK)
		var target:=nearest_player(e.p)
		if target.is_empty():
			e.cast={}
			e.wind=0.0
			walk_enemy(e,e.home,float(e.profile.speed))
			continue
		if not e.cast.is_empty():
			e.wind=maxf(0,e.wind-TICK)
			if e.wind<=0:
				var landed:=false
				for member in players.values():
					counter_resolve(member,e)
					if Combat.contains(e.cast,member.p) and combat_line_clear(e.cast.origin,member.p):
						hit_player(member,15.0*float(e.cast.damage))
						landed=true
				e.cast={}
				e.pursuit=PURSUIT_HIT if landed else PURSUIT_MISS
				e.pressure=not landed
			continue
		var diff:Vector3=target.p-e.p
		var dist:=diff.length()
		if dist>.02: e.yaw=atan2(-diff.x,-diff.z)
		var pursuit:float=float(e.get("pursuit",0.0))
		if pursuit>0.0:
			e.pursuit=maxf(0.0,pursuit-TICK)
			if dist>1.15:
				walk_enemy(e,target.p,float(e.profile.speed)*(1.75 if e.get("pressure",false) else 1.35))
				if reservoir_state==Reservoir.BOSS: e.p.z=minf(e.p.z,Reservoir.FLOOD_Z-1.0)
				else: e.p.z=minf(e.p.z,Reservoir.SAFE_Z-1.5)
			continue
		var kind:=Combat.attack_for(e,dist)
		var clear:=combat_line_clear(e.p,target.p)
		if dist<=float(Combat.ATTACKS[kind].range) and e.cd<=0 and clear:
			var pressed:bool=bool(e.get("pressure",false))
			e.cast=Combat.cast(kind,e.p,target.p,pressed or e.profile.id=="tideglass" and e.hp<=e.max_hp*.5)
			e.wind=e.cast.duration
			e.cd=float(e.cast.duration)+float(e.cast.recover)
			e.sequence+=1
			e.pressure=false
		elif dist>float(Combat.ATTACKS[kind].range)*.8 or not clear:
			walk_enemy(e,target.p,float(e.profile.speed))
			if reservoir_state==Reservoir.BOSS: e.p.z=minf(e.p.z,Reservoir.FLOOD_Z-1.0)
			else: e.p.z=minf(e.p.z,Reservoir.SAFE_Z-1.5)

func snapshot()->Dictionary:
	var frame:=super.snapshot()
	frame.reservoir_state=reservoir_state
	frame.valve_mask=valve_mask
	frame.guard_mask=guard_mask
	frame.valve_time=valve_time
	return frame
