extends "res://trial_sim.gd"
## A persistent shared public encounter, independent of the trial and Ashglass.
## Residents never automatically leave after the event; a cooldown resets it.
var frontier_state:=Frontier.READY

func _init():
	realm=true
	managed=true
	phase="frontier"

func receive_player(p:Dictionary):
	super.receive_player(p)
	p.p=Frontier.CAMP+Vector3(-4.5+float(p.slot)*3.0,0,1.0)
	p.fx=p.p
	rescale()

func remove_player(id:int):
	super.remove_player(id)
	if players.is_empty():
		phase="frontier"
		frontier_state=Frontier.READY
		countdown=0
		award_state=0
	else: rescale()

func walk(p:Vector3,delta:Vector3,radius:=.55)->Vector3:
	var dest:=p+delta
	dest.x=clampf(dest.x,-Frontier.EXTENT.x+radius,Frontier.EXTENT.x-radius)
	dest.z=clampf(dest.z,-Frontier.EXTENT.y+radius,Frontier.EXTENT.y-radius)
	for obstacle in Frontier.OBSTACLES:
		if dest.distance_to(obstacle)<Frontier.TREE_RADIUS+radius: return p
	return dest

func nearest_foe(p:Vector3,reach:float)->Dictionary:
	if Frontier.safe(p) or not Frontier.active(frontier_state): return {}
	return super.nearest_foe(p,reach)

func combat_line_clear(origin:Vector3,target:Vector3)->bool:
	return Target.clear_line(origin,target,Frontier.OBSTACLES,Frontier.TREE_RADIUS)

func nearest_player(pos:Vector3)->Dictionary:
	var nearest:Dictionary={}
	for p in players.values():
		if p.hp<=0 or Frontier.safe(p.p): continue
		if nearest.is_empty() or p.p.distance_to(pos)<nearest.p.distance_to(pos): nearest=p
	return nearest

func rescale():
	if not Frontier.active(frontier_state): return
	var scale_:=1.0+float(maxi(0,players.size()-1))*.32
	for e in foes.values():
		var ratio:float=e.hp/e.max_hp
		e.max_hp=e.base_hp*scale_
		e.hp=e.max_hp*ratio

func summon(profile:Dictionary,pos:Vector3,base:float):
	var id:=next_enemy
	next_enemy+=1
	var hp_:float=base*(1.0+float(maxi(0,players.size()-1))*.32)
	foes[id]={"id":id,"profile":profile,"p":pos,"home":pos,"base_hp":base,"hp":hp_,"max_hp":hp_,"yaw":PI,"cast":{},"wind":0.0,"cd":.7,"sequence":0}

func begin_event():
	if frontier_state!=Frontier.READY or players.is_empty() or hub_fault: return
	run_number+=1
	frontier_state=Frontier.SURGE
	award_state=0
	countdown=Frontier.EVENT_TIME
	for p in players.values():
		p.field_contrib=false
		p.hits=0
		p.revives=0
	for i in range(Frontier.HOMES.size()):
		summon(Combat.profile(1,i),Frontier.HOMES[i],[105.,126.,105.][i])

func finish_event(success:bool):
	frontier_state=Frontier.VICTORY if success else Frontier.FAILED
	foes.clear()
	countdown=Frontier.REFORM
	# Do not heal, teleport or reset the roster: this is an open public area.

func enemy_damage(e:Dictionary,amount:float,p:Dictionary,_counter_hit:=false):
	if not Frontier.active(frontier_state) or Frontier.safe(p.p) or not foes.has(e.id): return
	p.field_contrib=true
	var before:float=e.hp
	e.hp=maxf(0,e.hp-amount*Kit.damage_multiplier(sigil_bonus(p.expeditions)+Gear.damage(p.relic)+Armor.damage(p)))
	record_damage(p,before,e.hp)
	p.hits+=1
	if e.hp<=0: foes.erase(e.id)

func hit_player(p:Dictionary,amount:float):
	if not Frontier.safe(p.p): super.hit_player(p,amount)

func contribution_active()->bool:
	return Frontier.active(frontier_state)

func perform(p:Dictionary,code:int):
	if p.travel_lock>0 or hub_fault: return
	if code!=5:
		if Frontier.safe(p.p) and Target.skill(code) in [1,2,Kit.ALTERNATE]: return
		super.perform(p,code)
		return
	if p.hub_cd>0: return
	p.hub_cd=.35
	if p.hp<=0:
		# A downed hero can recover at the camp; must contribute again.
		p.p=Frontier.CAMP+Vector3(-4.5+float(p.slot)*3.0,0,1.0)
		p.hp=p.max_hp
		Counter.clear(p)
		p.move=Vector2.ZERO
		p.queued=[]
		p.field_contrib=false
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
			if Frontier.active(frontier_state): p.field_contrib=true
			p.action=5
			p.action_id+=1
			p.fx=other.p
			return
	if p.p.distance_to(Frontier.CAMP)<=Frontier.CAMP_REACH:
		realm_travel.call(p.id,HUB_ZONE)
		return
	if p.p.distance_to(Frontier.WARDEN)<=Frontier.USE_REACH and frontier_state==Frontier.READY:
		begin_event()
		p.action=5
		p.action_id+=1
		p.fx=Frontier.HEART

func step():
	super.step()
	if players.is_empty() or hub_fault: return
	# Camp is a safe restorative space, inaccessible to enemies.
	for p in players.values():
		if p.hp>0 and Frontier.safe(p.p): p.hp=minf(p.max_hp,p.hp+TICK*10.0)
	if frontier_state in [Frontier.VICTORY,Frontier.FAILED]:
		if award_state==2: return
		countdown=maxf(0,countdown-TICK)
		if countdown<=0:
			frontier_state=Frontier.READY
			award_state=0
			for p in players.values(): p.field_contrib=false
		return
	if not Frontier.active(frontier_state): return
	if foes.is_empty():
		if frontier_state==Frontier.SURGE:
			frontier_state=Frontier.BOSS
			summon(Frontier.champion_profile(),Frontier.CHAMPION,205.0)
		else:
			finish_event(true)
		return
	countdown=maxf(0,countdown-TICK)
	if countdown<=0:
		finish_event(false)
		return
	for e in foes.values():
		e.cd=maxf(0,e.cd-TICK)
		var p:=nearest_player(e.p)
		if p.is_empty():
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
		var diff:Vector3=p.p-e.p
		var dist:=diff.length()
		if dist>.02: e.yaw=atan2(-diff.x,-diff.z)
		var pursuit:float=float(e.get("pursuit",0.0))
		if pursuit>0.0:
			e.pursuit=maxf(0.0,pursuit-TICK)
			if dist>1.15 and e.p.z<Frontier.SAFE_Z-2.0: walk_enemy(e,p.p,float(e.profile.speed)*(1.75 if e.get("pressure",false) else 1.35))
			continue
		var kind:=Combat.attack_for(e,dist)
		var clear:=combat_line_clear(e.p,p.p)
		if dist<=float(Combat.ATTACKS[kind].range) and e.cd<=0 and clear:
			var pressed:bool=bool(e.get("pressure",false))
			e.cast=Combat.cast(kind,e.p,p.p,pressed or e.profile.id=="heartwood" and e.hp<=e.max_hp*.5)
			e.wind=e.cast.duration
			e.cd=float(e.cast.duration)+float(e.cast.recover)
			e.sequence+=1
			e.pressure=false
		elif (dist>float(Combat.ATTACKS[kind].range)*.8 or not clear) and e.p.z<Frontier.SAFE_Z-2.0:
			walk_enemy(e,p.p,float(e.profile.speed))
	# Any resident can arrive or join mid-event; time, enemies and reward
	# qualification belong to this independent public simulation.

func snapshot()->Dictionary:
	var frame:=super.snapshot()
	frame.frontier_state=frontier_state
	return frame
