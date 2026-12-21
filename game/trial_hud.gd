extends Control
const Sim=preload("res://trial_sim.gd")
const Journey=preload("res://realm_journey.gd")
const Wayfinder=preload("res://realm_wayfinder.gd")
const Social=preload("res://realm_social.gd")
const Reservoir=preload("res://realm_reservoir.gd")
const Frontier=preload("res://realm_frontier.gd")
const Gear=preload("res://realm_gear.gd")
const Atlas=preload("res://realm_atlas.gd")
const Landmarks=preload("res://wilderness_landmarks.gd")
const TrailSense=preload("res://trail_sense.gd")
const CastReadout=preload("res://enemy_cast_readout.gd")
var regional:=preload("res://regional_chart.gd").new()
var bag:=preload("res://realm_inventory.gd").new()
var trial:Node
var font:Font=ThemeDB.fallback_font
const BG=Color("#132331")
const GOLD=Color("#efcb90")
const CYAN=Color("#81ded8")
const DIM=Color("#aac1cd")
const RED=Color("#df777d")
func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
func text(at:Vector2,s:String,px:=14,c:=Color.WHITE):
	draw_string(font,at,s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,c)
func center(at:Vector2,s:String,px:=14,c:=Color.WHITE):
	text(at-Vector2(font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x*.5,0),s,px,c)
func panel(r:Rect2):
	draw_rect(r,Color(BG,.9))
	draw_rect(r,Color("#466775"),false,1)
func bar(r:Rect2,hp:float,maximum:float,c:Color):
	draw_rect(r,Color("#25394a"))
	draw_rect(Rect2(r.position,Vector2(r.size.x*clampf(hp/maxf(1,maximum),0,1),r.size.y)),c)
# One stable, visible bar in town, while wandering, and in combat.
# Mouse hit regions share the exact rectangles used by drawing.
static func action_rect(view:Vector2,i:int,count:int)->Rect2:
	return Rect2(view.x*.5-count*45.+i*90.+4.,view.y-83,82,62)

func action_indices()->Array:
	var indices:=[0,1,2,3]
	if trial.supplies.size()==3: indices.append(4)
	if trial.alternate_available(): indices.append(5)
	return indices

func action_count()->int: return action_indices().size()
func slot_rect(i:int)->Rect2: return action_rect(size,i,action_count())

static func ability_name(style:int,i:int)->String:
	return [["Strike","Arc bolt","Stab","Light bolt"][style],["Earthshatter","Astral surge","Nightfall","Sanctuary"][style],Sim.sustain_name(style),"Dodge","Tonic",Sim.Kit.ALTERNATE_NAMES[style]][i]

static func ability_help(style:int,i:int)->String:
	if i==0: return "Basic attack • %.1f m reach"%Sim.Target.reach(style,1)
	if i==1: return "Class signature • %.1f m reach"%Sim.Target.reach(style,2) if style!=3 else "Class signature • heals nearby allies and damages foe"
	if i==2:
		return "Restoring Light • Healer self-recovery" if style==3 else ["Brace • Time a guard against one attack","Phase Ward • Brief magical immunity","Feint • Brief evasion and faster dodge"," "][style]
	if i==3: return "Dodge • Move out of enemy attack zones"
	if i==5: return alternate_help({"style":style,"expeditions":0,"relic":0},Sim.Kit.ALTERNATE_BUILD)
	return "Wayfarer tonic • Restores up to 65 HP"

# Context follows durable snapshot state rather than an artificial tutorial
# quest. Real interaction prompts and urgent danger always take precedence.
static func field_hint(me:Dictionary,stock:Array,foes:Dictionary,targeted:bool,can_target:bool,recall:bool,mode:String,book:Array)->String:
	if me.get("hp",0)<=0: return ""
	if can_target and not targeted and foes.values().any(func(e):return e.hp>0 and me.p.distance_to(e.p)<=Sim.Target.SELECT_RANGE):
		return "Click or Tab to target • double-click for a basic attack"
	if me.hp<me.max_hp*.65 and stock.size()==3 and stock[2]>0: return "Injured? Press 5 to use a Wayfarer tonic"
	if Sim.Supplies.can_brew(stock): return "Supplies ready • I to view recipe and find a forge"
	if stock.size()==3 and stock[0]+stock[1]>0 and stock[2]==0:
		return "Brew a tonic with 2 Dawnleaf + 1 Sunresin • I to inspect"
	if mode=="story" and book==Sim.Story.EMPTY and me.p.length()<23.:
		return "Follow the story, or M to choose your own adventure"
	if recall and me.p.length()>150.: return "Far from town? Press U twice for safe return"
	return ""

# These estimates use only acknowledged gear and mastery and are shown for
# matching authorities. Actual HP loss is reported separately by receipts.
static func damage_help(me:Dictionary,advancement:Array,ability:int,realm_build:=Sim.Weapon.BUILD)->String:
	var style:int=me.style
	var bonus:int=Sim.sigil_bonus(me.expeditions)+Gear.damage(me.relic)
	if realm_build>=Sim.Armor.BUILD: bonus+=Sim.Armor.damage(me)
	var trained:float=Sim.Progress.factor(advancement,0) if Sim.Progress.valid(advancement) else 1.
	if realm_build>=Sim.Weapon.BUILD: trained*=Sim.Weapon.factor(me)
	var choice:=Sim.Choices.factor(me,ability) if realm_build>=Sim.Choices.BUILD else 1.
	var base:=Sim.Kit.amount(Sim.Kit.estimate(style,ability,bonus,trained)*choice)
	var reach:float=Sim.Target.reach(style,ability)
	if ability==1: return "%s damage • %.1f m reach"%[base,reach]
	match style:
		0: return "%s damage per foe • %.1f m reach • ground strike"%[base,reach]
		1: return "%s damage per foe • %.1f m reach • blast"%[base,reach]
		2: return "%s damage • %s below 40%% HP • %.1f m reach"%[base,Sim.Kit.amount(Sim.Kit.estimate(style,ability,bonus,trained,true)*choice),reach]
		3: return "%s damage • %d HP ally heal"%[base,Sim.Kit.SANCTUARY_HEAL]+(" • Hunt assist" if realm_build>=Sim.HUNT_SUPPORT_BUILD else "")
	return ""

static func alternate_help(me:Dictionary,realm_build:int)->String:
	var style:int=me.style
	var bonus:int=Sim.sigil_bonus(me.expeditions)+Gear.damage(me.relic)
	if realm_build>=Sim.Armor.BUILD: bonus+=Sim.Armor.damage(me)
	var scale:float=Sim.Kit.damage_multiplier(bonus)*Sim.Choices.factor(me,2)
	var amount:=Sim.Kit.amount(Sim.Kit.alternate_damage(style)*scale)
	var reach:float=Sim.Target.reach(style,Sim.Kit.ALTERNATE)
	match style:
		0: return "%s damage • %.1f m • %.1fs guard • Shares 2 cooldown"%[amount,reach,Sim.Kit.BULWARK_GUARD]
		1: return "%s single-target damage • %.1f m • Shares 2 cooldown"%[amount,reach]
		2: return "%s above 60%% HP, %s otherwise • %.1f m • Shares 2 cooldown"%[Sim.Kit.amount(Sim.Kit.OPENER_DAMAGE*scale),amount,reach]
		_: return "Heal %d HP • %.1f m • Shares 2 cooldown"%[Sim.Kit.PULSE_HEAL,reach]+(" • Hunt assist" if realm_build>=Sim.HUNT_SUPPORT_BUILD else " • No damage")

func action_help(me:Dictionary)->String:
	if not trial.joined or trial.link_stalled or trial.departing: return ""
	var hover:=hot_slot(get_local_mouse_position())
	if hover>0:
		if hover==Sim.Kit.ALTERNATE: return alternate_help(me,trial.realm_build)
		if hover==4 and trial.realm_build>=Sim.Armguard.BUILD:
			if trial.realm_build>=Sim.Counter.BUILD: return "Dodge • %.2fs protection • evade a warned attack for a counter"%Sim.Armguard.guard(me)
			return "Dodge • %.2fs protection • %s"%[Sim.Armguard.guard(me),Sim.Armguard.NAMES[Sim.Armguard.tier(me)]]
		if hover in [1,2] and trial.realm_build>=Sim.Kit.BUILD: return damage_help(me,trial.advancement,hover,trial.realm_build)
		return ability_help(me.style,4 if hover==Sim.Supplies.DRINK else hover-1)
	return field_hint(me,trial.supplies,trial.frame.get("foes",{}),not trial.selected_target().is_empty(),trial.targeting_available(),trial.recall_available(),trial.current_route(),trial.frame.get("story",[]))

func action_icon(at:Vector2,style:int,i:int,c:Color):
	# Original simple glyphs: blades, star/focus, two strikes, healing
	# and movement chevrons. No borrowed icon art or texture allocations.
	match i:
		0:
			if style in [0,2]:
				draw_line(at+Vector2(-8,8),at+Vector2(8,-10),c,4,true)
				draw_line(at+Vector2(-9,0),at+Vector2(0,9),c,2,true)
			else:
				draw_circle(at,7,c,false,2,true)
				draw_line(at+Vector2(-10,8),at+Vector2(10,-8),c,2,true)
		1:
			if style==0:
				draw_line(at+Vector2(-10,5),at+Vector2(0,-8),c,4,true)
				draw_polyline(PackedVector2Array([at+Vector2(-10,9),at+Vector2(-4,4),at+Vector2(1,9),at+Vector2(9,2)]),c,2,true)
			elif style==1:
				draw_colored_polygon(PackedVector2Array([at+Vector2(0,-12),at+Vector2(4,-3),at+Vector2(12,0),at+Vector2(4,3),at+Vector2(0,12),at+Vector2(-4,3),at+Vector2(-12,0),at+Vector2(-4,-3)]),c)
			elif style==2:
				for dx in [-5,5]: draw_line(at+Vector2(dx-5,10),at+Vector2(dx+5,-10),c,3,true)
			else:
				draw_arc(at,10,0,TAU,28,c,2,true)
				draw_line(at+Vector2(-6,0),at+Vector2(6,0),c,3,true)
				draw_line(at+Vector2(0,-6),at+Vector2(0,6),c,3,true)
		2:
			if style==3:
				draw_line(at+Vector2(-8,0),at+Vector2(8,0),c,4,true)
				draw_line(at+Vector2(0,-8),at+Vector2(0,8),c,4,true)
			else:
				draw_arc(at,10,-PI*.82,PI*.82,20,c,3,true)
				draw_line(at+Vector2(-5,7),at+Vector2(0,11),c,2,true)
				draw_line(at+Vector2(5,7),at+Vector2(0,11),c,2,true)
		3:
			for dx in [-6,4]: draw_polyline(PackedVector2Array([at+Vector2(dx-3,-8),at+Vector2(dx+4,0),at+Vector2(dx-3,8)]),c,3,true)
		4: bag.icon(self,at,{"id":"tonic","color":c,"relic":0})
		5:
			if style==0:
				draw_polyline(PackedVector2Array([at+Vector2(-9,-9),at+Vector2(9,-9),at+Vector2(7,4),at+Vector2(0,12),at+Vector2(-7,4),at+Vector2(-9,-9)]),c,2,true)
				draw_line(at+Vector2(0,-5),at+Vector2(0,5),c,3,true)
			elif style==1:
				draw_line(at+Vector2(-10,10),at+Vector2(8,-8),c,4,true)
				draw_polyline(PackedVector2Array([at+Vector2(-1,-8),at+Vector2(9,-9),at+Vector2(8,1)]),c,2,true)
			elif style==2:
				draw_line(at+Vector2(-10,8),at+Vector2(9,-9),c,3,true)
				draw_line(at+Vector2(-8,-4),at+Vector2(3,7),c,2,true)
				draw_arc(at,12,-PI*.95,-PI*.2,16,c,1.5,true)
			else:
				draw_arc(at,11,0,TAU,32,c,2,true)
				draw_line(at+Vector2(-6,0),at+Vector2(6,0),c,3,true)
				draw_line(at+Vector2(0,-6),at+Vector2(0,6),c,3,true)

func action_bar(me:Dictionary):
	var cooldowns:Array=[me.basic,me.power,me.heal,me.dodge,me.heal,me.power]
	var indices:=action_indices()
	var counter:Dictionary=trial.counter_status()
	for slot in range(indices.size()):
		var i:int=indices[slot]
		var r:=slot_rect(slot)
		var cooldown:float=cooldowns[i]
		var usable:bool=trial.joined and not trial.link_stalled and not trial.departing and me.hp>0. and (i!=4 or trial.supplies[2]>0)
		var tint:=Color(["#edb779","#bdc9ff","#8ee5b0","#a6d8f3","#75e5d4","#dac2ff"][i]) if usable else DIM.darkened(.3)
		if cooldown>.01: tint=tint.darkened(.35)
		draw_rect(r,Color("#132431ee"))
		draw_rect(r.grow(-1),Color(tint,.6),false,1.)
		if i==0 and counter.get("state")==Sim.Counter.READY:
			draw_rect(r.grow(-1),Color("#83f8d1"),false,2.)
			draw_rect(Rect2(r.position+Vector2(3,3),Vector2(76*clampf(counter.seconds/3.,0.,1.),3)),Color("#83f8d1"))
		text(r.position+Vector2(6,14),["1","2","3","Shift","5","6"][i],11,GOLD)
		action_icon(r.position+Vector2(41,27),me.style,i,tint)
		center(r.position+Vector2(41,54),ability_name(me.style,i),11,CYAN if usable and cooldown<=.01 else DIM)
		if i==4: text(r.position+Vector2(57,14),"×%d"%trial.supplies[2],11,DIM)
		if cooldown>.01:
			draw_rect(Rect2(r.position+Vector2(2,36),Vector2(78,12)),Color("#101c2aee"))
			center(r.position+Vector2(41,46),"%.1fs"%cooldown,11,GOLD)

func controls_footer():
	var help:="WASD move  •  RMB orbit  •  E interact  •  M routes  •  I bag  •  L story"
	if not trial.advancement.is_empty(): help+="  •  K skills"
	if trial.targeting_available(): help+="  •  Tab target"
	if trial.recall_available(): help+="  •  U return"
	if not is_instance_valid(trial.local_root): help+="  •  Enter chat"
	draw_rect(Rect2(0,size.y-21,size.x,21),Color(BG,.84))
	center(Vector2(size.x*.5,size.y-6),help,12,DIM)

func action_prompt(note:String):
	if note.is_empty(): return
	var width:=minf(size.x-20,maxf(384.,font.get_string_size(note,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x+24.))
	panel(Rect2(size.x*.5-width*.5,size.y-125,width,32))
	center(Vector2(size.x*.5,size.y-104),note,12 if width<font.get_string_size(note,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x+22 else 14,GOLD)

func exploring()->bool:
	if not is_instance_valid(trial): return false
	if not is_instance_valid(trial.local_root) and (not trial.wants_realm or trial.chat_open): return false
	var frame:Dictionary=trial.frame
	if frame.get("phase","")!="outpost" or frame.hub_fault or trial.current_route() not in ["story","free","commission","auto","rescue","river","meeting","forge","tonic","armor_recipe","weapon_recipe","signal_shelter"]: return false
	var me:Dictionary=frame.players.get(trial.local_id(),{})
	if me.is_empty() or me.p.length()<=23 or me.hp<me.max_hp or trial.atlas_notice_age>0: return false
	if not trial.danger.is_empty() or not trial.selected_target().is_empty(): return false
	if frame.foes.values().any(func(e):return e.p.distance_to(me.p)<19): return false
	return Sim.HUNTS.all(func(site):return me.p.distance_to(site)>27)

# A north arrow would point the wrong way after an orbit. Project the goal
# into the same yaw-relative frame used by WASD, including behind the player.
func objective_card(me:Dictionary):
	var mode:String=trial.current_route()
	var route:Dictionary=trial.route()
	var x:=size.x*.5
	var location:String=Sim.Land.title(me.p,trial.modern_crossings()) if me.p.length()>23 else "Eldryth Waystation"
	var landmark:=Landmarks.nearby(me.p,48.)
	if landmark>=0: location=Landmarks.NAMES[landmark]
	var camp:=Sim.Camps.nearby(me.p,28.) if trial.camp_services else -1
	if camp>=0: location=Sim.Camps.NAMES[camp]
	var detail:="M   Choose a route"
	var title:="EXPLORATION"
	if mode=="story":
		title="MAIN STORY"
		var book:Array=trial.frame.get("story",Sim.Story.EMPTY)
		var i:int=route.get("chapter",Wayfinder.chapter(trial.frame,me.p))
		if not book[7] and not Sim.Story.finished(book):
			if Wayfinder.unknown(trial.frame,i): detail="An echo of the Eternal Order"
			elif not book[i]: detail="Tidewatch Refuge" if i==0 else Sim.Land.NAMES[i]
			elif Sim.Story.ready(book[i],i): detail="Reward ready   •   2 Aether"
			else: detail="Fragments %d/3    •    Guardians %d/%d"%[Sim.Story.count(book[i]&7),Sim.Story.count((book[i]>>3)&127),Sim.Story.Lore.REGIONS[i].count]
	elif mode=="signal_shelter":
		title="SIGNAL SHELTER"
		detail=route.get("detail","J   Choose another route")
	elif mode in ["forge","tonic","armor_recipe","weapon_recipe"]:
		title="CRAFTING"
		detail=route.get("detail","I   Inventory   •   T   Main story")
	elif mode in ["rescue","river","meeting"]:
		title=("EXPLORE" if trial.meeting.target.get("scout",false) else "MEET UP") if mode=="meeting" else "NERI’S CALL" if mode=="rescue" else "RIVERSTRIDE"
		detail=route.get("detail","T   Main story")
	elif mode=="commission":
		title="LUMEN COMMISSION"
		detail="E   Interact when close    •    T   Main story"
	if route.get("trail",false):
		title="TRAIL JOURNEY" if mode!="story" else "MAIN STORY • ON THE ROAD"
		detail=route.get("detail","Follow the tan trade trail")
	var goal:String=route.get("line","Explore freely")
	var target:Variant=route.get("p")
	var ox:=x+31 if target is Vector3 else x
	if target is Vector3:
		var d:Vector3=target-me.p
		var metres:=Vector2(d.x,d.z).length()
		var at:=Vector2(x-161,53)
		draw_circle(at,20,Color("#0b1926"))
		draw_arc(at,20,0,TAU,40,GOLD,1.4,true)
		if not Wayfinder.precision(route,me.p):
			center(at+Vector2(0,5),Wayfinder.bearing_hint(me.p,target).split(" • ")[0],14,GOLD)
		elif metres<=2.5: draw_circle(at,6,CYAN)
		else:
			var local:=d.rotated(Vector3.UP,-trial.yaw)
			var dir:=Vector2(local.x,local.z).normalized()
			var side:=dir.orthogonal()
			draw_colored_polygon(PackedVector2Array([at+dir*15,at-dir*10+side*10,at-dir*5,at-dir*10-side*10]),GOLD)
		center(Vector2(at.x,94),"%d m"%roundi(metres) if metres<1000 else "%.1f km"%(metres*.001),13,GOLD)
	center(Vector2(ox,39),title+"   •   "+location,12,GOLD)
	center(Vector2(ox,64),goal,17 if font.get_string_size(goal,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x<316 else 14,Color.WHITE)
	center(Vector2(ox,91),detail,13,CYAN)

func exploration_hud(me:Dictionary):
	var name_:=Sim.Land.title(me.p,trial.modern_crossings())
	var landmark:=Landmarks.nearby(me.p,48.)
	if landmark>=0: name_=Landmarks.NAMES[landmark]
	var camp:=Sim.Camps.nearby(me.p,28.) if trial.camp_services else -1
	if camp>=0: name_=Sim.Camps.NAMES[camp]
	var heading:String=["N","NW","W","SW","S","SE","E","NE"][posmod(roundi(trial.yaw/(PI*.25)),8)]
	var x:=size.x*.5
	if trial.current_route() in ["story","commission","rescue","river","meeting","forge","tonic","armor_recipe","weapon_recipe","signal_shelter"]:
		panel(Rect2(x-200,16,400,104))
		objective_card(me)
		if trial.gear_notice_age>0:
			panel(Rect2(x-181,124,362,29))
			center(Vector2(x,144),trial.gear_notice,13,GOLD)
	else:
		var base:=Rect2(x-110,16,220,33)
		draw_rect(base,Color(BG,.78))
		draw_line(base.position+Vector2(0,33),base.end,GOLD,1.)
		center(Vector2(x,38),heading+"    •    "+name_,16,GOLD)
		if trial.gear_notice_age>0 and not trial.journal_open and not trial.armory_open:
			panel(Rect2(x-181,54,362,29))
			center(Vector2(x,74),trial.gear_notice,13,GOLD)
	var top:=18. if size.x>=970 else 128.
	var own:=Rect2(18,top,248,65)
	panel(own)
	text(own.position+Vector2(12,20),fit_name(me.name,""),15,GOLD)
	text(own.position+Vector2(12,39),"%s  •  %d / %d HP"%[Sim.STYLES[me.style],me.hp,me.max_hp],12,CYAN)
	bar(Rect2(own.position+Vector2(12,46),Vector2(224,7)),me.hp,me.max_hp,CYAN)
	var has_ally:bool=trial.frame.players.size()>1 or distant_company()
	trail_sign_card(me,own.end.y+8+(80 if has_ally else 0))
	var note:String=trial.prompt()
	if note.is_empty(): note=action_help(me)
	action_prompt(note)
	action_bar(me)
	controls_footer()

# Sign cards must also work while injured (the normal roster HUD), not
# just at full health. Avoid blocking chat, targeting, or danger warnings.
func trail_sign_card(me:Dictionary,top:float):
	if trial.chat_open or trial.link_stalled or not trial.danger.is_empty() or not trial.selected_target().is_empty():return
	if me.hp<=0 or trial.frame.foes.values().any(func(e):return e.p.distance_to(me.p)<19):return
	var sign:int=trial.nearby_waymark(me.p)
	if sign<0:return
	var signs=preload("res://trail_waymarks.gd")
	var rows:=signs.lines(signs.SIGNS[sign]).split("\n")
	var sign_rect:=Rect2(18,top,248,30+rows.size()*19)
	if sign_rect.end.y>size.y-136:return
	panel(sign_rect)
	text(sign_rect.position+Vector2(12,20),"NEARBY TRAIL SIGN",12,GOLD)
	for j in rows.size(): text(sign_rect.position+Vector2(12,40+j*19),rows[j],13,Color.WHITE)

func hot_slot(p:Vector2)->int:
	if not is_instance_valid(trial) or trial.map_open or trial.journal_open or trial.armory_open or trial.chat_open or not trial.joined or trial.link_stalled or trial.departing: return 0
	if not trial.frame.get("players",{}).has(trial.local_id()): return 0
	var indices:=action_indices()
	for slot in range(indices.size()):
		var i:int=indices[slot]
		if slot_rect(slot).has_point(p): return Sim.Supplies.DRINK if i==4 else Sim.Kit.ALTERNATE if i==5 else i+1
	return 0

static func layout(view:Vector2,party_size:int,linking:bool,host:bool,realm:=false,quest:=false)->Dictionary:
	var objective:=Rect2(view.x*.5-200,16,400,126 if quest else 104 if linking else 68)
	var side_y:=18.0 if view.x>=970 else objective.end.y+8
	var row_h:=(19.0 if view.y<620 else 25.0) if realm and party_size>Sim.MAX_PLAYERS else 39.0 if quest and view.y<620 and view.x<970 else 42.0 if view.y<620 and view.x<970 else 51.0
	var party:=Rect2(18,side_y,252,maxf(76,42+party_size*row_h))
	var link:=Rect2(view.x-222,side_y,204,113 if realm else 94 if host else 74)
	var prompt:=Rect2(view.x*.5-211,view.y-125,422,32)
	var radar:=Rect2(link.position.x,link.end.y+12,204,164)
	return {"objective":objective,"party":party,"connection":link,"prompt":prompt,
		"radar":radar,"radar_visible":linking and radar.end.y<prompt.position.y,
		"row_h":row_h}

func fit_name(name_:String,suffix:String)->String:
	var clipped:=name_
	while clipped.length()>1 and font.get_string_size(clipped+suffix,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x>220:
		clipped=clipped.left(-1)
	return clipped+("…" if clipped!=name_ else "")+suffix

func relay_radar(s:Dictionary,who:int,r:Rect2):
	panel(r)
	text(r.position+Vector2(12,20),"RELAY POSITIONS",13,GOLD)
	var map:=Rect2(r.position+Vector2(37,29),Vector2(130,122))
	draw_rect(map,Color("#243a4a"))
	draw_rect(map,Color("#56747e"),false,1)
	for i in range(int(s.link_required)):
		var p:=radar_at(map,trial.Sim.RELAYS[i])
		var lit:bool=(int(s.link_mask)&(1<<i))!=0
		draw_circle(p,9,CYAN if lit else GOLD)
		center(p+Vector2(0,4),str(i+1),11,BG)
	for id in s.players:
		var p:=radar_at(map,s.players[id].p)
		draw_circle(p,4.4,Color.WHITE if id==who else Color("#9fe7aa") if s.players[id].hp>0 else RED)
	for e in s.foes.values(): draw_circle(radar_at(map,e.p),4.0,RED)
	rally_radar(map,0)

# North-up and player-centred. Only the selected destination and explicit
# party pings and the selected ally can point outside the local view. No new survey data is sent.
const RIM:=78.
const AMBER=Color("#ffcf65")
const ALLY=Color("#7df1ac")

static func offset_on_map(origin:Vector3,pos:Vector3,radius:float)->Vector2:
	return Vector2(pos.x-origin.x,pos.z-origin.z)*(RIM/radius)

func mark(at:Vector2,symbol:String,colour:Color):
	draw_circle(at,8.5,BG)
	draw_circle(at,7.,colour)
	center(at+Vector2(0,4),symbol,11,BG)

func needle(at:Vector2,dir:Vector2,colour:Color):
	var side:=dir.orthogonal()
	var shape:=PackedVector2Array([at+dir*10,at-dir*7+side*7,at-dir*4,at-dir*7-side*7])
	draw_colored_polygon(shape,colour)
	shape.append(shape[0])
	draw_polyline(shape,BG,1.6,true)

const Partner=preload("res://travel_partner.gd")
var partner_rows:Dictionary={}

func select_partner(at:Vector2)->bool:
	for id in partner_rows:
		if partner_rows[id].has_point(at):
			if trial.joined and not trial.link_stalled and not trial.departing:
				trial.partner.choose(id,trial.frame.players,trial.local_id())
			return true
	return false

func ally_badge(at:Vector2,delta:Vector3,down:bool):
	var color:=RED if down else Partner.MINT
	draw_circle(at,15,BG)
	draw_arc(at,14,0,TAU,32,color,1.4,true)
	if delta.length()<2.0: draw_circle(at,5,color)
	else:
		var local:=delta.rotated(Vector3.UP,-trial.yaw)
		needle(at,Vector2(local.x,local.z).normalized(),color)

func distant_company()->bool:
	var counts:Array=trial.frame.get("world_counts",[])
	return counts.reduce(func(n,v):return int(n)+int(v),0)>trial.frame.players.size()

func quiet_partner(roster:Dictionary,who:int):
	if trial.link_stalled: return
	if roster.size()<2:
		if distant_company():
			var notice:=Rect2(18,91 if size.x>=970 else 201,248,55)
			panel(notice)
			text(notice.position+Vector2(12,21),"Allies in other areas",14,CYAN)
			text(notice.position+Vector2(12,42),"H   Meet at Waystation   •   Enter chat",12,DIM)
		return
	var id:int=trial.partner.peer
	var active:=roster.has(id)
	var r:=Rect2(18,91 if size.x>=970 else 201,248,72 if active else 33)
	panel(r)
	if not active:
		text(r.position+Vector2(12,22),"G   Locate ally   •   %d in area"%roster.size(),14,CYAN)
		return
	var p:Dictionary=roster[id]
	var delta:Vector3=p.p-roster[who].p
	ally_badge(r.position+Vector2(24,27),delta,p.hp<=0)
	text(r.position+Vector2(48,22),ally_name(p.name),15,Partner.MINT)
	text(r.position+Vector2(48,41),Partner.metres(delta.length())+"   •   "+("Down" if p.hp<=0 else Sim.STYLES[p.style]),13,RED if p.hp<=0 else DIM)
	text(r.position+Vector2(12,61),"V   Face    P   Rally    H   Meet up",12,DIM)
	partner_rows[id]=r

func ally_name(value:String)->String:
	var clipped:=value
	while font.get_string_size(clipped,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x>174: clipped=clipped.left(-1)
	return clipped+"…" if value!=clipped else value

func hub_radar(s:Dictionary,who:int):
	if not s.players.has(who): return
	var me:Dictionary=s.players[who]
	var origin:Vector3=me.p
	var radius:=26.+44.*smoothstep(20.,45.,origin.length())
	var c:=Vector2(size.x-120,124 if size.x>=900 else 225)
	draw_circle(c,100,Color("#0a1925ed"),true,-1,true)
	draw_arc(c,99.,0,TAU,96,Color("#ba9963"),1.5,true)
	var tint:Color=Color("#71a785") if Sim.Land.apron(origin)<=0 else Sim.Land.COLORS[Sim.Land.nearest(origin)]
	draw_circle(c,RIM,tint.darkened(.68))
	# Trace the paths modelled on the ground near the Waystation.
	if Sim.Land.apron(origin)<radius:
		for axis in range(2):
			var path:=PackedVector2Array()
			for n in range(-20,21):
				var x:=origin.x+float(n)*radius/20.
				var z:=origin.z+float(n)*radius/20.
				var world:=Vector3(x,0,4.+4.*cos(x*.11) if x>=Sim.COAST_X else 8.+2.*sin(x*.14)) if axis==0 else Vector3(4.*sin(z*.12),0,z)
				if absf(world.x)<=17 and absf(world.z)<=20:
					if axis==0: world.z=11
					else: world.x=0
				var delta:=offset_on_map(origin,world,radius)
				if delta.length()<RIM-4 and Sim.Land.apron(world)<10: path.append(c+delta)
				else:
					if path.size()>1: draw_polyline(path,Color("#c2ad805e"),4,true)
					path.clear()
			if path.size()>1: draw_polyline(path,Color("#c2ad805e"),4,true)
	for segment in Sim.Land.Wild.Trails.nearby(origin,radius*.92,trial.modern_crossings()):
		var a:=offset_on_map(origin,segment[0],radius)
		var b:=offset_on_map(origin,segment[1],radius)
		if a.length()<RIM and b.length()<RIM: draw_line(c+a,c+b,Color("#cfb58c"),3.,true)
	for ring in [.5,1.]: draw_arc(c,RIM*ring,0,TAU,80,Color("#e9efd248"),1.,true)
	for j in range(24):
		var dir:=Vector2.UP.rotated(j*TAU/24.)
		if j%6==0:
			center(c+dir*88+Vector2(0,4),["N","E","S","W"][j/6],12,AMBER if j==0 else DIM)
		else: draw_line(c+dir*79,c+dir*(85 if j%3==0 else 82),DIM,1,true)
	var forward:=Vector2.UP.rotated(-trial.yaw)
	var cone:=PackedVector2Array([c])
	for n in range(-8,9): cone.append(c+forward.rotated(.061*n)*RIM)
	draw_colored_polygon(cone,Color("#c8fcfe21"))
	var opportunity:=trail_opportunity(me,s)
	if not opportunity.is_empty():
		# A broad rim arc suggests a direction without turning gathering into
		# an exact GPS pin. The physical object still has to be found in-world.
		var opportunity_direction:=offset_on_map(origin,opportunity.p,radius).normalized()
		var opportunity_angle:=opportunity_direction.angle()
		draw_arc(c,RIM-7.,opportunity_angle-.25,opportunity_angle+.25,18,opportunity.color,5.,true)
		draw_circle(c+opportunity_direction*(RIM-7.),3.2,opportunity.color)
	var route:Dictionary=trial.route()
	var target:Variant=route.get("p")
	var delta_goal:=Vector2.ZERO
	if target is Vector3:
		delta_goal=offset_on_map(origin,target,radius)
		if Wayfinder.precision(route,origin):
			var limit:=minf(RIM,delta_goal.length())
			for d in range(14,int(limit)-6,7): draw_circle(c+delta_goal.normalized()*d,1.65,AMBER)
	var points:Array=[[Sim.STEWARD,"!",CYAN],[Sim.WORKSHOP,"F",CYAN],[Atlas.CARTOGRAPHER,"!",CYAN]]

	if origin.z< -355.:
		var bend:int=(s.get("ray",0)>>3)&3
		for i in range(3):
			if not (s.get("ray",0)&(1<<i)): points.append([Sim.RayEvent.stake(bend,i),"×",Wayfinder.River.ROSE])
		if not me.glass&Sim.Dial.MEMORY: points.append([Sim.Dial.DIAL,"◈",CYAN])
		for i in range(Sim.Dial.SITES.size()):
			if Sim.Dial.available(me.glass,i): points.append([Sim.Dial.SITES[i],"✦",GOLD])
	for i in range(Landmarks.POINTS.size()):
		if origin.distance_to(Landmarks.POINTS[i])<radius: points.append([Landmarks.POINTS[i],"◈",Landmarks.TINTS[i]])
	for i in trial.near_relays:
		if origin.distance_to(Sim.Relays.POINTS[i])<radius:
			points.append([Sim.Relays.POINTS[i],"◇",Sim.Relays.TINTS[i] if trial.near_relays[i].mask!=Sim.Relays.RESTING else DIM])

	for i in range(Sim.Dispatch.ROUTES.size()):
		if trial.dispatch_view.get("near",0)&(1<<i): points.append([Sim.Dispatch.ROUTES[i][0],"D",Sim.Dispatch.COLORS[i]])

	if trial.camp_services:
		for i in range(Sim.Camps.POINTS.size()):
			if origin.distance_to(Sim.Camps.POINTS[i])<radius: points.append([Sim.Camps.POINTS[i],"F",Sim.Camps.COLOR])
	var town:=Sim.Land.Sites.nearby(origin)
	if town>=0:
		var base:Vector3=Sim.Land.SITES[town]
		var bits:int=s.get("story",Sim.Story.EMPTY)[town]
		if not (bits&Sim.Story.CLAIM):
			points.append([base+Sim.Story.GUIDE,"?" if Sim.Story.ready(bits,town) else "!",GOLD])
			# Memories remain physical discoveries, not pre-acceptance GPS
			# targets or a list of every unclaimed fragment on the radar.
			if bits&Sim.Story.TALK:
				for j in range(3):
					var shard:Vector3=base+Sim.Story.SHARDS[j]
					if not (bits&(1<<j)) and origin.distance_to(shard)<=12.: points.append([shard,"◆",CYAN])
	for item in points:
		var delta:=offset_on_map(origin,item[0],radius)
		if delta.length()>RIM-7 or delta.length()<10 or item[0]==target: continue
		mark(c+delta,item[1],item[2])
	for foe in s.foes.values():
		var delta:=offset_on_map(origin,foe.p,radius)
		if delta.length()>RIM-4: continue
		draw_circle(c+delta,5,BG)
		draw_circle(c+delta,3.7,RED)
	for other in s.players.values():
		if other.id==who: continue
		var delta:=offset_on_map(origin,other.p,radius)
		if delta.length()>RIM-5.: continue
		var at:=c+delta
		draw_circle(at,6,BG)
		draw_circle(at,4,ALLY if other.hp>0 else RED)
	for ping in trial.rally_markers.values():
		var at:=c+offset_on_map(origin,ping.p,radius).limit_length(RIM-6.)
		draw_arc(at,8,0,TAU,22,ALLY,2,true)
		draw_circle(at,2.,ALLY)
	if target is Vector3 and not Wayfinder.precision(route,origin):
		var angle:=delta_goal.angle()
		draw_arc(c,RIM-1.,angle-.24,angle+.24,18,AMBER,4.,true)
	elif delta_goal.length()>RIM-7:
		needle(c+delta_goal.normalized()*(RIM-5),delta_goal.normalized(),AMBER)
	elif target is Vector3:
		var at:=c+delta_goal
		draw_arc(at,12.,0,TAU,32,AMBER,2.2,true)
		if delta_goal.length()>12: mark(at,"!" if not route.get("hostile",false) else "×",AMBER)
	# Use a separate inner rim so a matching gold quest bearing stays visible.
	var buddy:int=trial.partner.peer
	if s.players.has(buddy) and not trial.link_stalled:
		var person:Dictionary=s.players[buddy]
		var offset:=offset_on_map(origin,person.p,radius)
		var tone:=Partner.MINT if person.hp>0 else RED
		if offset.length()>RIM-8:
			needle(c+offset.normalized()*(RIM-22),offset.normalized(),tone)
		else:
			draw_arc(c+offset,9,0,TAU,24,tone,2.2,true)
	needle(c,forward,Color.WHITE)
	var legend:=Rect2(c+Vector2(-97,104),Vector2(194,25))
	draw_rect(legend,Color(BG,.94))
	center(legend.position+Vector2(33,17),"◆ Goal",12,AMBER)
	center(legend.position+Vector2(94,17),"● Ally",12,ALLY)
	center(legend.position+Vector2(158,17),"● Foe",12,RED)

func trail_opportunity(me:Dictionary,s:Dictionary)->Dictionary:
	return TrailSense.find(me.p,s,trial.near_herbs,trial.near_veins,trial.near_landmarks,trial.near_loot,trial.supplies)

func opportunity_card(me:Dictionary,s:Dictionary):
	var opportunity:=trail_opportunity(me,s)
	if opportunity.is_empty(): return
	var radar_y:=124. if size.x>=900 else 225.
	var card:=Rect2(size.x-230,radar_y+160,220,53)
	panel(card)
	text(card.position+Vector2(11,19),opportunity.glyph+"  "+opportunity.title,14,opportunity.color)
	text(card.position+Vector2(11,39),opportunity.direction+"  •  "+opportunity.band,12,CYAN)

func wild_radar(s:Dictionary,who:int,r:Rect2):
	panel(r)
	text(r.position+Vector2(12,20),"SIGNAL POSITIONS",13,GOLD)
	var map:=Rect2(r.position+Vector2(37,29),Vector2(130,122))
	draw_rect(map,Color("#282b3a"))
	draw_rect(map,Color("#657180"),false,1)
	var retreat:=radar_at(map,trial.Sim.WILD_CAMP)
	draw_circle(retreat,7,DIM)
	center(retreat+Vector2(0,4),"R",10,BG)
	for i in range(3):
		var at:=radar_at(map,trial.Sim.WILD_SITES[i])
		var stage:=2 if (int(s.wild_attuned)&(1<<i))!=0 else 1 if (int(s.wild_defeated)&(1<<i))!=0 else 0
		draw_circle(at,9,[RED,GOLD,CYAN][stage])
		center(at+Vector2(0,4),str(i+1),11,BG)
	var local:Dictionary=s.players.get(who,{})
	if not local.is_empty():
		var stage:int=local.atlas
		if stage==1:
			var scout:=radar_at(map,Atlas.SCOUT)
			draw_circle(scout,7,GOLD)
			center(scout+Vector2(0,4),"S",10,BG)
		for i in range(Atlas.POINTS.size()):
			if Atlas.can_chart(stage,i):
				var echo:=radar_at(map,Atlas.POINTS[i])
				draw_circle(echo,5,Atlas.COLOR)
				center(echo+Vector2(0,3),"E",9,BG)
		atlas_radar(s,who,map)
	for e in s.foes.values(): draw_circle(radar_at(map,e.p),3.7,RED)
	for id in s.players:
		draw_circle(radar_at(map,s.players[id].p),4,Color.WHITE if id==who else Color("#9fe7aa") if s.players[id].hp>0 else DIM)
	rally_radar(map,0)

func frontier_at(map:Rect2,p:Vector3)->Vector2:
	return map.position+Vector2((p.x+Frontier.EXTENT.x)/(2*Frontier.EXTENT.x)*map.size.x,(p.z+Frontier.EXTENT.y)/(2*Frontier.EXTENT.y)*map.size.y)

func frontier_radar(s:Dictionary,who:int,r:Rect2):
	panel(r)
	text(r.position+Vector2(12,20),"HEARTWOOD FRONTIER",13,GOLD)
	var map:=Rect2(r.position+Vector2(37,29),Vector2(130,122))
	draw_rect(map,Color("#243d34"))
	draw_rect(map,Color("#56747e"),false,1)
	var safe_y:=frontier_at(map,Vector3(0,0,Frontier.SAFE_Z)).y
	draw_rect(Rect2(map.position.x,safe_y,map.size.x,map.end.y-safe_y),Color("#466e54"))
	for entry in [[Frontier.CAMP,"R"],[Frontier.WARDEN,"W"]]:
		var at:=frontier_at(map,entry[0])
		draw_circle(at,8,Frontier.COLOR if entry[1]=="R" else GOLD)
		center(at+Vector2(0,4),entry[1],11,BG)
	for e in s.foes.values(): draw_circle(frontier_at(map,e.p),5 if e.profile.id=="heartwood" else 3.7,RED)
	for id in s.players: draw_circle(frontier_at(map,s.players[id].p),4,Color.WHITE if id==who else Color("#9fe7aa") if s.players[id].hp>0 else DIM)
	rally_radar(map,1)

func rally_radar(map:Rect2,kind:int):
	for entry in trial.rally_markers.values():
		var at:=frontier_at(map,entry.p) if kind==1 else reservoir_at(map,entry.p) if kind==2 else radar_at(map,entry.p)
		draw_arc(at,9,0,TAU,24,Social.RALLY_COLOR,2.0,true)
		draw_circle(at,2.7,Social.RALLY_COLOR)

func atlas_radar(s:Dictionary,who:int,map:Rect2):
	var me:Dictionary=s.players.get(who,{})
	if me.is_empty(): return
	var destination:Variant=Atlas.target(me.atlas,s.phase,me.p)
	if destination is Vector3: draw_arc(radar_at(map,destination),11,0,TAU,22,GOLD,1.8,true)

func radar_at(r:Rect2,p:Vector3)->Vector2:
	if trial.frame.get("phase","")=="outpost":
		var me:Dictionary=trial.frame.players.get(trial.local_id(),{})
		if not me.is_empty() and me.p.length()>23: return waypoint_at(r,Sim.REACH,p)
		return r.get_center()+Vector2(p.x*3.55,p.z*2.85).limit_length(56)
	return r.position+Vector2((p.x+16)/32*r.size.x,(p.z+19)/38*r.size.y)

static func journal_rect(view:Vector2)->Rect2:
	var w:=minf(544.0,view.x-30)
	var h:=minf(448.0,view.y-24)
	return Rect2((view-Vector2(w,h))*.5,Vector2(w,h))

func memory(me:Dictionary,r:Rect2):
	var bits:int=me.glass
	var known:bool=(bits&Sim.Dial.MEMORY)!=0
	var fitted:bool=(bits&Sim.Dial.BOOTS)!=0
	var x:=r.position.x+22
	var y:=r.position.y
	text(Vector2(x,y+30),"A promise in brass" if known else "The river north of home",23,GOLD)
	text(Vector2(x,y+51),"Tab   Next adventure      J / Esc   Close",13,DIM)
	draw_line(Vector2(x,y+65),Vector2(r.end.x-22,y+65),Color("#466775"))
	var seal:=Vector2(r.get_center().x,y+122)
	draw_arc(seal,37,.28,TAU-.36,42,GOLD,2.3,true)
	for i in range(12):
		var d:=Vector2.RIGHT.rotated(i*TAU/12.)
		draw_line(seal+d*26,seal+d*32,GOLD,2.)
	draw_colored_polygon(PackedVector2Array([seal+Vector2.UP*23,seal+Vector2.RIGHT*10,seal+Vector2.DOWN*23,seal+Vector2.LEFT*10]),CYAN if known else DIM)
	if known:
		center(Vector2(seal.x,y+191),Sim.Dial.RECALL[me.people],14,GOLD)
		center(Vector2(seal.x,y+220),"A voice rises through the brass. It is yours.",15,Color.WHITE)
		center(Vector2(seal.x,y+246),"“When the Order sends me back, I’ll forget your name.",15,Color.WHITE)
		center(Vector2(seal.x,y+268),"Leave the flowers by the river. I’ll find you again.”",15,Color.WHITE)
	else:
		center(Vector2(seal.x,y+194),"Renn’s field notes",17,GOLD)
		center(Vector2(seal.x,y+225),"“Beyond the north ridge, the old dial casts two shadows.",15,Color.WHITE)
		center(Vector2(seal.x,y+249),"One follows the sun. The other follows you.”",15,Color.WHITE)
	draw_line(Vector2(x,y+291),Vector2(r.end.x-22,y+291),Color("#466775"))
	text(Vector2(x,y+321),"Riverstride   •   "+("Fitted" if fitted else "Renn’s workshop"),17,CYAN)
	text(Vector2(x,y+349),"Bound to your boots. Your relic slot stays free." if fitted else ("Memory recovered" if known else "Missing memory")+"     •     Sunweave   %d / 2"%Sim.Dial.count(bits),14,DIM)
	var task:=Sim.Dial.next(bits)
	if Sim.Dial.ready(bits) and trial.frame.phase=="outpost":
		task="Renn’s forge    •    "+Sim.Land.bearing(me.p,Sim.WORKSHOP)+"    •    E then 4 at the anvil"
	text(Vector2(x,y+380),task,14,GOLD)
	text(Vector2(x,y+411),"The soles hold firm in the Glassrun." if fitted else "The fitted soles improve wilderness speed and footing in rapids.",13,DIM)

func journey_board():
	var boxes:=Journey.layout(size)
	var r:Rect2=boxes.panel
	panel(r)
	var x:=r.position.x+16.
	var y:=r.position.y
	text(Vector2(x,y+29),"Your next adventure",23,GOLD)
	text(Vector2(x,y+49),"Tab  Realm journal / river notes    L  Story    J / Esc  Close",13,DIM)
	draw_line(Vector2(x,y+62),Vector2(r.end.x-16,y+62),Color("#466775"))
	var cards:Array=trial.journey_cards()
	if cards.is_empty():
		center(r.get_center(),"Waiting for your current realm state…",15,DIM)
		return
	for i in range(cards.size()):
		var card:Rect2=boxes.rows[i]
		var button:Rect2=boxes.buttons[i]
		var item:Dictionary=cards[i]
		draw_rect(card,Color("#1c3544"))
		if item.action==trial.current_route():draw_rect(card,CYAN,false,1.)
		var available:=button.position.x-card.position.x-20.
		var pos:=Vector2(card.position.x+10.,card.get_center().y)
		draw_string(font,pos+Vector2(0,-5),item.title,HORIZONTAL_ALIGNMENT_LEFT,available,16,GOLD)
		var detail_px:=13
		while detail_px>11 and font.get_string_size(item.detail,HORIZONTAL_ALIGNMENT_LEFT,-1,detail_px).x>available:detail_px-=1
		draw_string(font,pos+Vector2(0,14),item.detail,HORIZONTAL_ALIGNMENT_LEFT,available,detail_px,DIM)
		armory_button(button,"%d  %s"%[i+1,item.button],true)
	text(Vector2(x,r.end.y-13),"Optional suggestions • no automatic tracking or rewards",12,DIM)

func journal(me:Dictionary):
	draw_rect(Rect2(Vector2.ZERO,size),Color(0,0,0,.48))
	if trial.journey_page and not trial.story_page:
		journey_board()
		return
	var r:=journal_rect(size)
	draw_rect(r,Color(BG,.99))
	draw_rect(r,Color("#6d8d97"),false,1.5)
	var x:=r.position.x+22
	var y:=r.position.y
	if trial.story_page:
		story(me,r)
		return
	if trial.memory_page:
		memory(me,r)
		return
	text(Vector2(x,y+29),"Realm journal",23,GOLD)
	text(Vector2(x,y+49),"Tab   River notes      L   Story      J / Esc   Close      •   World stays live",13,DIM)
	draw_line(Vector2(x,y+61),Vector2(r.end.x-22,y+61),Color("#466775"))
	var stage:int=me.atlas
	var atlas_status:="Available" if stage==0 else "Return to Vey" if stage==Atlas.READY else "Complete" if stage==Atlas.COMPLETE else "In progress"
	text(Vector2(x,y+82),"Echo Atlas  •  "+atlas_status,18,CYAN)
	text(Vector2(x,y+104),"Vey seeks traces of the Eternal Order’s fractured light.",14,DIM)
	text(Vector2(x,y+127),("✓" if stage>0 else "○")+"  Speak to Cartographer Vey (A, Waystation)",14,CYAN if stage>0 else GOLD)
	text(Vector2(x,y+147),("✓" if stage>=2 else "○")+"  Receive Scout Maelin’s instrument (S, Ashglass)",14,CYAN if stage>=2 else GOLD if stage==1 else DIM)
	var sites:=""
	for i in range(3):
		var recorded:bool=(Atlas.mask(stage)&(1<<i))!=0
		sites+=("   " if i>0 else "")+("✓" if recorded else "○")+" "+Atlas.NAMES[i]
	text(Vector2(x,y+169),sites,13,CYAN if stage>=Atlas.READY else GOLD if stage>=2 else DIM)
	text(Vector2(x,y+191),("✓" if stage==Atlas.COMPLETE else "○")+"  Deliver atlas to Vey • Compass +8% movement",14,CYAN if stage==Atlas.COMPLETE else GOLD if stage==Atlas.READY else DIM)
	draw_line(Vector2(x,y+203),Vector2(r.end.x-22,y+203),Color("#466775"))
	text(Vector2(x,y+226),"Lumen Commission   •   Optional",17,GOLD)
	var commission:="Speak to Ilyra (!)" if not me.commission_active else "Deliver seal to Ilyra (!)" if me.seal==1 else "Forge seal (F)" if me.ore==3 else "Gather Lumenstone (%d / 3)"%me.ore
	text(Vector2(x,y+247),commission+"    •    Ward +%d HP"%trial.Sim.ward_bonus(me.commissions),14,DIM)
	draw_line(Vector2(x,y+260),Vector2(r.end.x-22,y+260),Color("#466775"))
	text(Vector2(x,y+282),"Realm expeditions",17,GOLD)
	text(Vector2(x,y+303),"Ashglass (W)  •  %d clears  •  Pathfinder +%d%% damage"%[me.expeditions,trial.Sim.sigil_bonus(me.expeditions)],14,DIM)
	text(Vector2(x,y+324),"Convergence (G)  •  %d clears  •  "%me.clears+trial.Store.rank(me.clears),14,DIM)
	text(Vector2(x,y+345),"Heartwood (H)  •  %d defenses  •  Recovery +%d HP"%[me.heartwood,Frontier.recovery_bonus(me.heartwood)],14,Frontier.COLOR)

	text(Vector2(x,y+367),"Tideglass (D)  •  %d clears  •  Dodge CD -%.1fs"%[me.tidal,Reservoir.dodge_bonus(me.tidal)],14,Reservoir.COLOR)

	if me.tidal>0:
		text(Vector2(x,y+392),"Sola’s song  •  Tideglass memory",15,GOLD)
		text(Vector2(x,y+414),"“I thought my mother sang it. Then I remembered my daughter.”",14,DIM)

func reservoir_at(map:Rect2,p:Vector3)->Vector2:
	return map.position+Vector2((p.x+Reservoir.EXTENT.x)/(2*Reservoir.EXTENT.x)*map.size.x,(p.z+Reservoir.EXTENT.y)/(2*Reservoir.EXTENT.y)*map.size.y)

func reservoir_radar(s:Dictionary,who:int,r:Rect2):
	panel(r)
	text(r.position+Vector2(12,21),"TIDEGLASS",14,GOLD)
	var map:=Rect2(r.position+Vector2(12,32),r.size-Vector2(24,44))
	draw_rect(map,Color("#344f62"))
	var safe_y:=reservoir_at(map,Vector3(0,0,Reservoir.SAFE_Z)).y
	draw_rect(Rect2(map.position.x,safe_y,map.size.x,map.end.y-safe_y),Color("#466e54"))
	if s.reservoir_state in [Reservoir.READY,Reservoir.PUMPS]:
		var flood_y:=reservoir_at(map,Vector3(0,0,Reservoir.FLOOD_Z)).y
		draw_line(Vector2(map.position.x,flood_y),Vector2(map.end.x,flood_y),GOLD,2)
	for entry in [[Reservoir.CAMP,"R"],[Reservoir.ENGINEER,"S"],[Reservoir.VALVES[0],"1"],[Reservoir.VALVES[1],"2"]]:
		var at:=reservoir_at(map,entry[0])
		draw_circle(at,8,Reservoir.COLOR if entry[1]=="R" or (entry[1]=="1" and (int(s.valve_mask)&1)!=0) or (entry[1]=="2" and (int(s.valve_mask)&2)!=0) else GOLD)
		center(at+Vector2(0,4),entry[1],11,BG)
	for e in s.foes.values(): draw_circle(reservoir_at(map,e.p),5 if e.profile.id=="tideglass" else 3.7,RED)
	for id in s.players: draw_circle(reservoir_at(map,s.players[id].p),4,Color.WHITE if id==who else Color("#9fe7aa") if s.players[id].hp>0 else DIM)
	rally_radar(map,2)

static func armory_layout(view:Vector2)->Dictionary:
	var width:=minf(590,view.x-24)
	var height:=minf(480,view.y-24)
	var r:=Rect2((view-Vector2(width,height))*.5,Vector2(width,height))
	var rows:Array[Rect2]=[]
	var buttons:Array[Rect2]=[]
	var rh:=minf(80,(height-231)/3)
	for i in range(3):
		var row:=Rect2(r.position+Vector2(18,91+i*rh),Vector2(width-36,rh-7))
		rows.append(row)
		buttons.append(Rect2(Vector2(row.end.x-146,row.position.y+(row.size.y-32)*.5),Vector2(134,32)))
	var stow:=Rect2(r.end-Vector2(160,62),Vector2(142,32))
	var stride:=Rect2(r.end-Vector2(164,127),Vector2(134,32))
	return {"stride":stride,"panel":r,"rows":rows,"buttons":buttons,"stow":stow}

func armory_hit(p:Vector2)->int:
	var boxes:=armory_layout(size)
	for i in range(3):
		if boxes.buttons[i].has_point(p): return i+1
	if boxes.stride.has_point(p): return 4
	if boxes.stow.has_point(p): return 0
	return -1

func relic_icon(at:Vector2,item:int,clr:Color):
	draw_circle(at,22,Color("#263d4a"))
	draw_circle(at,22,clr,false,1.5,true)
	match item:
		Gear.BULWARK:
			draw_colored_polygon(PackedVector2Array([at+Vector2(-11,-12),at+Vector2(11,-12),at+Vector2(11,3),at+Vector2(0,14),at+Vector2(-11,3)]),clr)
			draw_line(at+Vector2(0,-10),at+Vector2(0,10),BG,2)
		Gear.PRISM:
			draw_colored_polygon(PackedVector2Array([at+Vector2(0,-15),at+Vector2(12,0),at+Vector2(0,15),at+Vector2(-12,0)]),clr)
			draw_line(at+Vector2(0,-15),at+Vector2(0,15),BG,1.5)
			draw_line(at+Vector2(-12,0),at+Vector2(12,0),BG,1.5)
		Gear.HEARTROOT:
			draw_circle(at,8,clr)
			draw_arc(at,13,-PI*.8,PI*.8,12,clr,2,true)
			draw_line(at+Vector2(0,9),at+Vector2(0,-15),clr,2,true)
			draw_line(at+Vector2(0,-6),at+Vector2(8,-12),clr,2,true)

func armory_button(r:Rect2,label:String,enabled:bool,selected:=false):
	draw_rect(r,Color("#35505a") if enabled else Color("#233641"))
	draw_rect(r,GOLD if selected else CYAN if enabled else Color("#46616e"),false,1.0)
	center(r.get_center()+Vector2(0,5),label,13,GOLD if selected else CYAN if enabled else DIM)

func skill_boxes()->Dictionary:
	var w:=minf(590.,size.x-24.)
	var h:=minf(420.,size.y-24.)
	var rect:=Rect2((size-Vector2(w,h))*.5,Vector2(w,h))
	var rows:Array[Rect2]=[]
	var buttons:Array[Rect2]=[]
	var rh:=(h-155.)/3.
	for i in range(3):
		var row:=Rect2(rect.position+Vector2(18,112+i*rh),Vector2(w-36,rh-6))
		rows.append(row)
		buttons.append(Rect2(row.end-Vector2(124,row.size.y*.5+15),Vector2(112,30)))
	return {"rect":rect,"rows":rows,"buttons":buttons}

func skill_hit(at:Vector2)->int:
	var boxes:=skill_boxes()
	for i in range(3):
		if boxes.buttons[i].has_point(at): return i
	return -1

func skill_sheet(me:Dictionary):
	draw_rect(Rect2(Vector2.ZERO,size),Color(0,0,0,.56))
	var boxes:=skill_boxes()
	var r:Rect2=boxes.rect
	panel(r)
	var origin:=r.position+Vector2(18,0)
	text(origin+Vector2(0,30),"Character mastery",23,GOLD)
	text(origin+Vector2(0,51),"%s  •  %s  •  K / Esc Close"%[fit_name(me.name,""),Sim.STYLES[me.style]],13,DIM)
	var stock:Array=trial.advancement
	if stock.is_empty():
		center(r.get_center(),"This realm has not enabled character progression.",15,DIM)
		return
	var lvl:=Sim.Progress.level(stock[0])
	var remaining:=Sim.Progress.points(stock)
	text(origin+Vector2(0,82),"Level %d     •     %d skill points available"%[lvl,remaining],17,CYAN)
	if trial.alternate_available(): text(origin+Vector2(0,103),"6  "+Sim.Kit.ALTERNATE_NAMES[me.style]+"  •  Shared cooldown with 2 (hover hotbar for details)",12,DIM)
	for i in range(3):
		var row:Rect2=boxes.rows[i]
		var rank_:int=stock[i+1]
		draw_rect(row,Color("#1c3544"))
		text(row.position+Vector2(10,21),"%s   %d / %d"%[Sim.Progress.NAMES[i],rank_,Sim.Progress.MAX_RANK],15,GOLD)
		text(row.position+Vector2(10,42),Sim.Progress.EFFECTS[i],13,DIM)
		if row.size.y>=68:
			for j in range(Sim.Progress.MAX_RANK):
				draw_rect(Rect2(row.position+Vector2(10+j*14,51),Vector2(10,4)),CYAN if j<rank_ else Color("#36505e"))
		armory_button(boxes.buttons[i],"Train (%d)"%(i+1),trial.frame.phase=="outpost" and Sim.Progress.can_train(stock,i))
	text(Vector2(origin.x,r.end.y-16),"Train while safe in Eldryth, outside combat. Each rank costs 1 point.",12,DIM)

func progress_strip():
	var stock:Array=trial.advancement
	if stock.is_empty() or not trial.frame.get("realm",false): return
	var lv:=Sim.Progress.level(stock[0])
	var current:int=stock[0]-Sim.Progress.threshold(lv)
	var goal:int=Sim.Progress.threshold(lv+1)-Sim.Progress.threshold(lv)
	var w:=minf(390.,size.x-30.)
	var r:=Rect2(size.x*.5-w*.5,size.y-158,w,28)
	panel(r)
	var xp:="MAX" if lv==Sim.Progress.MAX_LEVEL else "%d / %d XP"%[current,goal]
	var unspent:=Sim.Progress.points(stock)
	center(r.position+Vector2(w*.5,13),"Lv %d   •   %s   •   K  Skills%s"%[lv,xp," (%d)"%unspent if unspent>0 else ""],12,GOLD if unspent>0 else CYAN)
	bar(Rect2(r.position+Vector2(7,19),Vector2(w-14,4)),goal if lv==Sim.Progress.MAX_LEVEL else current,goal,CYAN)
	if trial.progress_notice_age>0:
		var note:=Rect2(r.position-Vector2(0,30),Vector2(w,25))
		panel(note)
		center(note.get_center()+Vector2(0,5),trial.progress_notice,14,GOLD)

func armory(me:Dictionary):
	if trial.skill_view:
		skill_sheet(me)
		return
	if trial.inventory_open:
		bag.draw(self,me)
		return
	draw_rect(Rect2(Vector2.ZERO,size),Color(0,0,0,.52))
	var boxes:=armory_layout(size)
	var r:Rect2=boxes.panel
	draw_rect(r,Color(BG,.99))
	draw_rect(r,Color("#6d8d97"),false,1.5)
	var near:bool=trial.can_use_armory()
	var swap:bool=trial.can_swap_relics()
	var x:=r.position.x+18
	var y:=r.position.y
	text(Vector2(x,y+30),"Relic forge" if near else "Relic satchel",23,GOLD)
	text(Vector2(x,y+50),"Tab   Bag   •   Esc   Close   •   1–3 Relics   •   4 Soles   •   0 Stow",13,DIM)
	var balance:="◆  %d Aether"%me.aether
	text(Vector2(r.end.x-18-font.get_string_size(balance,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x,y+30),balance,18,CYAN)
	text(Vector2(x,y+76),("Owned relics can be swapped when safe." if swap else "Move away from danger; visit a forge to craft.") if not near else "One active relic • forged items stay in your satchel",14,CYAN if near else DIM)
	for i in range(3):
		var item:=i+1
		var data:Dictionary=Gear.ITEMS[item]
		var card:Rect2=boxes.rows[i]
		var button:Rect2=boxes.buttons[i]
		var owned:=Gear.owns(me.relics,item)
		var locked:bool=item==Gear.PRISM and not owned and not Gear.prism_ready(me,trial.frame.get("story",[]))
		var equipped:bool=me.relic==item
		var color:Color=data.color
		draw_rect(card,Color("#203443") if not equipped else Color("#304852"))
		draw_rect(card,color if equipped else Color("#46616e"),false,1)
		relic_icon(card.position+Vector2(31,card.size.y*.5),item,color)
		var tx:=card.position.x+63
		text(Vector2(tx,card.position.y+22),data.name,16,color)
		text(Vector2(tx,card.position.y+42),data.effect,13,CYAN)
		text(Vector2(tx,card.position.y+59),"3 Aether + chapter, Atlas or major clear" if locked else "Owned" if owned else "Cost: %d Aether"%data.cost,12,DIM)
		var can:bool=swap and not locked and not equipped and (owned or (near and me.aether>=data.cost))
		var label:="Locked" if locked else "Equipped" if equipped else "Equip" if owned else "Forge & equip" if me.aether>=data.cost else "Need %d more"%(data.cost-me.aether)
		armory_button(button,label,can,equipped)
	var fitted:bool=(me.glass&Sim.Dial.BOOTS)!=0
	var ready:=Sim.Dial.ready(me.glass)
	var row:=r.end.y-126
	text(Vector2(x+6,row+11),"Riverstride   •   Boots",16,GOLD)
	var detail:="Sunweave  %d / 2     •     "%Sim.Dial.count(me.glass)+("Memory held" if me.glass&Sim.Dial.MEMORY else "J   River notes")
	text(Vector2(x+6,row+31),"+35% wilderness speed and less drift" if fitted else detail,13,CYAN)
	armory_button(boxes.stride,"Fitted" if fitted else "4   Forge soles" if ready and trial.can_fit_stride() else "Visit Renn" if ready else "Find materials",ready and trial.can_fit_stride(),fitted)
	var notice:String=trial.gear_notice if trial.gear_notice_age>0 else ("Equipped: "+str(Gear.ITEMS[me.relic].name) if me.relic!=0 else "No relic equipped")
	text(Vector2(x,r.end.y-48),notice,13,GOLD)
	text(Vector2(x,r.end.y-20),"Earn Aether from hunts, commissions and realm victories.",12,DIM)
	armory_button(boxes.stow,"Stow relic (0)",swap and me.relic!=0)

func _draw():
	partner_rows.clear()
	if not is_instance_valid(trial): return
	draw_world_hud()
	if not trial.map_open and not trial.journal_open and not trial.armory_open and not trial.chat_open:
		progress_strip()
		if not trial.link_stalled and not trial.departing: target_card()
		combat_receipt()
	if not trial.joined or trial.departing: return
	if not trial.field_report_notice.is_empty() and Time.get_ticks_msec()<trial.field_report_until:
		var report_width:=minf(490.,size.x-24.)
		var report_card:=Rect2(size.x*.5-report_width*.5,size.y*.55,report_width,54.)
		panel(report_card)
		target_text(report_card.get_center()+Vector2(0,-7),trial.field_report_notice,report_width-16.,14,GOLD)
		target_text(report_card.get_center()+Vector2(0,14),"Local bug_reports folder • share only if you choose",report_width-16.,12,DIM)
	var stalled:bool=trial.link_stalled
	if not stalled and Time.get_ticks_msec()>=trial.link_restored_until: return
	var accent:=GOLD if stalled else CYAN
	var x:=size.x*.5
	var y:=size.y*.25
	var w:=332. if stalled else 214.
	var card:=Rect2(x-w*.5,y,w,62 if stalled else 38)
	draw_rect(card,Color("#0b1927"),true)
	draw_rect(card,Color(accent,.65),false,1.)
	var origin:=card.position+Vector2(18,24)
	for i in range(3):
		draw_rect(Rect2(origin-Vector2(-6*i,5+5*i),Vector2(4,5+5*i)),accent if not stalled or i==0 else DIM.darkened(.55))
	center(Vector2(x+12,y+24),"Waiting for Eldryth" if stalled else "Back in sync",16,accent)
	if stalled:
		var left:float=maxf(0.,trial.SNAPSHOT_TIMEOUT-trial.last_snapshot_age)
		center(Vector2(x,y+46),"Actions paused   •   Auto-reconnect in %d s"%ceili(left),13,Color.WHITE)
		draw_rect(Rect2(card.position.x,card.end.y-3,w*left/(trial.SNAPSHOT_TIMEOUT-trial.STALL_SECONDS),3),accent)

# Different classes have different basic/signature reach. Show both even
# while the signature has a shorter or longer useful distance.
static func reach_label(distance:float,reach:float,clear:bool,cooldown:float)->String:
	if cooldown>.01: return "%.1fs"%cooldown
	if distance>reach: return "%.1fm needed"%(distance-reach)
	if not clear: return "Cover"
	return "In reach"

static func counter_rect(view:Vector2)->Rect2:
	var w:=minf(376.,view.x-24.)
	return Rect2(view.x*.5-w*.5,view.y-195.,w,27.)

func counter_receipt():
	var status:Dictionary=trial.counter_status()
	if status.is_empty(): return
	var r:=counter_rect(size)
	var ready:bool=status.state==Sim.Counter.READY
	var rank_:int=trial.frame.get("players",{}).get(trial.local_id(),{}).get("resonance",0)
	var bonus:=int(roundf((Sim.Resonance.counter_factor(rank_)-1.)*100.))
	var line:String="Counter • %s  +%d%% basic  %.1fs"%[status.name,bonus,status.seconds] if ready else ("Counterstrike • "+Sim.Resonance.NAMES[rank_] if rank_>0 else "Counterstrike landed")
	draw_rect(r,Color("#133330"))
	draw_rect(r,Color("#83f8d1"),false,1.)
	target_text(r.get_center()+Vector2(0,4),line,r.size.x-12,13,Color("#a8f9dd"))
	if ready:
		draw_rect(Rect2(r.position+Vector2(2,r.size.y-3),Vector2((r.size.x-4)*clampf(status.seconds/3.,0.,1.),2)),Color("#83f8d1"))

func combat_receipt():
	counter_receipt()
	if trial.link_stalled or trial.combat_notice_until<=Time.get_ticks_msec() or trial.combat_notice.is_empty(): return
	var line:String=trial.combat_notice
	var width:=minf(size.x-24.,maxf(266.,font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x+24.))
	var r:=Rect2(size.x*.5-width*.5,size.y-163,width,29)
	panel(r)
	center(r.get_center()+Vector2(0,5),line,13,GOLD)

# Keep the selected-foe panel between the objective and action strips.
# The taller casting panel replaces the usual footer instead of stacking
# another modal. Narrow viewports keep the card clear of both side columns.
static func target_rect(view:Vector2,casting:bool,toast:bool=false)->Rect2:
	var w:=minf(306.,minf(view.x*.46,maxf(210.,view.x-554.)))
	return Rect2(view.x*.5-w*.5,184. if toast else 158.,w,120. if casting else 85.)

func target_text(at:Vector2,line:String,width:float,px:int,color:Color):
	while px>10 and font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>width:
		px-=1
	center(at,line,px,color)

func target_cast(r:Rect2,readout:Dictionary):
	var w:=r.size.x
	var accent:=Color("#ffab86") if readout.inside else Color("#efcb90")
	var row:=Rect2(r.position+Vector2(7,72),Vector2(w-14,43))
	draw_rect(row,Color("#3b2832") if readout.inside else Color("#263a43"))
	draw_rect(row,Color(accent,.65),false,1.)
	target_text(row.position+Vector2(row.size.x*.5,13),"%s  •  %.1fs"%[readout.name,readout.seconds],row.size.x-12,13,accent)
	# Every glyph and countdown is driven by the acknowledged cast, not a
	# local attack timer. Horizontal fill drains toward authoritative impact.
	bar(Rect2(row.position+Vector2(6,17),Vector2(row.size.x-12,5)),readout.fraction,1.,accent)
	target_text(row.position+Vector2(row.size.x*.5,36),readout.hint,row.size.x-10,11,Color.WHITE)

func target_card():
	var e:Dictionary=trial.selected_target()
	if e.is_empty(): return
	var me:Dictionary=trial.frame.players[trial.local_id()]
	var dist:float=me.p.distance_to(e.p)
	var clear:bool=trial.target_line_clear(me,e)
	var basic:=reach_label(dist,Sim.Target.reach(me.style,1),clear,me.basic)
	var signature:=reach_label(dist,Sim.Target.reach(me.style,2),clear,me.power)
	var accent:=Color("#ffd18a") if e.max_hp>=320 else Color("#e9a0ac")
	var readout:=CastReadout.describe(e,me.p,trial.link_stalled or trial.departing)
	var toast:bool=trial.gear_notice_age>0 and size.x>=970
	var r:=target_rect(size,not readout.is_empty(),toast)
	var w:=r.size.x
	panel(r)
	draw_rect(Rect2(r.position,Vector2(3,r.size.y)),accent)
	target_text(r.position+Vector2(w*.5,18),Sim.Target.name_for(e,trial.frame.phase),w-16,15,accent)
	bar(Rect2(r.position+Vector2(9,26),Vector2(w-18,12)),e.hp,e.max_hp,RED)
	center(r.position+Vector2(w*.5,36),"%d / %d"%( [ceili(e.hp),ceili(e.max_hp)] ),11,Color.WHITE)
	var rank:=Sim.Target.threat(e.max_hp)
	if trial.frame.phase=="outpost" and Sim.Champions.index(e)>=0: rank="Enraged" if Sim.Champions.enraged(e) else "Champion"
	center(r.position+Vector2(w*.5,51),"%s  •  %.1f m"%[rank,dist],12,CYAN)
	target_text(r.position+Vector2(w*.5,66),"1: "+basic+"   •   2: "+signature,w-14,12,GOLD)
	if not readout.is_empty(): target_cast(r,readout)
	else: target_text(r.position+Vector2(w*.5,80),"Double-click basic  •  Tab target  •  X clear" if w>=285. else "Tab target  •  X clear",w-14,11,DIM)
	var camera:Camera3D=trial.g.cam
	var n:Node3D=trial.foe_art.get(e.id)
	if not is_instance_valid(camera) or not is_instance_valid(n): return
	var pos:=n.to_global(Vector3.UP*(float(e.profile.plate)+.45))
	if camera.is_position_behind(pos): return
	var at:=camera.unproject_position(pos)-Vector2(0,19)
	draw_colored_polygon(PackedVector2Array([at+Vector2(-8,-9),at+Vector2(8,-9),at]),GOLD)
	var floor_at:=n.global_position+Vector3.UP*.09
	if camera.is_position_behind(floor_at): return
	var radius:=float(e.profile.ring)*1.19
	var points:=PackedVector2Array()
	for i in range(33):
		var angle:=TAU*i/32.
		var point:=floor_at+Vector3(cos(angle)*radius,0,sin(angle)*radius)
		if camera.is_position_behind(point): return
		points.append(camera.unproject_position(point))
	draw_polyline(points,Color(GOLD,.9),2.3,true)

func draw_world_hud():
	var s:Dictionary=trial.frame
	var who:int=trial.local_id()
	var phase:String=s.get("phase","connecting")
	var linking:bool=phase in trial.Sim.RELAY_PHASES
	var hub:=phase=="outpost"
	var frontier:=phase=="frontier"
	var reservoir:=phase=="reservoir"
	var wild:bool=phase in trial.Sim.WILD_PHASES
	var ready_phase:bool=phase in ["lobby","victory","defeat","outpost"]
	var roster:Dictionary=s.get("players",{})
	var roaming:bool=hub and roster.has(who) and roster[who].p.length()>23
	var realm:bool=s.get("realm",false)
	if realm and trial.map_open and roster.has(who):
		wayfinder(s,roster[who])
		return
	if realm and roster.has(who) and (trial.journal_open or trial.armory_open):
		if trial.journal_open: journal(roster[who])
		else: armory(roster[who])
		return
	if roaming and exploring():
		exploration_hud(roster[who])
		quiet_partner(roster,who)
		hub_radar(s,who)
		return
	var tracked:bool=realm and hub and roster.has(who) and trial.current_route() in ["story","commission","free","rescue","river","meeting","forge","tonic","armor_recipe","weapon_recipe","signal_shelter"]
	var quest:bool=not tracked and realm and roster.has(who) and (hub or wild) and (trial.route_mode=="atlas" or (trial.route_mode=="auto" and roster[who].atlas>0 and roster[who].atlas<Atlas.COMPLETE))
	var hearing:bool=reservoir and not trial.reservoir_art.is_empty() and trial.g.clock<trial.reservoir_art.until
	var areas:=layout(size,roster.size(),linking or hub or wild or frontier or reservoir,trial.hosting or realm,realm,quest or hearing)
	panel(areas.objective)
	if tracked: objective_card(roster[who])
	else: center(Vector2(size.x*.5,37),Sim.Land.title(roster[who].p,trial.modern_crossings()).to_upper() if roaming else "ELDRYTH WAYSTATION" if hub else "ASHGLASS   •   OPTIONAL EXPEDITION" if wild else "HEARTWOOD FRONTIER" if frontier else "TIDEGLASS RESERVOIR" if reservoir else "CONVERGENCE TRIAL",17,GOLD)
	var ready_count:=0
	for p in roster.values():
		if p.ready: ready_count+=1
	var subtitle:="Ready check  •  %d / %d ready"%[ready_count,roster.size()] if phase=="lobby" else "Wave %d / 3  •  %d foes"%[s.get("wave",0),s.get("foes",{}).size()] if phase=="wave" else "Regroup • next wave in %.1fs"%s.get("countdown",0) if phase=="intermission" else "✓  TRIAL CLEARED" if phase=="victory" else "Party defeated • ready up to retry" if phase=="defeat" else "Sentinel shield • align relays" if phase=="shield" else "Stabilize the conduit • align relays" if phase=="alignment" else "Connecting to host…"
	if phase=="victory" and realm:
		subtitle="Clear saved • progression recorded" if s.get("award_state",0)==1 else "Clear not saved • contact operator"
	if not tracked and hub and roster.has(who):
		subtitle=trial.route().get("line","Choose an activity in M")
		center(Vector2(size.x*.5,83),"Follow the gold waypoint • M to change route",13,DIM)
		if s.hub_fault: subtitle="Progression paused • contact operator"
	if wild:
		var restored:=0
		for i in range(3):
			if (int(s.wild_attuned)&(1<<i))!=0: restored+=1
		subtitle="Restore the three ancient signals • %d / 3"%restored
		if phase=="wilds_victory": subtitle=("Pathfinder Sigil earned" if roster.get(who,{}).get("field_contrib",false) else "Signals restored • no personal credit") if s.award_state==1 else "Reward not saved • contact operator"
		elif phase=="wilds_defeat": subtitle="Party defeated • retreating"
		var local:Dictionary=roster.get(who,{})
		var detail:="Contribution recorded • restore signals" if local.get("field_contrib",false) else "Help defeat guardians or restore signals"
		if phase=="wilds_victory": detail=("Permanent damage bonus recorded" if local.get("field_contrib",false) else "Contribute on your next visit to earn credit") if s.award_state==1 else "Further expeditions paused"
		elif phase=="wilds_defeat": detail="No expedition reward this time"
		center(Vector2(size.x*.5,83),detail,13,DIM)
		bar(Rect2(size.x*.5-166,92,332,10),restored,3,CYAN)
	if frontier:
		var stage:int=s.frontier_state
		var me:Dictionary=roster.get(who,{})
		var detail:=""
		match stage:
			Frontier.READY:
				subtitle="Speak to Warden Elowen"
				if not me.is_empty(): detail="Ward • %s %dm  |  E awaken"%[Atlas.arrow(me.p,Frontier.WARDEN,trial.yaw),roundi(me.p.distance_to(Frontier.WARDEN))]
			Frontier.SURGE:
				subtitle="Drive back corruption • %d guardians"%s.foes.size()
			Frontier.BOSS:
				subtitle="Defeat the Heartwood Colossus"
			Frontier.VICTORY:
				subtitle="Ward restored • Heartwood insignia earned" if me.get("field_contrib",false) and s.award_state==1 else "Ward restored • no personal credit"
			Frontier.FAILED:
				subtitle="Ward overwhelmed • regroup"
		if Frontier.active(stage): detail="%ds left • %s"%[ceili(s.countdown),"Contribution recorded" if me.get("field_contrib",false) else "Fight or support allies"]
		if stage in [Frontier.VICTORY,Frontier.FAILED]: detail="Ward reforms in %ds • stay or return to camp"%ceili(s.countdown)
		center(Vector2(size.x*.5,83),detail,13,DIM)
		bar(Rect2(size.x*.5-166,92,332,10),s.countdown,Frontier.EVENT_TIME if Frontier.active(stage) else Frontier.REFORM,Frontier.COLOR)
	if reservoir:
		var stage:int=s.reservoir_state
		var me:Dictionary=roster.get(who,{})
		var detail:=""
		var elapsed:float=s.countdown
		var limit:float=Reservoir.EVENT_TIME if Reservoir.active(stage) else Reservoir.RESULT_TIME
		match stage:
			Reservoir.READY:
				subtitle="Speak to Engineer Sola"
				if not me.is_empty(): detail="Sola • %s %dm  |  E restore pumps"%[Atlas.arrow(me.p,Reservoir.ENGINEER,trial.yaw),roundi(me.p.distance_to(Reservoir.ENGINEER))]
			Reservoir.PUMPS:
				subtitle="Defeat pump guardians • %d / 2"%int((1 if (int(s.guard_mask)&1)!=0 else 0)+(1 if (int(s.guard_mask)&2)!=0 else 0))
				detail="%ds left • valves protected"%ceili(s.countdown)
				if s.guard_mask==3:
					subtitle="Activate both valves (1 and 2)"
					detail="E at each valve within 9 seconds"
					if s.valve_mask!=0:
						detail="Pressure falling • %ds to operate other valve"%ceili(s.valve_time)
						elapsed=s.valve_time
						limit=Reservoir.VALVE_TIME
			Reservoir.BOSS:
				subtitle="Defeat the Tideglass Custodian"
				detail="%ds left • %s"%[ceili(s.countdown),"Contribution recorded" if me.get("field_contrib",false) else "Fight or support allies"]
			Reservoir.VICTORY:
				subtitle="Medallion earned • +3 Aether" if me.get("field_contrib",false) and s.award_state==1 else "Reservoir restored • no personal credit"
				detail="Return to waystation in %ds • E return now"%ceili(s.countdown)
			Reservoir.FAILED:
				subtitle="Pressure lost • try again"
				detail="Return in %ds • E return now"%ceili(s.countdown)
		center(Vector2(size.x*.5,83),detail,13,DIM)
		if stage!=Reservoir.READY: bar(Rect2(size.x*.5-166,92,332,10),elapsed,limit,Reservoir.COLOR)
		if hearing: center(Vector2(size.x*.5,124),trial.reservoir_art.cue,14,GOLD)
	if s.get("hub_fault",false): subtitle="Realm progression paused • contact operator"
	if not tracked: center(Vector2(size.x*.5,61),subtitle,15,RED if phase in ["defeat","wilds_defeat"] or s.get("award_state",0)==2 or s.get("hub_fault",false) else CYAN)
	if quest:
		var me:Dictionary=roster[who]
		var line:=Atlas.objective(me.atlas,phase)
		var destination:Variant=Atlas.target(me.atlas,phase,me.p)
		if hub and me.atlas>0 and me.atlas<Atlas.READY and not Sim.discovered(me,1):
			destination=Sim.PASSES[1]
			line="Explore west to open Ashglass"
		if destination is Vector3: line+=" • %s %dm"%[Atlas.arrow(me.p,destination,trial.yaw),roundi(me.p.distance_to(destination))]
		if trial.atlas_notice_age>0: line=trial.atlas_notice
		if not line.is_empty(): center(Vector2(size.x*.5,119),line,13,GOLD if me.atlas!=Atlas.COMPLETE else CYAN)
	if linking:
		var held:=0
		for i in range(int(s.link_required)):
			if int(s.link_mask)&(1<<i): held+=1
		center(Vector2(size.x*.5,82),"%d / %d held  •  hold together for 3 seconds"%[held,s.link_required],13,DIM)
		bar(Rect2(size.x*.5-166,92,332,10),s.link_progress,trial.Sim.LINK_TIME,CYAN)
	var party:Rect2=areas.party
	panel(party)
	text(party.position+Vector2(12,21),("AREA  %d" if realm else "PARTY  %d / 4")%roster.size(),15,CYAN)
	if realm and roster.size()>1:
		text(party.position+Vector2(94,21),"G   Cycle ally    V   Face ally",12,DIM)
	elif realm and distant_company():
		text(party.position+Vector2(89,21),"H   Meet at Waystation",12,DIM)
	var y:=party.position.y+42
	var compact_roster:=hub and roster.size()>Sim.MAX_PLAYERS
	for id in roster:
		var p:Dictionary=roster[id]
		var clr:=GOLD if id==who else COLOR_SAFE()
		var suffix:=" (you)" if id==who else ""
		if not realm and id==int(s.get("leader_id",0)): suffix+=" ★"
		if realm and id!=who and roster.has(who):
			var row:=Rect2(24,y-16,240,areas.row_h)
			partner_rows[id]=row
			var selected:bool=id==trial.partner.peer and not trial.link_stalled
			var delta:Vector3=p.p-roster[who].p
			if selected:
				draw_rect(row,Color("#23474a"))
				draw_rect(Rect2(row.position,Vector2(3,row.size.y)),Partner.MINT)
			if compact_roster:
				var compact_name:=ally_name(p.name)
				if selected:
					var local:=delta.rotated(Vector3.UP,-trial.yaw)
					if delta.length()>2.: needle(Vector2(38,y-5),Vector2(local.x,local.z).normalized(),Partner.MINT)
					else: draw_circle(Vector2(38,y-5),4,Partner.MINT)
					while font.get_string_size(compact_name,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x>141: compact_name=compact_name.left(-1)
				text(Vector2(52 if selected else 32,y),compact_name,14,RED if p.hp<=0 else Partner.MINT if selected else clr)
				if not trial.link_stalled:
					center(Vector2(229,y),("✓ " if p.trial_opted else "")+Partner.metres(delta.length()),11,DIM)
				y+=float(areas.row_h)
				continue
			if selected:
				ally_badge(Vector2(236,y+2),delta,p.hp<=0)
				text(Vector2(32,y),ally_name(p.name),15,Partner.MINT)
				var state:="Down" if p.hp<=0 else "Ready" if p.trial_opted or (not hub and ready_phase and p.ready) else "%d HP"%p.hp
				text(Vector2(32,y+17),"%s   •   %s   •   %s"%[Sim.STYLES[p.style],Partner.metres(delta.length()),state],12,RED if p.hp<=0 else DIM)
				bar(Rect2(30,y+22,224,7),p.hp,p.max_hp,Partner.MINT)
				y+=float(areas.row_h)
				continue
		if compact_roster:
			if p.trial_opted: suffix+=" • ready"
			text(Vector2(30,y),fit_name(p.name,suffix),14,clr)
			y+=float(areas.row_h)
			continue
		text(Vector2(30,y),fit_name(p.name,suffix),15,clr)
		var status:="Ready" if p.ready else "Not ready"
		if hub: status="Trial ready" if p.trial_opted else "Travelling" if p.travel_lock>.05 else "Exploring"
		if not ready_phase or roaming: status="DOWN" if p.hp<=0 else "%d / %d"%[int(p.hp),int(p.max_hp)]
		text(Vector2(30,y+17),"%s • %s"%[trial.Sim.STYLES[p.style],status],12,(CYAN if p.ready else GOLD) if ready_phase else RED if p.hp<=0 else DIM)
		bar(Rect2(30,y+22,224,7),p.hp,p.max_hp,RED if p.hp<=0 else CYAN)
		y+=float(areas.row_h)
	if roaming and realm: trail_sign_card(roster[who],party.end.y+8)
	var link:Rect2=areas.connection
	var solo:=is_instance_valid(trial.local_root)
	if realm and hub and roster.has(who):
		hub_radar(s,who)
		opportunity_card(roster[who],s)
		var c:=Vector2(size.x-120,124 if size.x>=900 else 225)
		var status:=Rect2(c+Vector2(-97,131),Vector2(194,25))
		draw_rect(status,Color(BG,.94))
		var count:int=s.world_counts.reduce(func(a,b):return int(a)+int(b),0)
		center(status.get_center()+Vector2(0,4),("LOCAL" if solo else "ELDRYTH  %d/%d"%[count,Sim.REALM_CAPACITY])+"    •    %d Aether"%roster[who].aether,12,DIM)
	else:
		panel(link)
		text(link.position+Vector2(12,20),"LOCAL REALM" if solo else "ELDRYTH   %d / %d"%[s.world_counts.reduce(func(a,b):return int(a)+int(b),0),Sim.REALM_CAPACITY] if realm else "PRIVATE TRIAL",14,GOLD)
		text(link.position+Vector2(12,39),trial.Store.rank(roster[who].clears) if realm and roster.has(who) else "Hosting" if trial.hosting else "Connected" if trial.joined else "Connecting",13,CYAN)
		text(link.position+Vector2(12,58),"M Map  •  I Bag  •  J Journal" if realm else "Esc  Leave session",13,DIM)
		if realm and roster.has(who):
			text(link.position+Vector2(12,76),"◆ %d Aether shards"%roster[who].aether,13,CYAN)
			text(link.position+Vector2(12,95),"Esc  •  Return to title",11,DIM)
		elif trial.hosting: text(link.position+Vector2(12,76),"%s:%d"%[trial.host_addr,trial.host_port],13,CYAN)
	if not hub and areas.radar_visible:
		if wild: wild_radar(s,who,areas.radar)
		elif frontier: frontier_radar(s,who,areas.radar)
		elif reservoir: reservoir_radar(s,who,areas.radar)
		else: relay_radar(s,who,areas.radar)
	if realm and not hub and areas.radar_visible and roster.has(who):
		var guide:Dictionary=trial.route()
		if guide.get("p") is Vector3:
			var rr:Rect2=areas.radar
			var mm:=Rect2(rr.position+Vector2(12,32),rr.size-Vector2(24,44)) if reservoir else Rect2(rr.position+Vector2(37,29),Vector2(130,122))
			var wp:=reservoir_at(mm,guide.p) if reservoir else frontier_at(mm,guide.p) if frontier else radar_at(mm,guide.p)
			draw_arc(wp,11,0,TAU,24,GOLD,1.8,true)
	if realm and trial.gear_notice_age>0 and size.x>=970 and not trial.armory_open and not trial.journal_open:
		var toast:=Rect2(size.x*.5-175,areas.objective.end.y+6,350,30)
		panel(toast)
		center(toast.get_center()+Vector2(0,5),trial.gear_notice,13,GOLD)
	if roster.has(who):
		var me:Dictionary=roster[who]
		action_bar(me)
		var prompt:String=trial.prompt()
		if prompt.is_empty() and not trial.rally_markers.is_empty():
			var closest:Dictionary={}
			for entry in trial.rally_markers.values():
				if entry.id==who: continue
				if closest.is_empty() or me.p.distance_to(entry.p)<me.p.distance_to(closest.p): closest=entry
			if not closest.is_empty(): prompt="%s rally • %s %dm"%[closest.name,Atlas.arrow(me.p,closest.p,trial.yaw),roundi(me.p.distance_to(closest.p))]
		if prompt.is_empty() and realm and not tracked:
			var guide:Dictionary=trial.route()
			if guide.get("p") is Vector3:
				prompt="%s %dm • %s"%[Atlas.arrow(me.p,guide.p,trial.yaw),roundi(me.p.distance_to(guide.p)),guide.line]
			elif not guide.is_empty() and not roaming: prompt=guide.line
		if not trial.danger.is_empty() and not trial.link_stalled and me.hp>0:
			var hit:Dictionary=trial.danger
			var r:Rect2=areas.prompt
			draw_rect(r,Color("#381f2b"))
			draw_rect(r,Color("#ff8c77"),false,1)
			draw_rect(Rect2(r.position.x,r.end.y-4,r.size.x*clampf(hit.fraction,0,1),4),Color("#ff805d"))
			text(r.position+Vector2(11,20),"%s   %.1fs"%[hit.name,hit.seconds],14,Color("#ffcead"))
			center(r.position+Vector2(331,20),hit.advice,15,Color("#80ffe4"))
		else:
			if prompt.is_empty(): prompt=action_help(me)
			action_prompt(prompt)
		controls_footer()
	var camera:Camera3D=trial.g.cam
	if not is_instance_valid(camera):
		if trial.journal_open and roster.has(who): journal(roster[who])
		elif trial.armory_open and roster.has(who): armory(roster[who])
		return
	if not roster.has(who): return
	var me:Dictionary=roster[who]
	for e in Sim.Target.nameplates(s.get("foes",{}),me.p,trial.target_id):
		var id:int=e.id
		if not trial.foe_art.has(id): continue
		var n:Node3D=trial.foe_art[id]
		var pos:Vector3=n.to_global(Vector3(0,float(e.profile.plate)+.22,0))
		if camera.is_position_behind(pos): continue
		var at:=camera.unproject_position(pos)
		if not Rect2(Vector2.ZERO,size).grow(-18).has_point(at): continue
		var selected:bool=id==trial.target_id
		var accent:Color=GOLD if selected else Sim.Target.threat_color(e.max_hp)
		var creature:String=Sim.Target.name_for(e,phase)
		var detail:String="%s  •  %dm"%[Sim.Target.threat(e.max_hp),roundi(me.p.distance_to(e.p))]
		var width:=clampf(maxf(font.get_string_size(creature,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x,font.get_string_size(detail,HORIZONTAL_ALIGNMENT_LEFT,-1,11).x)+18.,112.,196.)
		var plate:=Rect2(at-Vector2(width*.5,31),Vector2(width,38))
		draw_rect(plate,Color("#0c1924d9"))
		draw_rect(plate,Color(accent,.75),false,1.5 if selected else 1.)
		center(at+Vector2(0,-17),creature,13,accent)
		bar(Rect2(at-Vector2(width*.5-5,10),Vector2(width-10,6)),e.hp,e.max_hp,RED)
		center(at+Vector2(0,4),detail,11,Color.WHITE if selected else DIM)
		if not selected and not trial.link_stalled and not trial.departing:
			var readout:=CastReadout.describe(e,me.p)
			if not readout.is_empty():
				var strip:=Rect2(plate.position+Vector2(3,plate.size.y+1),Vector2(plate.size.x-6,4))
				bar(strip,readout.fraction,1.,Color("#ffab86") if readout.inside else GOLD)
	if trial.journal_open and roster.has(who): journal(roster[who])
	elif trial.armory_open and roster.has(who): armory(roster[who])
func COLOR_SAFE()->Color: return Color("#a5ebad")

static func wayfinder_layout(view:Vector2)->Dictionary:
	var w:=minf(1020,view.x-24)
	var h:=minf(650,view.y-24)
	var panel_rect:=Rect2((view-Vector2(w,h))*.5,Vector2(w,h))
	var left_w:=clampf(w*.33,196,310)
	var row_h:=(h-96)/Wayfinder.KEYS.size()
	var rows:Array[Rect2]=[]
	for i in range(Wayfinder.KEYS.size()):
		rows.append(Rect2(panel_rect.position+Vector2(14,72+i*row_h),Vector2(left_w-18,row_h-4)))
	var map_area:=Rect2(panel_rect.position+Vector2(left_w+16,85),Vector2(w-left_w-34,h-162))
	var close:=Rect2(panel_rect.end-Vector2(86,h-14),Vector2(70,35))
	return {"panel":panel_rect,"rows":rows,"map_area":map_area,"close":close}

func wayfinder_hit(at:Vector2)->int:
	var a:=wayfinder_layout(size)
	for i in range(a.rows.size()):
		if a.rows[i].has_point(at): return i
	return Wayfinder.KEYS.size() if a.close.has_point(at) else -1

func waypoint_at(map:Rect2,ext:Vector2,p:Vector3)->Vector2:
	if ext==Sim.REACH: p-=Sim.CENTER
	return map.position+Vector2((p.x+ext.x)/(2*ext.x),(p.z+ext.y)/(2*ext.y)).clamp(Vector2.ZERO,Vector2.ONE)*map.size

const Survey=preload("res://realm_survey.gd")
const Relief=preload("res://reach_art.gd")
var relief_map:Texture2D
var relief_modern:=false
var mist=preload("res://map_mist.gd").new()

func draw_chart(map:Rect2,rows:PackedInt32Array):
	if relief_map==null or relief_modern!=trial.modern_crossings():
		relief_modern=trial.modern_crossings()
		# Sample the actual terrain once. No separate hand-painted map to drift.
		var img:=Image.create_empty(216,192,false,Image.FORMAT_RGB8)
		for y in range(img.get_height()):
			for x in range(img.get_width()):
				var p:Vector3=Sim.CENTER+Vector3(x-107.5,0,y-95.5)*(10./3.)
				var h:=Relief.height_at(p,relief_modern)
				var col:Color=Sim.Land.COLORS[Sim.Land.nearest(p)]
				if Sim.Land.apron(p)<0: col=Color("#418282") if p.x<Sim.COAST_X else Color("#799567")
				if h>-.26 and Sim.Land.Wild.Trails.nearest(p,12.,trial.modern_crossings())<5.:
					col=Color("#d2b68b")
				var shade:=clampf(.68+.078*(h-Relief.height_at(p+Vector3(-3,0,-3),relief_modern)),.43,.94)
				img.set_pixel(x,y,col*shade if h>-.26 else Color("#298faf"))
		relief_map=ImageTexture.create_from_image(img)
	draw_texture_rect(relief_map,map,false)
	mist.draw(self,map,rows)

func draw_continent(map:Rect2,s:Dictionary,me:Dictionary):
	var world=Sim.Land.Wild
	draw_texture_rect(world.overview(trial.modern_crossings()),map,false)
	mist.draw(self,map,s.broad)
	for i in range(world.NAMES.size()):
		var marker:Vector2=map.position+world.LOCATIONS[i]*map.size
		var known:bool=(int(s.get("provinces",0))&(1<<i))!=0
		if not known: continue
		var name_:String=world.NAMES[i]
		if not Survey.seen(s.broad,Survey.outer_cell(world.point(world.LOCATIONS[i]))):
			if i!=world.province(me.p): continue
			marker=map.position+world.uv(me.p)*map.size+Vector2(0,-21)
			marker.y=clampf(marker.y,map.position.y+12,map.end.y-12)
		var width:=font.get_string_size(name_,HORIZONTAL_ALIGNMENT_LEFT,-1,11).x+10
		marker.x=clampf(marker.x,map.position.x+width*.5,map.end.x-width*.5)
		draw_rect(Rect2(marker-Vector2(width*.5,10),Vector2(width,18)),Color(BG,.88))
		center(marker+Vector2(0,3),name_,11,GOLD if known else DIM)
	for other in s.players.values():
		if other.id==me.id or not Survey.seen(s.broad,Survey.outer_cell(other.p)): continue
		var at:Vector2=map.position+world.uv(other.p)*map.size
		draw_circle(at,4,CYAN)
		if other.id==trial.partner.peer: draw_arc(at,10,0,TAU,24,Partner.MINT,2,true)
	for i in range(Sim.Land.SITES.size()):
		if not (s.get("towns",0)&(1<<i)): continue
		var pin:Vector2=map.position+world.uv(Sim.Land.SITES[i])*map.size
		draw_circle(pin,5,BG)
		draw_circle(pin,3,GOLD)
	if trial.current_route()=="meeting":
		var goal:Variant=trial.route().get("p")
		if goal is Vector3: draw_arc(map.position+world.uv(goal)*map.size,12,0,TAU,32,GOLD,2.,true)
	var you:Vector2=map.position+world.uv(me.p)*map.size
	draw_arc(you,8,0,TAU,24,Color(BG,.9),4)
	draw_circle(you,5,Color.WHITE)

func chart_rect(wide:bool,aspect:=4./3.)->Rect2:
	var m:Rect2=wayfinder_layout(size).map_area
	var ratio:=4./3. if wide else aspect
	var dims:=Vector2(minf(m.size.x-8,m.size.y*ratio),0.)
	dims.y=dims.x/ratio
	return Rect2(m.get_center()-dims*.5,dims)

func wayfinder(s:Dictionary,me:Dictionary):
	draw_rect(Rect2(Vector2.ZERO,size),Color(0,0,0,.66))
	var a:=wayfinder_layout(size)
	var r:Rect2=a.panel
	panel(r)
	text(r.position+Vector2(16,32),"Wayfinder atlas",24,GOLD)
	text(r.position+Vector2(16,53),"Your travels lift the mist. Tab switches map scale.",14,DIM)
	draw_rect(a.close,Color("#314655"))
	center(a.close.get_center()+Vector2(0,5),"Close",14,CYAN)
	var mode:String=trial.current_route()
	var compact:bool=a.rows[0].size.y<35
	for i in range(Wayfinder.KEYS.size()):
		var row:Rect2=a.rows[i]
		var selected:bool=Wayfinder.KEYS[i]==mode
		draw_rect(row,Color("#344a55") if selected else Color("#1d303e"))
		draw_rect(Rect2(row.position,Vector2(3,row.size.y)),Wayfinder.COLORS[i])
		if selected: draw_rect(row,GOLD,false,1.2)
		var hunt:=i-8
		var hidden:bool=s.phase=="outpost" and ((i in [3,4,5,6] and not Sim.discovered(me,i-2)) or (hunt>=0 and hunt<Sim.HUNTS.size() and not Survey.known(s.chart,Sim.HUNTS[hunt])))
		if hidden:
			text(row.position+Vector2(10,18),"Uncharted crossing" if i<8 else "Wild country",13,DIM)
			continue
		text(row.position+Vector2(10,17 if compact else 15),Wayfinder.NAMES[i],13 if compact else 15,Wayfinder.COLORS[i])
		if not compact: text(row.position+Vector2(10,30),Wayfinder.row_info(Wayfinder.KEYS[i],s,me),12,DIM)
	var z:=Wayfinder.zone(s.phase)
	var ext:=Wayfinder.extent(z)
	var m:Rect2=a.map_area
	var large:bool=z==0 and trial.continent_map
	var district:bool=z==0 and trial.regional_map
	var map:=chart_rect(large or district,ext.x/ext.y)
	var anchor:=Vector2(m.get_center().x,r.position.y+73)
	center(anchor,"ELDRYTH   •   48 × 36 km" if large else "REGIONAL CHART   •   2.4 × 1.8 km" if district else "SUNVALE   •   YOUR TRAIL" if z==0 else Wayfinder.title(z).to_upper(),16,CYAN)
	draw_rect(map,Color("#263c43"))
	draw_rect(map.grow(3),Color("#5f8590"),false,1)
	for i in range(1,6):
		var offset:=float(i)/6
		draw_line(Vector2(map.position.x+map.size.x*offset,map.position.y),Vector2(map.position.x+map.size.x*offset,map.end.y),Color("#38515a"))
		draw_line(Vector2(map.position.x,map.position.y+map.size.y*offset),Vector2(map.end.x,map.position.y+map.size.y*offset),Color("#38515a"))
	if district:
		regional.draw(self,map,trial.regional_center,s,me,trial.route(),trial.partner.peer,trial.modern_crossings())
		center(Vector2(m.get_center().x,m.end.y+17),"Click charted ground to pin a walking destination.",13,GOLD)
		center(Vector2(m.get_center().x,m.end.y+37),"Tan: trails   •   Dim: surveyed sector   •   Tab  Scale   •   H  Cancel pin",12,DIM)
		return
	if large:
		draw_continent(map,s,me)
		center(Vector2(m.get_center().x,m.end.y+17),"White dot   •   You      Gold   •   Places you have seen",12,DIM)
		var bearing:="Waystation  "+Sim.Land.bearing(me.p,Vector3.ZERO)
		if mode=="meeting":
			var point:Variant=trial.route().get("p")
			if point is Vector3: bearing="Meet up  "+Sim.Land.bearing(me.p,point)
		center(Vector2(m.get_center().x,m.end.y+39),bearing+"    •    Tab  Regional     M  Close"+("    •    U  Return" if trial.recall_available() else ""),13,GOLD)
		return
	if z==0:
		var rows:PackedInt32Array=s.get("chart",PackedInt32Array())
		draw_chart(map,rows)
		for i in range(7):
			var pos:=waypoint_at(map,ext,Sim.Land.SITES[i])
			if Sim.Land.Wild.edge(Sim.Land.SITES[i])<=0 and (s.get("towns",0)&(1<<i)):
				draw_rect(Rect2(pos-Vector2(48,9),Vector2(96,18)),Color(BG,.82))
				center(pos+Vector2(0,4),Sim.Land.NAMES[i],11,GOLD)
		var plaza:=waypoint_at(map,ext,Vector3.ZERO)
		if Survey.known(rows,Vector3.ZERO):
			draw_circle(plaza,4,GOLD)
			center(plaza+Vector2(0,-10),"Waystation",11,GOLD)
		if trial.camp_services:
			for i in range(Sim.Camps.POINTS.size()):
				var camp:Vector3=Sim.Camps.POINTS[i]
				if Sim.Land.Wild.edge(camp)>0 or not Survey.known(rows,camp): continue
				var at:=waypoint_at(map,ext,camp)
				draw_circle(at,4,Sim.Camps.COLOR)
				center(at+Vector2(0,-9),Sim.Camps.NAMES[i],11,Sim.Camps.COLOR)
		for i in range(3):
			if not Survey.known(rows,Sim.HUNTS[i]): continue
			var at:=waypoint_at(map,ext,Sim.HUNTS[i])
			draw_circle(at,4,Sim.HUNT_COLORS[i])
		for i in range(1,5):
			if not Survey.known(rows,Sim.PASSES[i]): continue
			var at:=waypoint_at(map,ext,Sim.PASSES[i])
			draw_arc(at,5,0,TAU,20,CYAN,2)
			if Sim.discovered(me,i): draw_circle(at,3,CYAN)
	elif z in [3,4]:
		var safe:=waypoint_at(map,ext,Vector3(0,0,Frontier.SAFE_Z if z==3 else Reservoir.SAFE_Z)).y
		draw_rect(Rect2(map.position.x,safe,map.size.x,map.end.y-safe),Color("#476b55"))
	for entry in ([] if z==0 else Wayfinder.features(z)):
		var pos:=waypoint_at(map,ext,entry[0])
		var clr:Color=[GOLD,CYAN,Color("#baa5f4"),Color("#86cbc4")][entry[2]]
		draw_circle(pos,4 if entry[2]==3 else 6,clr)
		if not str(entry[1]).is_empty():
			var width:=font.get_string_size(entry[1],HORIZONTAL_ALIGNMENT_LEFT,-1,11).x
			var label_x:=clampf(pos.x-width*.5,map.position.x+2,map.end.x-width-2)
			text(Vector2(label_x,pos.y-9),entry[1],11,Color.WHITE)
	for e in s.foes.values():
		if z!=0 or Survey.known(s.chart,e.p): draw_circle(waypoint_at(map,ext,e.p),4,RED)
	for id in s.players:
		if z==0 and id!=me.id and not Survey.known(s.chart,s.players[id].p): continue
		var pos:=waypoint_at(map,ext,s.players[id].p)
		draw_circle(pos,5 if id==me.id else 4,Color.WHITE if id==me.id else COLOR_SAFE())
		if id==trial.partner.peer: draw_arc(pos,9,0,TAU,24,Partner.MINT,2,true)
	var route:Dictionary=trial.route()
	if Wayfinder.precision(route,me.p) and (z!=0 or Survey.known(s.chart,route.p)):
		var target:=waypoint_at(map,ext,route.p)
		draw_arc(target,11,0,TAU,24,GOLD,2.0,true)
		draw_circle(target,2.5,GOLD)
	var legend_y:=m.end.y+17
	center(Vector2(m.get_center().x,legend_y),"● You   •   Allies (green)   •   Foes (red)   •   Tan trails" if z==0 else "● You   •   Allies (green)   •   Foes (red)   •   Gold ring: target",11,DIM)
	var label:String=route.get("line","Explore freely")
	var destination:Variant=route.get("destination",route.get("p"))
	if destination is Vector3: label+="   •   "+Wayfinder.bearing_hint(me.p,destination)
	center(Vector2(m.get_center().x,legend_y+22),label,13,GOLD)
	center(Vector2(m.get_center().x,legend_y+42),"Tab   Continent   •   M / Esc close"+("   •   U  Return to town" if trial.recall_available() else ""),11,DIM)

func passage(at:Vector2,words:String,width:float,col:Color):
	draw_multiline_string(font,at,words,HORIZONTAL_ALIGNMENT_LEFT,width,16,-1,col)

func story(me:Dictionary,r:Rect2):
	var book:Array=trial.frame.get("story",Sim.Story.EMPTY)
	var local_chapter:=Sim.Land.Sites.nearby(me.p) if trial.frame.phase=="outpost" else -1
	var i:=Wayfinder.chapter(trial.frame,me.p,local_chapter if local_chapter>=0 else trial.story_chapter)
	var seals:=0
	for j in range(7):
		if book[j]&Sim.Story.CLAIM: seals+=1
	var region:Dictionary=Sim.Story.Lore.REGIONS[i]
	var left:=r.position+Vector2(23,0)
	var width:=r.size.x-46
	var choice:bool=trial.can_decide()
	var finale:bool=choice or book[7]!=0
	if not finale and Wayfinder.unknown(trial.frame,i):
		text(left+Vector2(0,36),"The next memory",23,GOLD)
		text(left+Vector2(0,67),"Eternal Order    •    %d / 7 memories restored"%seals,14,CYAN)
		passage(left+Vector2(0,130),"A faint light stirs beyond the lands you know. Follow it, or look for signs of the Order on your own.",width,Color.WHITE)
		text(left+Vector2(0,245),"T   Follow the light    •    L / Esc   Close",16,GOLD)
		return
	text(left+Vector2(0,36),"The fate of the light" if finale else region.name,23,GOLD)
	text(left+Vector2(0,61),"Eternal Order    •    %d / 7 memories restored"%seals,14,CYAN)
	draw_line(left+Vector2(0,76),left+Vector2(width,76),Color("#466775"))
	if finale:
		if choice:
			text(left+Vector2(0,110),"Your decision is permanent for this hero.",16,GOLD)
			for n in range(3):
				var selected:bool=trial.story_choice==n
				passage(left+Vector2(0,155+72*n),"%d    "%(n+1)+Sim.Story.Lore.ENDINGS[n],width,CYAN if selected else Color.WHITE)
			text(left+Vector2(0,380),"Enter   Confirm your choice" if trial.story_choice>=0 else "1 / 2 / 3    Select a fate",16,GOLD)
		else:
			passage(left+Vector2(0,126),Sim.Story.Lore.ENDINGS[book[7]-1],width,GOLD)
			text(left+Vector2(0,242),"Your journey through Eldryth continues.",16,CYAN)
	else:
		text(left+Vector2(0,108),region.npc,18,GOLD)
		passage(left+Vector2(0,138),region.intro,width,Color.WHITE)
		passage(left+Vector2(0,238),region.quest,width,CYAN)
		var clue:=Sim.Story.objective(book,i,me.p)
		if trial.frame.phase!="outpost": clue="Return to the overworld to continue."
		elif seals==7: clue="Seek the Echo at Sanctum Prime."
		elif book[i]&Sim.Story.CLAIM: clue="Follow the distant signals to another settlement."
		elif not Sim.Story.ready(book[i],i) and book[i]:
			var target:Variant=Wayfinder.story_route(trial.frame,me.p,i,trial.story_clue if i==trial.story_chapter else null).get("p")
			if target is Vector3: clue+="    •    "+Wayfinder.bearing_hint(me.p,target)
		text(left+Vector2(0,316),clue,15,GOLD)
		text(left+Vector2(0,353),region.reward+("    •    Claimed" if book[i]&Sim.Story.CLAIM else "    •    2 Aether at the guide"),15,DIM)
	draw_line(left+Vector2(0,399),left+Vector2(width,399),Color("#466775"))
	text(left+Vector2(0,427),"L / Esc   Close      T   Track story      World stays live" if not finale else "L / Esc   Close      World stays live",14,DIM)
