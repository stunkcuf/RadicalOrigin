extends RefCounted
## Transient class combat state. Unlocks derive from the existing saved class
## and level, with no new save fields. All damage uses the normal enemy ledger.
const Progress=preload("res://progression.gd")
const FX=preload("res://skill_fx.gd")
const FIELD_RADIUS=4.5
const SKILLS={
	"Warrior":[
		{"id":"sunder","name":"Sundering Blow","short":"Sunder","level":3,"cost":18,"cd":7.0,"reach":3.8,"color":"#f3ae68","description":"Strike and expose armor for 6s. Subsequent hits deal 25% more damage."},
		{"id":"iron_guard","name":"Iron Resolve","short":"Iron guard","level":5,"cost":20,"cd":17.0,"reach":0.0,"color":"#f0c68b","description":"Brace for 5s: take half damage and regain 20 resonance on the first hit."}
	],
	"Mage":[
		{"id":"frostbind","name":"Frostbind","short":"Frostbind","level":3,"cost":20,"cd":8.0,"reach":9.0,"color":"#87e3ff","description":"Chill the target for 5s, slowing its pursuit by 55% (25% on the Warden)."},
		{"id":"arc_chain","name":"Conduit Arc","short":"Arc chain","level":5,"cost":32,"cd":13.0,"reach":9.0,"color":"#b699ff","description":"Jump between up to 3 distinct foes within 6m per hop. Chilled foes take 35% extra damage."}
	],
	"Rogue":[
		{"id":"venom","name":"Venom Cut","short":"Venom cut","level":3,"cost":18,"cd":8.0,"reach":4.5,"color":"#9be585","description":"Cut your target, applying venom that deals damage once per second for 4s."},
		{"id":"nightfall","name":"Nightfall","short":"Nightfall","level":5,"cost":30,"cd":12.0,"reach":4.5,"color":"#c295ff","description":"Heavy finisher, +40% damage if poisoned or below 35% health. Evade for 0.75s."}
	],
	"Cleric":[
		{"id":"judgment","name":"Judgment","short":"Judgment","level":3,"cost":20,"cd":7.0,"reach":7.0,"color":"#ffe6a1","description":"Mark a foe for 6s. Your subsequent hits restore 18% of damage, up to 12 HP per hit."},
		{"id":"dawnfield","name":"Dawnfield","short":"Dawnfield","level":5,"cost":35,"cd":18.0,"reach":0.0,"color":"#a5f4b9","description":"Create a 4.5m field for 4s. Each pulse heals you inside it and damages nearby foes."}
	]
}
var g:Node3D
var cooldowns:Array[float]=[0.0,0.0]
var guard_time:=0.0
var guard_refunded:=false
var field_origin:=Vector3.ZERO
var field_ticks:=0
var field_next:=0.0
var field_damage:=0.0

func _init(game:Node3D):
	g=game

func reset():
	cooldowns=[0.0,0.0]
	guard_time=0.0
	guard_refunded=false
	field_ticks=0
	field_next=0.0
	field_damage=0.0

func style()->String:
	return Progress.signature_class(g.build,g.stats)

func ability(slot:int)->Dictionary:
	return SKILLS[style()][slot]

func unlocked(slot:int)->bool:
	return int(g.state.get("level",1))>=int(ability(slot).level)

func base_damage()->float:
	var stat:int={"Warrior":0,"Mage":3,"Rogue":1,"Cleric":4}[style()]
	var v:=17.0+float(g.stats[stat]-8)*2.0+float(g.state.level-1)*3.0+float(g.state.get("weapon",0))*5.0
	v+=g.gear_bonus("Weapon")*1.4+g.gear_bonus("Focus")*.8
	return v*(1.0+.12*g.talent_rank("might"))

func target_for(reach:float)->Dictionary:
	var target:Dictionary=g.selected_target()
	if not target.is_empty():
		# An explicitly selected target is never silently replaced.
		return target if g.hero.position.distance_to(target.n.position)<=reach and target.n.position.z<=g.SAFE_EDGE else {}
	var nearest:=reach+.001
	for e in g.enemies:
		var d:float=g.hero.position.distance_to(e.n.position)
		if d<nearest and e.n.position.z<=g.SAFE_EDGE:
			nearest=d
			target=e
	return target

func hit(target:Dictionary,damage:float):
	var i:int=g.enemies.find(target)
	if i>=0: g.hit_enemy(i,damage,false)

func cast(slot:int)->bool:
	if not g.active or slot<0 or slot>=2: return false
	var a:=ability(slot)
	if not unlocked(slot):
		g.say("%s unlocks at level %d"%[a.name,a.level],2)
		return false
	if cooldowns[slot]>0 or g.energy<float(a.cost):
		g.say(str(a.name)+" • recharging / low resonance",1.5)
		return false
	var target:Dictionary={}
	if float(a.reach)>0:
		if g.hero.position.z>g.SAFE_EDGE:
			g.say("Combat abilities are disabled in settlements",1.6)
			return false
		target=target_for(float(a.reach))
		if target.is_empty():
			g.say(str(a.name)+" • target out of range",1.6)
			return false
		g.locked_target=target.n
		var d:Vector3=target.n.position-g.hero.position
		if d.length_squared()>.001: g.hero.rotation.y=atan2(-d.x,-d.z)
	var prior_level:int=int(g.state.level)
	g.energy-=float(a.cost)
	cooldowns[slot]=float(a.cd)
	g.start_action(str(a.id),.62)
	var dmg:=base_damage()
	var p:Vector3=g.hero.position
	match str(a.id):
		"sunder":
			FX.sunder(g,p,target.n.position,g.hero.rotation.y)
			hit(target,dmg*.85)
			if target.hp>0: target.sunder=6.0
		"iron_guard":
			guard_time=5.0
			guard_refunded=false
			FX.iron_guard(g)
		"frostbind":
			FX.frostbind(g,target.n.position)
			hit(target,dmg*.7)
			if target.hp>0: target.chill=5.0
		"arc_chain":
			var chain:Array[Dictionary]=[target]
			for hop in range(2):
				var from:Vector3=chain[-1].n.position
				var nearest:=6.001
				var next:Dictionary={}
				for e in g.enemies:
					if e in chain or e.n.position.z>g.SAFE_EDGE: continue
					var distance:float=from.distance_to(e.n.position)
					if distance<nearest: nearest=distance;next=e
				if next.is_empty(): break
				chain.append(next)
			# Freeze the chain before any target is removed by damage.
			var from:=p+Vector3(0,1.4,0)
			for i in range(chain.size()):
				var e:Dictionary=chain[i]
				var to:Vector3=e.n.position+Vector3(0,1.1,0)
				FX.conduit_arc(g,from,to)
				hit(e,dmg*(1.35-float(i)*.25)*(1.35 if float(e.get("chill",0.0))>0 else 1.0))
				from=to
		"venom":
			FX.venom_cut(g,p,target.n.position,g.hero.rotation.y)
			hit(target,dmg*.6)
			if target.hp>0:
				target.venom_ticks=4
				target.venom_next=1.0
				target.venom_damage=dmg*.30
		"nightfall":
			var bonus:bool=int(target.get("venom_ticks",0))>0 or float(target.hp)<=float(target.max)*.35
			FX.nightfall(g,p,target.n.position,g.hero.rotation.y)
			g.invuln=maxf(g.invuln,.75)
			hit(target,dmg*1.55*(1.4 if bonus else 1.0))
		"judgment":
			FX.judgment(g,target.n.position)
			hit(target,dmg*.75)
			if target.hp>0: target.judgment=6.0
		"dawnfield":
			field_origin=p
			field_ticks=4
			field_next=1.0
			field_damage=dmg*.34
			FX.dawnfield(g,p,FIELD_RADIUS)
	g.tone(550,.23)
	if int(g.state.level)==prior_level and not (g.message_time>0 and g.message.begins_with("Quest objective complete!")): g.say(str(a.name),2.0)
	return true

func slow_factor(e:Dictionary)->float:
	if float(e.get("chill",0.0))<=0: return 1.0
	return .75 if e.profile.id in ["warden","vault"] else .45

func amplify(e:Dictionary,damage:float)->float:
	return damage*1.25 if float(e.get("sunder",0.0))>0 else damage

func on_hit(e:Dictionary,damage:float):
	if float(e.get("judgment",0.0))>0 and g.hero.position.z<=g.SAFE_EDGE:
		g.hp=minf(g.max_hp(),g.hp+minf(12.0,maxf(0.0,minf(float(e.hp),damage))*.18))

func incoming(damage:float)->float:
	if guard_time<=0: return damage
	if not guard_refunded:
		g.energy=minf(100.0,g.energy+20.0)
		guard_refunded=true
	return damage*.5

func clear_status(e:Dictionary):
	for key in ["sunder","chill","judgment"]: e.erase(key)
	e.erase("venom_ticks")
	e.erase("venom_next")
	e.erase("venom_damage")

func update(dt:float):
	for i in range(2): cooldowns[i]=maxf(0.0,cooldowns[i]-dt)
	guard_time=maxf(0.0,guard_time-dt)
	# Update in reverse because a damage-over-time tick can defeat the foe.
	for i in range(g.enemies.size()-1,-1,-1):
		var e:Dictionary=g.enemies[i]
		if g.hero.position.z>g.SAFE_EDGE or (e.returning and e.n.position.distance_to(e.origin)>.25) or g.hero.position.distance_to(e.n.position)>19.0:
			clear_status(e)
			continue
		for key in ["sunder","chill","judgment"]:
			if e.has(key): e[key]=maxf(0.0,float(e[key])-dt)
		if int(e.get("venom_ticks",0))<=0: continue
		e.venom_next=float(e.venom_next)-dt
		while float(e.venom_next)<=0 and int(e.venom_ticks)>0 and e.hp>0:
			e.venom_ticks-=1
			e.venom_next+=1.0
			hit(e,float(e.venom_damage))
	if field_ticks<=0: return
	field_next-=dt
	while field_ticks>0 and field_next<=0:
		field_ticks-=1
		field_next+=1.0
		FX.dawn_pulse(g,field_origin,FIELD_RADIUS)
		if g.hero.position.distance_to(field_origin)<=FIELD_RADIUS:
			g.hp=minf(g.max_hp(),g.hp+12.0+g.max_hp()*.025)
		if g.hero.position.z>g.SAFE_EDGE or g.hero.position.distance_to(field_origin)>12.0: continue
		for i in range(g.enemies.size()-1,-1,-1):
			var e:Dictionary=g.enemies[i]
			if e.n.position.z<=g.SAFE_EDGE and e.n.position.distance_to(field_origin)<=FIELD_RADIUS:
				hit(e,field_damage)

func target_status(e:Dictionary)->String:
	var items:PackedStringArray=[]
	for entry in [["sunder","Sundered"],["chill","Chilled"],["judgment","Judged"]]:
		var t:float=e.get(entry[0],0.0)
		if t>0: items.append("%s %ds"%[entry[1],ceili(t)])
	if int(e.get("venom_ticks",0))>0:
		items.append("Venom %ds"%ceili(float(e.venom_ticks-1)+float(e.venom_next)))
	return "  •  ".join(items)

func player_status()->String:
	if guard_time>0: return "Iron Resolve  %ds"%ceili(guard_time)
	if field_ticks>0:
		return "Dawnfield  %ds"%ceili(float(field_ticks-1)+field_next)
	if g.ward_time>0: return "Sanctuary  %ds"%ceili(g.ward_time)
	return ""

func menu():
	var v:VBoxContainer=g.menu(style()+" • Class abilities","Techniques unlock as your reincarnate grows. All use resonance.",800,true)
	var sig:Dictionary=g.signature()
	g.label(v,"4  "+str(sig.name)+"  •  "+("Unlocked" if g.state.level>=2 else "Level 2"),20,g.GOLD)
	g.label(v,str(sig.description)+"  •  %d energy / %ds cooldown"%[int(sig.cost),int(sig.cooldown)],16)
	for slot in range(2):
		var a:=ability(slot)
		g.label(v,"%d  %s  •  %s"%[slot+6,a.name,"Unlocked" if unlocked(slot) else "Level %d"%a.level],20,Color(a.color))
		g.label(v,str(a.description),17)
		g.label(v,"%d energy  •  %ds cooldown"%[int(a.cost),int(a.cd)]+("  •  %.1fm range"%float(a.reach) if a.reach>0 else ""),15)
	g.button(v,"Back to Soul talents",g.talents_menu)
	g.button(v,"Return to game",g.close_menu)
