extends Control
const Compass=preload("res://realm_atlas.gd")
# Original compact field interface. All world markers are drawn from live game positions.
var game: Node3D
var font: Font = ThemeDB.fallback_font
const BG=Color("#111e2b")
const EDGE=Color("#567887")
const GOLD=Color("#edcb92")
const P=Color("#d5eaf0")
const DIM=Color("#8cabb8")
const CYAN=Color("#63cbe1")
const RED=Color("#bd5369")
func _ready():
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
func _process(_dt):
	queue_redraw()
func panel(r:Rect2,opacity:=0.88):
	draw_style_box(style(opacity),r)
func style(opacity:float)->StyleBoxFlat:
	var s:=StyleBoxFlat.new()
	s.bg_color=Color(BG,opacity)
	s.border_color=Color(EDGE,.76)
	s.set_border_width_all(1)
	s.set_corner_radius_all(6)
	return s
func txt(p:Vector2,s:String,px:=15,c:=P):
	draw_string(font,p,s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,c)
func center(p:Vector2,s:String,px:=15,c:=P):
	var width:=font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	txt(p-Vector2(width*.5,0),s,px,c)
func bar(r:Rect2,value:float,max_value:float,c:Color):
	draw_rect(r,Color("#243343"))
	draw_rect(Rect2(r.position+Vector2(1,1),Vector2(maxf(0,(r.size.x-2)*clampf(value/maxf(1,max_value),0,1)),r.size.y-2)),c)
	draw_rect(r,Color("#5c7180"),false,1)
func map_pt(pos:Vector3,mid:Vector2,radius:float)->Vector2:
	return mid+Vector2(pos.x/51,pos.z/59).limit_length(1.)*radius
func diamond(p:Vector2,size:float,c:Color):
	draw_colored_polygon(PackedVector2Array([p+Vector2(0,-size),p+Vector2(size,0),p+Vector2(0,size),p+Vector2(-size,0)]),c)
func hot_rect(i:int)->Rect2:
	return Rect2(Vector2(size.x*.5-293+i*74,size.y-88),Vector2(66,64))
func hot_slot(p:Vector2)->int:
	for i in range(8):
		if hot_rect(i).has_point(p): return i
	return -1
func skill_icon(p:Vector2,i:int,c:Color):
	match i:
		0:
			draw_line(p+Vector2(-10,11),p+Vector2(10,-11),c,4,true)
			draw_line(p+Vector2(-14,3),p+Vector2(-3,14),GOLD,3,true)
		1:
			draw_arc(p,13,0,TAU,32,c,2,true)
			diamond(p,8,c)
			draw_arc(p,6,0,TAU,24,GOLD,1,true)
		2:
			draw_rect(Rect2(p+Vector2(-3,-12),Vector2(6,24)),c)
			draw_rect(Rect2(p+Vector2(-12,-3),Vector2(24,6)),c)
		3:
			diamond(p,15,c)
			draw_arc(p,19,0,TAU,32,GOLD,2,true)
		4:
			draw_rect(Rect2(p+Vector2(-8,-7),Vector2(16,19)),c)
			draw_rect(Rect2(p+Vector2(-4,-14),Vector2(8,7)),GOLD)
			draw_rect(Rect2(p+Vector2(-6,-3),Vector2(12,8)),Color("#4e9d77"))
		5,6:
			mastery_icon(p,str(game.masteries.ability(i-5).id),c)
		7:
			for j in range(2):
				var q:=p+Vector2(-9+j*10,0)
				draw_polyline(PackedVector2Array([q+Vector2(-4,-9),q+Vector2(4,0),q+Vector2(-4,9)]),c,3,true)
func mastery_icon(p:Vector2,id:String,c:Color):
	match id:
		"sunder":
			# Fractured shield.
			draw_polyline(PackedVector2Array([p+Vector2(-11,-12),p+Vector2(-11,2),p+Vector2(0,14),p+Vector2(11,2),p+Vector2(11,-12),p+Vector2(-11,-12)]),c,2,true)
			draw_polyline(PackedVector2Array([p+Vector2(-1,-11),p+Vector2(-5,-2),p+Vector2(4,1),p+Vector2(0,12)]),GOLD,2,true)
		"iron_guard":
			draw_colored_polygon(PackedVector2Array([p+Vector2(-12,-11),p+Vector2(12,-11),p+Vector2(10,5),p+Vector2(0,14),p+Vector2(-10,5)]),c)
			diamond(p,6,BG)
		"frostbind":
			for j in range(3):
				var d:=Vector2.from_angle(j*PI/3)*13
				draw_line(p-d,p+d,c,2,true)
			diamond(p,5,GOLD)
		"arc_chain":
			draw_polyline(PackedVector2Array([p+Vector2(-13,-11),p+Vector2(-5,0),p+Vector2(3,-5),p+Vector2(0,9),p+Vector2(12,13)]),c,3,true)
			draw_circle(p+Vector2(-13,-11),3,GOLD)
			draw_circle(p+Vector2(12,13),3,GOLD)
		"venom":
			draw_colored_polygon(PackedVector2Array([p+Vector2(0,-14),p+Vector2(10,2),p+Vector2(0,12),p+Vector2(-10,2)]),c)
			draw_circle(p+Vector2(-2,3),3,BG)
		"nightfall":
			draw_line(p+Vector2(-12,12),p+Vector2(9,-12),c,3,true)
			draw_line(p+Vector2(-9,-12),p+Vector2(12,12),c,3,true)
			diamond(p,4,GOLD)
		"judgment":
			draw_arc(p,12,0,TAU,28,c,2,true)
			draw_line(p+Vector2(0,-15),p+Vector2(0,15),c,3,true)
			draw_line(p+Vector2(-8,0),p+Vector2(8,0),GOLD,2,true)
		"dawnfield":
			draw_arc(p,13,0,TAU,32,c,3,true)
			draw_arc(p,8,0,TAU,24,GOLD,1,true)
			draw_line(p+Vector2(0,-6),p+Vector2(0,6),c,3,true)
			draw_line(p+Vector2(-6,0),p+Vector2(6,0),c,3,true)

func bearing(destination:Vector3)->String:
	var pos:Vector3=game.hero.position
	return "%s %dm"%[Compass.arrow(pos,destination,game.camera_yaw),roundi(pos.distance_to(destination))]

func story_route()->String:
	if not game.shards.is_empty():
		var closest:Node3D=game.shards[0]
		for shard in game.shards:
			if shard.position.distance_squared_to(game.hero.position)<closest.position.distance_squared_to(game.hero.position):
				closest=shard
		return "Fragment  "+bearing(closest.position)
	var nearest:Node3D
	for e in game.enemies:
		if e.get("campaign_id",-1)<0: continue
		if nearest==null or e.n.position.distance_squared_to(game.hero.position)<nearest.position.distance_squared_to(game.hero.position):
			nearest=e.n
	if nearest!=null: return "Guardian  "+bearing(nearest.position)
	return "Memory shrine  "+bearing(game.gate.position)

func _draw():
	if not is_instance_valid(game) or game.state.is_empty() or not is_instance_valid(game.hero): return
	var st:Dictionary=game.state
	var region:Dictionary=game.L.REGIONS[st.region]
	var w:=size.x
	var h:=size.y
	# Player unit frame.
	panel(Rect2(18,18,260,91))
	draw_circle(Vector2(49,49),22,Color("#344c5d"))
	draw_arc(Vector2(49,49),22,0,TAU,40,GOLD,1,true)
	diamond(Vector2(49,49),14,Color(game.L.FACTIONS[st.faction][4]))
	txt(Vector2(76,39),"%s   Lv.%d"%[game.hero_name,st.level],17,GOLD)
	txt(Vector2(76,55),game.build,12,DIM)
	bar(Rect2(76,62,189,13),game.hp,game.max_hp(),RED)
	bar(Rect2(76,79,189,8),game.energy,100,CYAN)
	center(Vector2(171,73),"%d / %d"%[int(game.hp),int(game.max_hp())],11,Color.WHITE)
	txt(Vector2(31,101),"%d g"%st.gold,12,GOLD)
	var points:int=game.Progression.points(st)
	if points>0: txt(Vector2(112,101),"K  %d talent point(s)"%points,12,GOLD)
	var buff:String=game.masteries.player_status()
	if not buff.is_empty():
		panel(Rect2(18,115,204,27),.92)
		txt(Vector2(28,134),buff,13,Color("#d5e9a8"))
	# Selected target, shown only when relevant.
	var target:Dictionary=game.selected_target()
	if not target.is_empty():
		var casting:bool=not target.cast.is_empty()
		var boss:bool=target.profile.id in ["warden","vault"]
		var debuffs:String=game.masteries.target_status(target)
		var r:=Rect2(w*.5-152,18,304,(96 if casting else 67)+(22 if not debuffs.is_empty() else 0))
		panel(r)
		center(Vector2(w*.5,39),target.n.get_meta("enemy_name",region.enemy),15,Color("#f4afb1"))
		var name:String="Unstable" if boss and target.hp<=target.max*.5 else ("Vault engine" if target.profile.id=="vault" else "Eternal Engine") if boss else game.EnemyCombat.ATTACKS[target.profile.attack].name
		if casting: name=target.cast.name
		center(Vector2(w*.5,53),name,11,Color("#f5ba8e") if casting else DIM)
		bar(Rect2(r.position+Vector2(12,39),Vector2(280,17)),target.hp,target.max,RED)
		center(Vector2(w*.5,69),"%d / %d"%[maxi(0,int(target.hp)),int(target.max)],12,Color.WHITE)
		if casting:
			var progress:float=1.0-float(target.wind)/float(target.cast.duration)
			bar(Rect2(r.position+Vector2(12,63),Vector2(280,10)),progress*100.0,100.0,Color("#ed9c57"))
			center(Vector2(w*.5,109),"%.1fs  •  MOVE OR INTERRUPT"%float(target.wind),11,GOLD)
		if not debuffs.is_empty(): center(Vector2(w*.5,r.end.y-6),debuffs,12,Color("#cbe9ad"))
	# Minimap, explicit marks for live objectives, enemies and player.
	var mp:=Vector2(w-94,94)
	var q:=Rect2(w-252,202,234,82)
	if game.delve.active:
		draw_delve(mp,q)
	elif game.in_wilderness():
		var p:Vector3=game.outdoor_point()
		var name_:String=game.Land.title(p)
		var x:=w*.5
		var heading:String=["N","NW","W","SW","S","SE","E","NE"][posmod(roundi(game.camera_yaw/(PI*.25)),8)]
		panel(Rect2(x-131,15,262,34),.76)
		center(Vector2(x,38),heading+"   •   "+name_,16,GOLD)
		var clue:String=game.Land.trail_hint(p,game.Land.visits(game.state.visited))
		center(Vector2(x,67),clue+"    •    M  Map" if not clue.is_empty() else "M  Map",14,P)
	else:
		draw_circle(mp,76,Color("#152637"))
		draw_circle(mp,70,Color(region.color).darkened(.55))
		draw_arc(mp,75,0,TAU,64,EDGE,2,true)
		draw_line(mp+Vector2(0,-64),mp+Vector2(0,64),Color("#a0abb1"),7,true)
		var safe_y:float=game.SAFE_EDGE/59.0*62
		draw_line(mp+Vector2(-55,safe_y),mp+Vector2(55,safe_y),Color("#81d3a0"),2,true)
		center(mp+Vector2(-36,45),"SAFE",10,Color("#a0eab2"))
		for x in game.shards:
			if is_instance_valid(x): diamond(map_pt(x.position,mp,62),4,GOLD)
		for cache in game.caches:
			if is_instance_valid(cache): diamond(map_pt(cache.position,mp,62),3,Color("#a6d899"))
		for resource in game.resource_nodes:
			if is_instance_valid(resource.n): draw_circle(map_pt(resource.n.position,mp,62),2.3,game.resource_color(resource.kind))
		for e in game.enemies:
			if is_instance_valid(e.n): draw_circle(map_pt(e.n.position,mp,62),4 if int(e.get("hunt_id",-1))>=0 else 3,game.hunts.COLOR if int(e.get("hunt_id",-1))>=0 else Color("#ec7787"))
		diamond(map_pt(game.gate.position,mp,62),5,CYAN)
		diamond(map_pt(game.guide.position,mp,62),5,GOLD)
		if is_instance_valid(game.waystone): diamond(map_pt(game.waystone.position,mp,62),4,game.WaystoneArt.COLOR)
		for p in game.contracts.map_positions():
			var pt:=map_pt(p,mp,62)
			if game.contracts.status()=="ready":
				draw_circle(pt,5.5,Color("#18232f"))
				draw_rect(Rect2(pt-Vector2(4.5,4.5),Vector2(9,9)),game.FieldContracts.TURN_IN_COLOR,true)
				center(pt+Vector2(0,3.5),"?",10,Color("#18232f"))
			else: draw_rect(Rect2(pt-Vector2(3.5,3.5),Vector2(7,7)),game.FieldContracts.COLOR,false,2)
		if game.contracts.escort_started:
			draw_arc(map_pt(game.contracts.ESCORT_WAYPOINTS[-1],mp,62),6,0,TAU,20,Color("#94e1b4"),1.5,true)
		if game.hunts.available() and is_instance_valid(game.hunts.giver):
			var pt:=map_pt(game.hunts.giver.position,mp,62)
			draw_circle(pt,6,Color("#172331"))
			center(pt+Vector2(0,4),"?" if game.hunts.status()=="ready" else "H",11,game.GOLD if game.hunts.status()=="ready" else game.hunts.COLOR)
		if is_instance_valid(game.delve.entrance):
			var vault_pt:=map_pt(game.delve.ENTRY,mp,62)
			draw_circle(vault_pt,6,BG)
			center(vault_pt+Vector2(0,4),"D",11,game.delve.COLOR)
		if is_instance_valid(game.restoration.steward):
			var rest_pt:=map_pt(game.restoration.PLAZA_POS,mp,62)
			draw_circle(rest_pt,6,BG)
			center(rest_pt+Vector2(0,4),"?" if game.restoration.status()=="ready" else "R",11,GOLD if game.restoration.status()=="ready" else game.restoration.COLOR)
			for site in game.restoration.sites: diamond(map_pt(site.n.position,mp,62),4,game.restoration.COLOR)
		var hp_pt:=map_pt(game.hero.position,mp,62)
		var fw:=Vector2(-sin(game.camera_yaw),-cos(game.camera_yaw))
		var side:=Vector2(-fw.y,fw.x)
		draw_colored_polygon(PackedVector2Array([hp_pt+fw*8,hp_pt-fw*5+side*5,hp_pt-fw*5-side*5]),Color.WHITE)
		center(mp+Vector2(0,-58),"N",12,GOLD)
		center(Vector2(w-94,184),region.name,13,GOLD)
		# Compact quest tracker; story and full objectives stay in the journal.
		panel(q,.78)
		txt(q.position+Vector2(12,20),"CURRENT QUEST",11,DIM)
		if game.RegionProgress.cleared(st,int(st.region)):
			txt(q.position+Vector2(12,40),"✓  Campaign cleared",15,GOLD)
			txt(q.position+Vector2(12,62),"J  Hunts  •  M Map",13,P)
		elif not game.guide_seen():
			txt(q.position+Vector2(12,42),"!  Speak to your guide",15,GOLD)
			txt(q.position+Vector2(12,62),"Guide  "+bearing(game.guide.position)+"  •  E to speak",13,P)
		else:
			txt(q.position+Vector2(12,40),"◆  Fragments   %d / 3"%st.found,14,GOLD)
			txt(q.position+Vector2(12,58),"◆  Guardians   %d / %d"%[st.kills,region.count],14,P)
			txt(q.position+Vector2(12,75),story_route(),12,CYAN)
		# Only accepted field contracts deserve space in the tracker.
		var contract_status:String=game.contracts.status()
		if contract_status in ["active","ready"]:
			var job:Dictionary=game.FieldContracts.job(int(st.region))
			var field:=Rect2(q.position+Vector2(0,q.size.y+6),Vector2(q.size.x,76))
			panel(field,.87)
			if contract_status=="ready":
				txt(field.position+Vector2(12,19),"✓  OBJECTIVE COMPLETE",13,game.FieldContracts.TURN_IN_COLOR)
				txt(field.position+Vector2(12,39),game.contracts.target_caption(),13,P)
				txt(field.position+Vector2(12,59),game.contracts.target_distance()+"  •  M map",12,game.FieldContracts.TURN_IN_COLOR)
			else:
				txt(field.position+Vector2(12,19),job.short,14,game.FieldContracts.COLOR)
				txt(field.position+Vector2(12,40),game.contracts.summary(),13,P)
				txt(field.position+Vector2(12,59),game.contracts.target_distance()+"  •  L details",12,DIM)
		if game.hunts.status() in ["active","ready"]:
			var y:=q.end.y+6+(82 if contract_status in ["active","ready"] else 0)
			var hunt:=Rect2(w-252,y,234,65)
			panel(hunt,.87)
			txt(hunt.position+Vector2(12,19),"WILDERNESS HUNT",11,game.hunts.COLOR)
			txt(hunt.position+Vector2(12,39),game.hunts.summary(),14,game.GOLD if game.hunts.status()=="ready" else P)
			txt(hunt.position+Vector2(12,56),game.hunts.distance(),12,DIM)
		if game.restoration.status() in ["active","ready"]:
			var ry:=q.end.y+6+(82 if contract_status in ["active","ready"] else 0)+(71 if game.hunts.status() in ["active","ready"] else 0)
			var rr:=Rect2(w-252,ry,234,65)
			panel(rr,.87)
			txt(rr.position+Vector2(12,19),"RECLAMATION ROUTE",11,game.restoration.COLOR)
			txt(rr.position+Vector2(12,39),game.restoration.summary(),14,GOLD if game.restoration.status()=="ready" else P)
			txt(rr.position+Vector2(12,56),game.restoration.distance(),12,DIM)
	# Combatant health plates appear only on enemies near the player.
	for e in game.enemies:
		var actor:Node3D=e.n
		var height:float=actor.get_meta("plate_height",2.45)
		if actor.position.distance_to(game.hero.position)>20 or game.cam.is_position_behind(actor.position+Vector3(0,height,0)): continue
		var pt:Vector2=game.cam.unproject_position(actor.position+Vector3(0,height-.14,0))
		bar(Rect2(pt+Vector2(-31,-3),Vector2(62,5)),e.hp,e.max,RED)
	# Clear safe-zone indicator, no extra panels.
	if game.hero.position.z>game.SAFE_EDGE and not game.in_wilderness():
		center(Vector2(w*.5,26),("ECHO VAULT • ENTRY" if game.delve.active else game.RegionArt.palette(int(st.region)).settlement.to_upper())+"  •  SAFE",14,Color("#b8f4c6"))
	# Hotbar: original icon set and readable cooldowns.
	var cds: Array = [game.cooldown,game.power_cd,game.heal_cd,game.signature_cd,game.tonic_cd,game.masteries.cooldowns[0],game.masteries.cooldowns[1],game.dash_cd]
	var names: Array = ["Strike","Resonance","Recovery","Dodge"]
	if game.build=="Mage": names=["Arc bolt","Light burst","Recovery","Dodge"]
	elif game.build=="Rogue": names=["Quick cut","Shadow burst","Recovery","Dodge"]
	elif game.build=="Cleric": names=["Radiant bolt","Sanctify","Recovery","Dodge"]
	names.insert(3,game.signature().name if st.level>=2 else "Lv. 2")
	names.insert(4,"Tonic ×%d"%game.Crafting.tonic_count(st))
	names.insert(5,game.masteries.ability(0).short if game.masteries.unlocked(0) else "Lv. 3")
	names.insert(6,game.masteries.ability(1).short if game.masteries.unlocked(1) else "Lv. 5")
	var keys: Array = ["1","2","3","4","5","6","7","Shift"]
	var colors: Array = [GOLD,CYAN,Color("#82d7ab"),Color("#caa1ff"),Color("#92dab9"),Color(game.masteries.ability(0).color),Color(game.masteries.ability(1).color),Color("#a8b9eb")]
	for i in range(8):
		var r:=hot_rect(i)
		panel(r,.95)
		var c:Color=colors[i]
		if cds[i]>.08 or (i==3 and st.level<2) or (i==4 and game.Crafting.tonic_count(st)==0) or (i in [5,6] and (not game.masteries.unlocked(i-5) or game.energy<float(game.masteries.ability(i-5).cost))): c=c.darkened(.45)
		skill_icon(r.position+Vector2(33,25),i,c)
		txt(r.position+Vector2(5,13),keys[i],11,DIM)
		center(r.position+Vector2(33,55),names[i],10,P)
		if cds[i]>.08:
			center(r.position+Vector2(33,34),str(ceil(cds[i])),16,Color.WHITE)
	bar(Rect2(w*.5-293,h-16,584,5),st.xp,st.level*100,GOLD)
	# Contextual tooltip only when a new ability is hovered; the world stays clear.
	var hover:=hot_slot(get_local_mouse_position()) if game.active else -1
	if hover in [5,6] and not (game.message_time>0 and game.message.begins_with("Quest objective complete!")):
		var a:Dictionary=game.masteries.ability(hover-5)
		var tooltip:=Rect2(clampf(hot_rect(hover).get_center().x-205,12,w-422),h-252,410,104)
		panel(tooltip,.98)
		var condition:="Level %d"%a.level if not game.masteries.unlocked(hover-5) else "Recharging" if cds[hover]>.08 else "Low resonance" if game.energy<float(a.cost) else "Ready"
		txt(tooltip.position+Vector2(12,22),str(a.name)+"  •  "+condition,15,Color(a.color))
		# Wrap to two lines at actual font width.
		var lines:PackedStringArray=[]
		var line:=""
		for word in str(a.description).split(" "):
			var trial:=line+" "+word if not line.is_empty() else word
			if font.get_string_size(trial,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x>386 and not line.is_empty():
				lines.append(line)
				line=word
			else: line=trial
		if not line.is_empty(): lines.append(line)
		for j in range(lines.size()): txt(tooltip.position+Vector2(12,42+j*16),lines[j],13,P)
		txt(tooltip.position+Vector2(12,92),"%d resonance  •  %ds cooldown"%[a.cost,int(a.cd)],12,DIM)
	# Minimal contextual interaction and transient feedback.
	var hint:String=game.context_prompt()
	if game.message_time>0 and game.message.begins_with("Quest objective complete!"):
		var ww:=maxf(250,font.get_string_size(game.message,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x+32)
		panel(Rect2(w*.5-ww*.5,h-180,ww,36),.95)
		center(Vector2(w*.5,h-156),game.message,15,game.FieldContracts.TURN_IN_COLOR)
	if game.message_time>0 and game.message.begins_with("Circuit unchanged"):
		center(Vector2(w*.5,h-113),game.message,15,GOLD)
	elif not hint.is_empty():
		var rw:=maxf(190,font.get_string_size(hint).x+42)
		panel(Rect2(w*.5-rw*.5,h-132,rw,32),.78)
		center(Vector2(w*.5,h-110),hint,15,GOLD)
	elif game.message_time>0 and game.message.length()<100 and not game.message.begins_with("Quest objective complete!"):
		var width:=font.get_string_size(game.message,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x+38
		panel(Rect2((w-width)*.5,h-136,width,32),.81)
		center(Vector2(w*.5,h-113),game.message,15,GOLD)
	draw_rect(Rect2(0,h-37,336,25),Color(BG,.84))
	draw_rect(Rect2(w-188,h-37,188,25),Color(BG,.84))
	txt(Vector2(20,h-20),"I Pack    M Map    K Talents    J Journal    L Contract",13,DIM)
	txt(Vector2(w-175,h-20),"RMB drag • camera",13,DIM)


func vault_pt(p:Vector3,mp:Vector2)->Vector2:
	return mp+Vector2(p.x*2.05,p.z*1.18)

func draw_delve(mp:Vector2,q:Rect2):
	draw_circle(mp,76,Color("#152637"))
	draw_circle(mp,70,Color("#20393e"))
	draw_arc(mp,75,0,TAU,64,EDGE,2,true)
	draw_rect(Rect2(mp-Vector2(29,61),Vector2(58,122)),Color("#38535a"))
	draw_rect(Rect2(mp+Vector2(-29,26),Vector2(58,35)),Color("#35594c"))
	draw_rect(Rect2(mp-Vector2(29,61),Vector2(58,122)),EDGE,false,1)
	for i in range(2):
		var y:float=float(game.delve.DOORS[i])*1.18
		draw_line(mp+Vector2(-29,y),mp+Vector2(-6,y),EDGE,2)
		draw_line(mp+Vector2(6,y),mp+Vector2(29,y),EDGE,2)
		if game.delve.doors[i].visible: draw_line(mp+Vector2(-6,y),mp+Vector2(6,y),GOLD,3)
	for e in game.enemies: draw_circle(vault_pt(e.n.position,mp),4 if e.profile.id=="vault" else 3,RED)
	if game.delve.stage==1 and game.enemies.is_empty():
		for i in range(2):
			if not game.delve.lit[i]: diamond(vault_pt(game.delve.PYLONS[i],mp),5,CYAN)
	if game.delve.stage==3:
		center(vault_pt(game.delve.CHEST,mp)+Vector2(0,4),"?",14,GOLD)
	diamond(vault_pt(game.delve.EXIT,mp),5,CYAN)
	var pos:=vault_pt(game.hero.position,mp)
	var fw:=Vector2(-sin(game.camera_yaw),-cos(game.camera_yaw))
	var side:=Vector2(-fw.y,fw.x)
	draw_colored_polygon(PackedVector2Array([pos+fw*7,pos-fw*4+side*4,pos-fw*4-side*4]),Color.WHITE)
	center(mp+Vector2(49,-39),"N",12,GOLD)
	center(Vector2(mp.x,184),"Echo Vault",13,GOLD)
	panel(q,.90)
	txt(q.position+Vector2(12,20),game.delve.chamber().to_upper(),11,DIM)
	txt(q.position+Vector2(12,42),game.delve.summary(),14,GOLD if game.delve.stage>=3 else P)
	txt(q.position+Vector2(12,63),game.delve.distance(),13,CYAN)
