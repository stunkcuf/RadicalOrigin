extends Control
## Original live schematic of the current region, with exact world positions.
var game:Node3D
var wide:=true
var mist=preload("res://map_mist.gd").new()
var font:Font=ThemeDB.fallback_font
const C_TEXT=Color("#cbdce4")
const C_BOUND=Color("#537181")
const C_QUEST=Color("#b0c9ff")

func _ready():
	custom_minimum_size=Vector2(270,350)
	mouse_filter=Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND

func _gui_input(event):
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT and not game.delve.active:
		wide=not wide
		queue_redraw()
		accept_event()

func locate(p:Vector3)->Vector2:
	var delta:Vector3=p-game.Land.CENTER
	var r:=map_rect()
	return r.get_center()+Vector2(delta.x,delta.z)*minf(r.size.x/720.,r.size.y/640.)

func continent_map():
	var r:=map_rect()
	if game.Land.Wild.edge(game.outdoor_point())>0 or game.state.visited.size()>1:
		var atlas:=Rect2(r.position,Vector2(r.size.x,r.size.x*.75))
		text(Vector2(12,21),"ELDRYTH    /    NORTH  ↑",14)
		draw_texture_rect(game.Land.Wild.overview(),atlas,false)
		mist.draw(self,atlas,game.personal_map.broad)
		for i in game.state.visited:
			var mark:Vector2=atlas.position+game.Land.Wild.uv(game.Land.SITES[i])*atlas.size
			diamond(mark,Color("#f7c770"),3)
		var here:Vector2=atlas.position+game.Land.Wild.uv(game.outdoor_point())*atlas.size
		draw_circle(here,7,Color("#132332"))
		diamond(here,Color.WHITE,5)
		text(Vector2(12,atlas.end.y+22),game.Land.title(game.outdoor_point()),14)
		text(Vector2(12,atlas.end.y+44),"Windreach   "+game.Land.bearing(game.outdoor_point(),Vector3.ZERO),13)
		text(Vector2(12,atlas.end.y+66),game.Land.trail_hint(game.outdoor_point(),game.Land.visits(game.state.visited)),13)
		return
	text(Vector2(12,21),"ELDRYTH    /    NORTH  ↑",14,Color("#eac886"))
	draw_rect(r,Color("#172d36"))
	for i in range(7):
		if not game.RegionProgress.unlocked(game.state,i): continue
		var here:Vector2=locate(game.Land.SITES[i])
		var hue:Color=game.Land.COLORS[i]
		draw_circle(here,29,Color(hue,.24))
		draw_arc(here,29,0,TAU,32,Color(hue,.47),1.2,true)
		var seen:bool=game.RegionProgress.unlocked(game.state,i)
		diamond(here,hue if seen else Color("#879fa7"),4)
		var title:String=["Shores","Forest","Relays","Wastes","Vale","Island","Sanctum"][i] if seen else "?"
		var width:=font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x
		text(Vector2(clampf(here.x-width*.5,r.position.x+2,r.end.x-width-2),here.y+18),title,12)
	var basin:=locate(Vector3.ZERO)
	if game.personal_map.known(game.personal_map.rows,Vector3.ZERO): text(basin+Vector2(-25,4),"Windreach",11)
	if game.personal_map.known(game.personal_map.rows,Vector3(-144,0,0)): text(locate(Vector3(-144,0,0))+Vector2(-24,-8),"Starfall",11)
	var point:=locate(game.outdoor_point())
	var fw:=Vector2(-sin(game.camera_yaw),-cos(game.camera_yaw))
	var side:=Vector2(-fw.y,fw.x)
	draw_circle(point,10,Color("#091725"))
	draw_colored_polygon(PackedVector2Array([point+fw*8,point-fw*5+side*5,point-fw*5-side*5]),Color.WHITE)
	text(Vector2(12,r.end.y+23),"Click map for local objectives",14,Color("#95e4df"))
	text(Vector2(12,r.end.y+45),"▲  You     ◆  Discovered",13)
	text(Vector2(12,r.end.y+66),"Follow the landscape on foot.",13)

func map_rect()->Rect2:
	return Rect2(Vector2(13,32),Vector2(maxf(1,size.x-26),maxf(1,size.y-125)))

func project(p:Vector3)->Vector2:
	var r:=map_rect()
	if game.delve.active: return r.position+Vector2(clampf((p.x+15)/30,0,1),clampf((p.z+53)/106,0,1))*r.size
	return r.position+Vector2(clampf((p.x+51)/102,0,1),clampf((p.z+60)/120,0,1))*r.size

func text(at:Vector2,s:String,px:=13,c:=C_TEXT):
	draw_string(font,at,s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,c)

func diamond(p:Vector2,col:Color,r:=4.0):
	draw_colored_polygon(PackedVector2Array([p+Vector2(0,-r),p+Vector2(r,0),p+Vector2(0,r),p+Vector2(-r,0)]),col)

func _draw():
	if not is_instance_valid(game) or game.state.is_empty() or not is_instance_valid(game.hero): return
	if game.delve.active: draw_vault();return
	if wide: continent_map();return
	var r:=map_rect()
	draw_rect(Rect2(Vector2.ZERO,size),Color("#152336"))
	text(Vector2(13,21),"LOCAL MAP",14,Color("#edcb92"))
	text(Vector2(size.x-25,21),"N ↑",12,C_TEXT)
	var region:Dictionary=game.L.REGIONS[game.state.region]
	draw_rect(r,Color(region.color).darkened(.56))
	# Safe settlement and road are deliberately schematic, not a topographic map.
	var south:=project(Vector3(0,0,game.SAFE_EDGE)).y
	draw_rect(Rect2(Vector2(r.position.x,south),Vector2(r.size.x,r.end.y-south)),Color("#37534a"))
	for i in range(1,5):
		var x:=r.position.x+r.size.x*float(i)/5
		var y:=r.position.y+r.size.y*float(i)/5
		draw_line(Vector2(x,r.position.y),Vector2(x,r.end.y),Color(C_BOUND,.25),1)
		draw_line(Vector2(r.position.x,y),Vector2(r.end.x,y),Color(C_BOUND,.25),1)
	draw_line(project(Vector3(0,0,-53)),project(Vector3(0,0,49)),Color("#a6aaa4"),5,true)
	draw_line(Vector2(r.position.x,south),Vector2(r.end.x,south),Color("#80c99b"),2)
	text(Vector2(r.position.x+6,south+15),"SAFE",11,Color("#a5deb5"))
	draw_rect(r,C_BOUND,false,1)
	for res in game.resource_nodes:
		if is_instance_valid(res.n): draw_circle(project(res.n.position),2.4,game.resource_color(res.kind))
	for enemy in game.enemies:
		if is_instance_valid(enemy.n): draw_circle(project(enemy.n.position),5 if int(enemy.get("hunt_id",-1))>=0 else 3,game.hunts.COLOR if int(enemy.get("hunt_id",-1))>=0 else Color("#ef808a"))
	for c in game.caches:
		if is_instance_valid(c): diamond(project(c.position),Color("#acd3a5"),3)
	for shard in game.shards:
		if is_instance_valid(shard): diamond(project(shard.position),Color("#f3cf85"),5)
	diamond(project(game.guide.position),Color("#f3cf85"),4)
	diamond(project(game.gate.position),Color("#6de4e9"),5)
	if is_instance_valid(game.waystone): diamond(project(game.waystone.position),game.WaystoneArt.COLOR,5)
	if is_instance_valid(game.delve.entrance):
		var pt:=project(game.delve.ENTRY)
		draw_circle(pt,8,Color("#152336"))
		text(pt+Vector2(-4,4),"D",12,game.delve.COLOR)
	if game.contracts.escort_started:
		var goal:=project(game.contracts.ESCORT_WAYPOINTS[-1])
		draw_arc(goal,8,0,TAU,24,Color("#94e1b4"),2,true)
	for p in game.contracts.map_positions():
		var pt:=project(p)
		var ready:bool=game.contracts.status()=="ready"
		draw_circle(pt,8,Color("#152336"))
		var mark:=Rect2(pt-Vector2(5,5),Vector2(10,10))
		if ready:
			draw_rect(mark,game.FieldContracts.TURN_IN_COLOR)
			text(pt+Vector2(-3,4),"?",12,Color("#152336"))
		else: draw_rect(mark,C_QUEST,false,2)
	if game.hunts.available() and is_instance_valid(game.hunts.giver):
		var hunt_pt:=project(game.hunts.giver.position)
		draw_circle(hunt_pt,7,Color("#152336"))
		text(hunt_pt+Vector2(-4,4),"?" if game.hunts.status()=="ready" else "H",12,game.GOLD if game.hunts.status()=="ready" else game.hunts.COLOR)
	if is_instance_valid(game.restoration.steward):
		var rest_pt:=project(game.restoration.PLAZA_POS)
		draw_circle(rest_pt,8,Color("#152336"))
		text(rest_pt+Vector2(-4,4),"?" if game.restoration.status()=="ready" else "R",12,game.GOLD if game.restoration.status()=="ready" else game.restoration.COLOR)
		for site in game.restoration.sites: diamond(project(site.n.position),game.restoration.COLOR,5)
	var you:=project(game.hero.position)
	var fw:=Vector2(-sin(game.camera_yaw),-cos(game.camera_yaw))
	var right:=Vector2(-fw.y,fw.x)
	draw_colored_polygon(PackedVector2Array([you+fw*9,you-fw*5+right*5,you-fw*5-right*5]),Color.WHITE)
	text(Vector2(13,r.end.y+16),"◇ Memory     ● Foe     ◇ Waystone",11)
	text(Vector2(13,r.end.y+33),"□ Quest     ? Turn-in     ▲ You",11)
	text(Vector2(13,r.end.y+50),"H Hunts   D Vault   R Restoration",11,game.hunts.COLOR)
	var aim:String=game.contracts.target_caption()
	var distance:String=game.contracts.target_distance()
	var aim_color:Color=game.FieldContracts.TURN_IN_COLOR if game.contracts.status()=="ready" else C_QUEST
	if game.hunts.status() in ["active","ready"] and not game.contracts.status() in ["active","ready"]:
		aim=game.hunts.summary()
		distance=game.hunts.distance()
		aim_color=game.hunts.COLOR
	if game.restoration.status() in ["active","ready"] and not game.contracts.status() in ["active","ready"] and not game.hunts.status() in ["active","ready"]:
		aim=game.restoration.summary()
		distance=game.restoration.distance()
		aim_color=game.GOLD if game.restoration.status()=="ready" else game.restoration.COLOR
	if not aim.is_empty():
		text(Vector2(13,r.end.y+69),aim,12,aim_color)
		text(Vector2(13,r.end.y+85),distance,12,C_TEXT)


func draw_vault():
	var r:=map_rect()
	draw_rect(Rect2(Vector2.ZERO,size),Color("#152336"))
	text(Vector2(13,21),"ECHO VAULT",14,Color("#edcb92"))
	text(Vector2(size.x-25,21),"N ↑",12,C_TEXT)
	draw_rect(r,Color("#35505a"))
	var south:=project(Vector3(0,0,game.SAFE_EDGE)).y
	draw_rect(Rect2(Vector2(r.position.x,south),Vector2(r.size.x,r.end.y-south)),Color("#37534a"))
	for i in range(2):
		var z:float=game.delve.DOORS[i]
		draw_line(project(Vector3(-15,0,z)),project(Vector3(-2.65,0,z)),C_BOUND,5)
		draw_line(project(Vector3(2.65,0,z)),project(Vector3(15,0,z)),C_BOUND,5)
		if game.delve.doors[i].visible: draw_line(project(Vector3(-2.65,0,z)),project(Vector3(2.65,0,z)),game.GOLD,5)
	for e in game.enemies: draw_circle(project(e.n.position),5 if e.profile.id=="vault" else 3,Color("#ef808a"))
	for i in range(2):
		diamond(project(game.delve.PYLONS[i]),game.delve.COLOR if not game.delve.lit[i] else Color("#6b8490"),5)
	diamond(project(game.delve.EXIT),game.delve.COLOR,6)
	diamond(project(game.delve.CHEST),game.GOLD if game.delve.stage==3 else Color("#6b8490"),6)
	if game.delve.stage==3: text(project(game.delve.CHEST)+Vector2(10,5),"?",16,game.GOLD)
	var you:=project(game.hero.position)
	var fw:=Vector2(-sin(game.camera_yaw),-cos(game.camera_yaw))
	var right:=Vector2(-fw.y,fw.x)
	draw_colored_polygon(PackedVector2Array([you+fw*9,you-fw*5+right*5,you-fw*5-right*5]),Color.WHITE)
	draw_rect(r,C_BOUND,false,1)
	text(Vector2(13,r.end.y+22),"◆ Exit     ● Foe     ◇ Relay",12)
	text(Vector2(13,r.end.y+43),"? Cache     ▲ You",12)
	text(Vector2(13,r.end.y+68),game.delve.chamber(),14,game.delve.COLOR)
