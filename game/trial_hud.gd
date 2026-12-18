extends Control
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
func slot_rect(i:int)->Rect2:
	return Rect2(size.x*.5-180+i*90,size.y-83,82,64)
func hot_slot(p:Vector2)->int:
	for i in range(4):
		if slot_rect(i).has_point(p): return i+1
	return 0
func _draw():
	if not is_instance_valid(trial): return
	var s:Dictionary=trial.frame
	var who:int=trial.local_id()
	var phase:String=s.get("phase","connecting")
	panel(Rect2(size.x*.5-190,16,380,68))
	center(Vector2(size.x*.5,37),"CONVERGENCE TRIAL",17,GOLD)
	var subtitle:="Waiting for the host • E starts" if phase=="lobby" else "Wave %d / 3  •  %d foes"%[s.get("wave",0),s.get("foes",{}).size()] if phase=="wave" else "Regroup • next wave in %.1fs"%s.get("countdown",0) if phase=="intermission" else "✓  TRIAL CLEARED" if phase=="victory" else "Party defeated • host E to retry" if phase=="defeat" else "Connecting to host…"
	center(Vector2(size.x*.5,61),subtitle,15,CYAN if phase!="defeat" else RED)
	var roster:Dictionary=s.get("players",{})
	panel(Rect2(18,18,252,maxi(76,42+roster.size()*51)))
	text(Vector2(30,39),"PARTY  %d / 4"%roster.size(),15,CYAN)
	var y:=60.0
	for id in roster:
		var p:Dictionary=roster[id]
		var clr:=GOLD if id==who else COLOR_SAFE()
		text(Vector2(30,y),p.name+(" (you)" if id==who else ""),15,clr)
		text(Vector2(30,y+17),"%s • %s"%[trial.Sim.STYLES[p.style],"DOWN" if p.hp<=0 else "%d / %d"%[int(p.hp),int(p.max_hp)]],12,RED if p.hp<=0 else DIM)
		bar(Rect2(30,y+22,224,7),p.hp,p.max_hp,RED if p.hp<=0 else CYAN)
		y+=51
	panel(Rect2(size.x-222,18,204,94 if trial.hosting else 74))
	text(Vector2(size.x-210,38),"PRIVATE TRIAL",14,GOLD)
	text(Vector2(size.x-210,57),"Hosting" if trial.hosting else "Connected" if trial.joined else "Connecting",13,CYAN)
	text(Vector2(size.x-210,76),"Esc  Leave session",13,DIM)
	if trial.hosting: text(Vector2(size.x-210,94),"%s:%d"%[trial.host_addr,trial.host_port],13,CYAN)
	if roster.has(who):
		var me:Dictionary=roster[who]
		var names:Array=["Strike",["Earthshatter","Astral surge","Nightfall","Sanctuary"][me.style],"Recovery","Dodge"]
		var cds:Array=[me.basic,me.power,me.heal,me.dodge]
		for i in range(4):
			var r:=slot_rect(i)
			panel(r)
			text(r.position+Vector2(8,16),["1","2","3","Shift"][i],12,GOLD)
			center(r.position+Vector2(41,38),names[i],12,CYAN if cds[i]<=.01 else DIM)
			if cds[i]>.01: center(r.position+Vector2(41,55),"%.1f"%cds[i],12,GOLD)
		var prompt:String=trial.prompt()
		if not prompt.is_empty():
			panel(Rect2(size.x*.5-211,size.y-125,422,32))
			center(Vector2(size.x*.5,size.y-104),prompt,14,GOLD)
		center(Vector2(size.x*.5,size.y-7),"WASD move  •  RMB drag orbit  •  1/2 attack  •  3 heal  •  Shift dodge",13,DIM)
	var camera:Camera3D=trial.g.cam
	if not is_instance_valid(camera): return
	for id in s.get("foes",{}):
		var e:Dictionary=s.foes[id]
		if not trial.foe_art.has(id): continue
		var n:Node3D=trial.foe_art[id]
		var pos:Vector3=n.position+Vector3(0,float(e.profile.plate)+.22,0)
		if camera.is_position_behind(pos): continue
		var at:=camera.unproject_position(pos)
		bar(Rect2(at-Vector2(34,3),Vector2(68,7)),e.hp,e.max_hp,RED)
func COLOR_SAFE()->Color: return Color("#a5ebad")
