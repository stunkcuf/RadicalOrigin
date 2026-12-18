extends RefCounted
## One live optional contract in the current region. Combat waves share the
## ordinary enemy targeting and cast systems but never the campaign kill ledger.
const Data=preload("res://field_contracts.gd")
const Art=preload("res://contract_art.gd")
const Faction=preload("res://faction_art.gd")
const Combat=preload("res://enemy_combat.gd")
const DEFENSE_RADIUS=12.0
const ESCORT_WAYPOINTS=[Vector3(0,0,8),Vector3(0,0,18),Vector3(0,0,25),Vector3(0,0,28.5)]
var g:Node3D
var region:=-1
var giver:Node3D
var giver_marker:Label3D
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
	refresh()

func refresh():
	if not is_instance_valid(giver): return
	var r:=Data.record(g.state,region)
	var q:=Data.job(region)
	giver_marker.visible=r.status in ["available","ready"]
	giver_marker.text="?" if r.status=="ready" else "!"
	for site in sites:
		var available:bool=r.status=="active" and not int(site.id) in r.steps
		site.plate.visible=available
		site.ring.visible=available
		if q.mode=="escort" and available and escort_started:
			site.plate.text="◆  Stay close"
		elif q.mode=="defend" and available and wave>0:
			site.plate.text="◆  "+str(q.sites[site.id].name)+" • Wave %d"%wave
		else:
			site.plate.text="◆  "+str(q.sites[site.id].name)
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

func summary()->String:
	if region<0: return ""
	var r:=Data.record(g.state,region)
	if r.status=="active":
		if Data.job(region).mode=="escort": return "Stay beside the survivor" if escort_started else "Find survivor on the causeway"
		if Data.job(region).mode=="defend" and wave>0:
			return "Wave %d/2 • %d foes"%[wave,remaining_foes()]
	return Data.summary(g.state,region)

func menu():
	if region<0: return
	var q:=Data.job(region)
	var r:=Data.record(g.state,region)
	var v:VBoxContainer=g.menu(q.title,q.giver+"  •  Optional field contract",790,true)
	g.label(v,q.story,19)
	g.label(v,summary(),20,Data.COLOR)
	g.label(v,q.hint,16,Color("#b5cedc"))
	if q.mode in ["visit","order","deliver"]:
		for id in range(q.sites.size()):
			var site:Dictionary=q.sites[id]
			var completed:bool=id in r.steps
			g.label(v,("✓  " if completed else "◇  ")+site.name,16,g.FRIENDLY if completed else Color("#d5e6ef"))
	var reward:="Reward: %d gold  •  %d XP"%[q.gold,q.xp]
	if int(q.tonics)>0: reward+="  •  %d tonic(s)"%q.tonics
	g.label(v,reward,17,g.GOLD)
	if r.status=="available":
		var b:Button=g.button(v,"Accept contract" if near_giver() else "Visit the contract giver to accept",func():
			if accept(): g.close_menu())
		b.disabled=not near_giver()
	elif r.status=="ready":
		var b:Button=g.button(v,"Claim reward" if near_giver() else "Return to the contract giver",func():
			if claim(): menu())
		b.disabled=not near_giver()
	elif r.status=="done":
		g.label(v,"Contract complete",17,g.FRIENDLY)
	g.button(v,"Campaign journal",g.journal)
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
		var health:float=36+region*5+(8 if wave==2 else 0)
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
			g.save_game()
			g.say("Defense complete • return to "+str(Data.job(region).giver),4)
			g.tone(780,.28)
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
		if g.hero.position.distance_to(n.position)<=7.0:
			var destination:Vector3=ESCORT_WAYPOINTS[escort_waypoint]
			var d:=destination-n.position
			if d.length()>.035:
				n.rotation.y=atan2(-d.x,-d.z)
				var candidate:=n.position.move_toward(destination,minf(dt,.12)*2.65)
				var prior:=n.position
				n.position=g.safe_position(candidate,n.position)
				moving=n.position.distance_squared_to(prior)>.000001
			if n.position.distance_to(destination)<.12:
				escort_waypoint+=1
				if escort_waypoint>=ESCORT_WAYPOINTS.size():
					escort_started=false
					if Data.complete_event(g.state,region,"escort"):
						g.save_game()
						g.say("Survivor safe • return to the Tidewatch Scout",4)
						g.tone(780,.25)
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
