extends RefCounted
## One live optional contract in the current region. Combat waves share the
## ordinary enemy targeting and cast systems but never the campaign kill ledger.
const Data=preload("res://field_contracts.gd")
const Art=preload("res://contract_art.gd")
const Faction=preload("res://faction_art.gd")
const Combat=preload("res://enemy_combat.gd")
const DEFENSE_RADIUS=12.0
const ESCORT_LEASH=18.0
const ESCORT_RESUME=13.0
const ESCORT_WAYPOINTS=[Vector3(0,0,8),Vector3(0,0,18),Vector3(0,0,25),Vector3(0,0,28.5)]
var g:Node3D
var region:=-1
var giver:Node3D
var giver_marker:Label3D
var giver_plate:Label3D
var escort_destination:Node3D
var escort_waiting:=false
var escort_blocked_time:=0.0
var sites:Array[Dictionary]=[]
var escort_started:=false
var escort_waypoint:=0
var wave:=0
var wave_delay:=0.0
var defense_ring:MeshInstance3D

func _init(game:Node3D):
	g=game

func clear():
	region=-1
	giver=null
	giver_marker=null
	giver_plate=null
	escort_destination=null
	escort_waiting=false
	escort_blocked_time=0.0
	sites.clear()
	escort_started=false
	escort_waypoint=0
	wave=0
	wave_delay=0.0
	defense_ring=null

func status()->String:
	return Data.record(g.state,region).status if region>=0 else "available"

func spawn(index:int,hero_model:String):
	clear()
	region=index
	var q:=Data.job(index)
	var people:int=Faction.REGION_PEOPLE[index]
	var model:String="Rogue_Hooded" if hero_model!="Rogue_Hooded" else "Mage"
	giver=g.licensed_actor(Data.GIVER_POS,model,.98) if people==0 else Faction.create(g,Data.GIVER_POS,people,"Cleric",1,3)
	giver.rotation.y=-PI/2
	giver.set_meta("contract_giver",q.id)
	var height:=3.12 if people==4 else 2.70
	var nameplate:Label3D=g.floating(giver,Vector3(0,height,0),q.giver,Data.COLOR)
	nameplate.pixel_size=.0048
	giver_plate=nameplate
	giver_marker=g.floating(giver,Vector3(0,height+.62,0),"!",Data.COLOR)
	giver_marker.pixel_size=.008
	giver_marker.visibility_range_end=35
	for id in range(q.sites.size()):
		var sp:Dictionary=q.sites[id]
		var p:Vector3=sp.p
		var n:Node3D
		if q.mode=="escort":
			var survivor_model:="Mage" if hero_model!="Mage" else "Barbarian"
			n=g.licensed_actor(p,survivor_model,.89)
			n.set_meta("contract_site",id)
			n.rotation.y=PI
			if status() in ["ready","done"]: n.position=ESCORT_WAYPOINTS[-1]
		else:
			n=Art.make(g,index,id,p)
			g.obstacles.append(Vector3(p.x,1.10 if q.mode=="defend" else .70,p.z))
		var label_y:=2.72 if q.mode=="defend" or q.mode=="escort" else 2.45
		var plate:Label3D=g.floating(n,Vector3(0,label_y,0),"◆  "+sp.name,Data.COLOR)
		plate.visibility_range_end=30
		plate.pixel_size=.0048
		var ring:MeshInstance3D=g.ring(n,Vector3(0,.095,0),1.55 if q.mode=="defend" else 1.0,Data.COLOR)
		ring.scale.y=.58
		sites.append({"n":n,"id":id,"plate":plate,"ring":ring})
	if q.mode=="escort":
		escort_destination=g.node(g.world,ESCORT_WAYPOINTS[-1])
		g.ring(escort_destination,Vector3(0,.15,0),1.65,Color("#94e1b4"))
		var goal_plate:Label3D=g.floating(escort_destination,Vector3(0,1.8,0),"Refuge • safety",Color("#94e1b4"))
		goal_plate.visibility_range_end=35
		goal_plate.pixel_size=.0048
		escort_destination.hide()
	refresh()

func refresh():
	if not is_instance_valid(giver): return
	var r:=Data.record(g.state,region)
	var q:=Data.job(region)
	giver_marker.visible=r.status in ["available","ready"]
	giver_marker.text="?" if r.status=="ready" else "!"
	giver_marker.modulate=Data.TURN_IN_COLOR if r.status=="ready" else Data.COLOR
	giver_plate.text=q.giver+" • Claim reward" if r.status=="ready" else q.giver
	giver_plate.modulate=Data.TURN_IN_COLOR if r.status=="ready" else Data.COLOR
	if is_instance_valid(escort_destination):
		escort_destination.visible=r.status=="active" and escort_started
	for site in sites:
		var available:bool=r.status=="active" and not int(site.id) in r.steps
		site.plate.visible=available or (q.mode=="escort" and r.status=="ready")
		site.ring.visible=available
		if q.mode=="escort" and r.status=="ready":
			site.plate.text="Survivor • safe"
			site.plate.modulate=Color("#a3e6b4")
			g.animate_actor(site.n,false,false)
		elif q.mode=="escort" and available and escort_started:
			site.plate.text="◆  Waiting for you" if escort_waiting else "◆  Escort to refuge"
			site.plate.modulate=Data.COLOR
		elif q.mode=="defend" and available and wave>0:
			site.plate.text="◆  "+str(q.sites[site.id].name)+" • Wave %d"%wave
		else:
			site.plate.text="◆  "+str(q.sites[site.id].name)
			site.plate.modulate=Data.COLOR
		if site.n.has_meta("contract_spin") and r.status in ["ready","done"]:
			site.n.get_meta("contract_spin").scale=Vector3.ONE*.82

func near_giver()->bool:
	return is_instance_valid(giver) and is_instance_valid(g.hero) and g.hero.position.distance_to(giver.position)<2.8

func pending_site()->int:
	if status()!="active": return -1
	var record:=Data.record(g.state,region)
	var q:=Data.job(region)
	if q.mode=="escort" and escort_started or q.mode=="defend" and wave>0: return -1
	for site in sites:
		if not int(site.id) in record.steps and g.hero.position.distance_to(site.n.position)<2.8: return int(site.id)
	return -1

func prompt()->String:
	if region<0: return ""
	if near_giver():
		return "E   "+("Claim field reward" if status()=="ready" else str(Data.job(region).giver))
	var id:=pending_site()
	if id>=0: return "E   "+str(Data.sites(region)[id].action)
	return ""

func interact()->bool:
	if region<0: return false
	if near_giver():
		menu()
		return true
	var id:=pending_site()
	if id<0: return false
	return activate_site(id)

func accept()->bool:
	if not near_giver() or not Data.accept(g.state,region): return false
	refresh()
	g.save_game()
	g.say("Field contract accepted",2.4)
	g.tone(590,.2)
	return true

func claim()->bool:
	if not near_giver(): return false
	var rewards:=Data.claim(g.state,region)
	if rewards.is_empty(): return false
	g.award_xp(int(rewards.xp))
	g.save_game()
	g.say("Contract completed • %d gold / %d XP"%[rewards.gold,rewards.xp],3.5)
	g.tone(790,.25)
	refresh()
	return true

func activate_site(id:int)->bool:
	if not g.active or id!=pending_site(): return false
	var q:=Data.job(region)
	match String(q.mode):
		"escort":
			escort_started=true
			escort_waiting=false
			escort_blocked_time=0.0
			escort_waypoint=0
		"defend":
			wave=1
			wave_delay=0.0
			var center:Vector3=sites[0].n.position
			defense_ring=g.ring(g.world,center+Vector3(0,.12,0),DEFENSE_RADIUS,Data.COLOR)
			defense_ring.scale.y=.62
			spawn_wave()
		_:
			if not Data.visit(g.state,region,id):
				g.say("Circuit unchanged • Ground → Source → Return",3.5)
				g.tone(175,.2)
				return true
			g.save_game()
	g.start_action("interact",.54)
	if status()=="ready": notify_ready()
	else:
		g.say(q.sites[id].result,4)
		g.tone(610,.22)
	refresh()
	return true

func map_positions()->Array[Vector3]:
	var result:Array[Vector3]=[]
	if region<0 or not is_instance_valid(giver): return result
	var r:=Data.record(g.state,region)
	if r.status in ["available","ready"]: result.append(giver.position)
	elif r.status=="active":
		for site in sites:
			if is_instance_valid(site.n) and not int(site.id) in r.steps: result.append(site.n.position)
	return result

func notify_ready():
	# Durable ready status already exists in the ledger. The HUD also shows
	# this message even when another nearby NPC supplies an interaction prompt.
	g.save_game()
	g.say("Quest objective complete! Claim at "+str(Data.job(region).giver),7)
	g.tone(780,.30)

func target_caption()->String:
	if region<0: return ""
	var q:=Data.job(region)
	match status():
		"available": return "Accept: "+str(q.giver)
		"ready": return "Claim: "+str(q.giver)
		"active":
			if q.mode=="escort":
				return "Follow the survivor" if escort_started else "Find lost reincarnate"
			return str(q.short)
	return ""

func target_distance()->String:
	if region<0 or not is_instance_valid(g.hero): return ""
	var positions:=map_positions()
	if positions.is_empty(): return ""
	var nearest:Vector3=positions[0]
	for p in positions:
		if g.hero.position.distance_squared_to(p)<g.hero.position.distance_squared_to(nearest): nearest=p
	var d:Vector3=nearest-g.hero.position
	var gap:=d.length()
	if gap<2.8: return "Nearby • press E" if not escort_started else "Beside survivor"
	var heading:=""
	if absf(d.z)>absf(d.x)*.45: heading="N" if d.z<0 else "S"
	if absf(d.x)>absf(d.z)*.45: heading+="E" if d.x>0 else "W"
	return "%d m  •  %s"%[roundi(gap),heading]

func restart_escort()->bool:
	if region!=0 or status()!="active" or not escort_started: return false
	escort_started=false
	escort_waiting=false
	escort_waypoint=0
	escort_blocked_time=0.0
	var n:Node3D=sites[0].n
	n.position=Data.sites(region)[0].p
	n.rotation.y=PI
	g.animate_actor(n,false,false)
	refresh()
	g.say("Survivor regrouped at the causeway • return to the blue marker",5)
	return true

func summary()->String:
	if region<0: return ""
	var r:=Data.record(g.state,region)
	if r.status=="active":
		if Data.job(region).mode=="escort":
			if not escort_started: return "Find survivor on the causeway"
			if escort_blocked_time>2.0: return "Route blocked • L to regroup"
			if escort_waiting: return "Waiting for you • return"
			var remaining:float=sites[0].n.position.distance_to(ESCORT_WAYPOINTS[-1])
			return "Escort to refuge • %d m"%roundi(remaining)
		if Data.job(region).mode=="defend" and wave>0:
			return "Wave %d/2 • %d foes"%[wave,remaining_foes()]
	return Data.summary(g.state,region)

func menu():
	if region<0: return
	var q:=Data.job(region)
	var r:=Data.record(g.state,region)
	var v:VBoxContainer=g.menu(q.title,q.giver+"  •  Optional field contract",790,true,"contract")
	if r.status in ["available","active"]: g.label(v,q.story,19)
	if r.status=="ready":
		g.label(v,"✓  OBJECTIVE COMPLETE",21,Data.TURN_IN_COLOR)
		g.label(v,"Claim your reward from "+str(q.giver)+" in "+str(g.RegionArt.palette(region).settlement)+". Follow the gold ? marker on the local map (M).",17,Data.TURN_IN_COLOR)
		g.label(v,target_distance(),16)
	elif r.status=="done":
		g.label(v,"✓  Reward claimed",20,g.FRIENDLY)
	else:
		g.label(v,summary(),20,Data.COLOR)
		g.label(v,q.hint,16,Color("#b5cedc"))
		if r.status=="active": g.label(v,target_distance(),16)
	if r.status in ["available","active"] and q.mode in ["visit","order","deliver"]:
		for id in range(q.sites.size()):
			var site:Dictionary=q.sites[id]
			var completed:bool=id in r.steps
			g.label(v,("✓  " if completed else "◇  ")+site.name,16,g.FRIENDLY if completed else Color("#d5e6ef"))
	var reward:="Reward: %d gold  •  %d XP"%[q.gold,q.xp]
	if int(q.tonics)>0: reward+="  •  %d tonic(s)"%q.tonics
	g.label(v,reward,17,g.GOLD)
	if r.status=="active" and q.mode=="escort" and escort_started:
		g.button(v,"Regroup survivor at the causeway",func():
			if restart_escort(): g.close_menu())
	if r.status=="available":
		var b:Button=g.button(v,"Accept contract" if near_giver() else "Visit the contract giver to accept",func():
			if accept(): g.close_menu())
		b.disabled=not near_giver()
	elif r.status=="ready":
		var b:Button=g.button(v,"Claim reward" if near_giver() else "Return to the contract giver",func():
			if claim(): g.close_menu())
		b.disabled=not near_giver()
	if r.status=="ready": g.button(v,"Map & turn-in location",g.waystone_menu)
	elif r.status=="active": g.button(v,"Map & objective location",g.waystone_menu)
	g.button(v,"Return to game",g.close_menu)

func remaining_foes()->int:
	return g.enemies.filter(func(e): return e.get("contract_foe",false)).size()

func spawn_wave():
	var center:Vector3=sites[0].n.position
	var offsets:Array=[Vector3(-4,0,-1),Vector3(4,0,-1)] if wave==1 else [Vector3(-3.1,0,3),Vector3(3.1,0,-3)]
	for i in range(offsets.size()):
		var model_region:=4 if region==4 else (2 if wave==1 else 5)
		var profile:=Combat.profile(model_region,i+wave-1)
		var p:Vector3=center+offsets[i]
		var name:="Ward Echo" if region==4 else "Rogue Construct"
		var health:float=108+region*21+(26 if wave==2 else 0)
		g.spawn_enemy(profile,p,health,name+" • "+profile.role,true)
	g.say("Defense wave %d / 2"%wave,2.5)
	refresh()

func enemy_defeated():
	if region<0 or wave<=0 or remaining_foes()>0: return
	# The next update cancels an abandoned encounter, even if a final ranged hit
	# was issued after stepping outside the defense boundary.
	if g.hero.position.distance_to(sites[0].n.position)>DEFENSE_RADIUS or g.hero.position.z>g.SAFE_EDGE: return
	if wave==1:
		wave_delay=.85
		g.say("Wave cleared • brace for the second wave",2.5)
	else:
		if Data.complete_event(g.state,region,"defend"):
			notify_ready()
		wave=0
		wave_delay=0.0
		hide_defense_ring()
		refresh()

func hide_defense_ring():
	if is_instance_valid(defense_ring):
		defense_ring.hide()
		defense_ring.queue_free()
	defense_ring=null

func cancel_defense():
	for i in range(g.enemies.size()-1,-1,-1):
		var e:Dictionary=g.enemies[i]
		if not e.get("contract_foe",false): continue
		g.cancel_enemy_cast(e)
		if g.locked_target==e.n: g.locked_target=null
		e.n.hide()
		e.n.queue_free()
		g.enemies.remove_at(i)
	wave=0
	wave_delay=0.0
	hide_defense_ring()
	refresh()
	g.say("Defense reset • return to the objective to retry",3)

func update(dt:float):
	if region<0 or sites.is_empty(): return
	var q:=Data.job(region)
	if q.mode=="escort" and escort_started and status()=="active":
		var n:Node3D=sites[0].n
		var moving:=false
		var gap:float=g.hero.position.distance_to(n.position)
		var behind:float=n.position.z-g.hero.position.z
		var was_waiting:=escort_waiting
		# Match a normally walking player's pace. Slow down when close, speed
		# up to catch a player ahead, and stop clearly if they stray or lag.
		if escort_waiting:
			escort_waiting=gap>ESCORT_RESUME or behind>4.5
		else:
			escort_waiting=gap>ESCORT_LEASH or behind>7.0
		if was_waiting!=escort_waiting:
			refresh()
			if escort_waiting: g.say("Survivor waiting • return to the blue marker",3.5)
		if not escort_waiting:
			var destination:Vector3=ESCORT_WAYPOINTS[escort_waypoint]
			var d:=destination-n.position
			if d.length()>.035:
				var speed:=clampf(3.5+maxf(0,gap-2.0)*.85,3.5,7.6)
				var prior:Vector3=n.position
				var step:=minf(d.length(),minf(dt,.12)*speed)
				var candidate:=n.position.move_toward(destination,step)
				var safe:Vector3=g.safe_position(candidate,n.position)
				# The main road is reserved; local steering handles an unexpected
				# small obstacle while retaining the same safe-refuge waypoint.
				if safe==prior:
					for degrees in [-35,35,-65,65,-90,90]:
						var detour:Vector3=prior+d.normalized().rotated(Vector3.UP,deg_to_rad(degrees))*step
						var alt:Vector3=g.safe_position(detour,prior)
						if alt!=prior:
							safe=alt
							break
				n.position=safe
				moving=n.position.distance_squared_to(prior)>.000001
				if moving:
					var heading:Vector3=n.position-prior
					n.rotation.y=atan2(-heading.x,-heading.z)
					escort_blocked_time=0.0
				else: escort_blocked_time+=dt
			if n.position.distance_to(destination)<.12:
				escort_waypoint+=1
				if escort_waypoint>=ESCORT_WAYPOINTS.size():
					escort_started=false
					escort_waiting=false
					escort_blocked_time=0.0
					moving=false
					n.position=ESCORT_WAYPOINTS[-1]
					g.animate_actor(n,false,false)
					if Data.complete_event(g.state,region,"escort"): notify_ready()
					refresh()
		g.animate_actor(n,moving,false)
	if wave>0:
		if g.hero.position.distance_to(sites[0].n.position)>DEFENSE_RADIUS or g.hero.position.z>g.SAFE_EDGE:
			cancel_defense()
			return
		if wave_delay>0:
			wave_delay=maxf(0,wave_delay-dt)
			if wave_delay<=0:
				wave=2
				spawn_wave()
	for site in sites:
		if site.n.has_meta("contract_spin"):
			var core:Node3D=site.n.get_meta("contract_spin")
			core.rotation.y+=dt*(1.7 if wave>0 else .4)
