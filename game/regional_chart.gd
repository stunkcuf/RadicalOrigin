extends RefCounted
## Intermediate map scale. Survey packets remain the sole authority for
## visibility. Never infer that an individual landmark was visited from a
## coarse continent cell. Nearby landmarks are visual points of interest.
const Sim=preload("res://trial_sim.gd")
const Survey=preload("res://realm_survey.gd")
const Relief=preload("res://reach_art.gd")
const Sites=preload("res://wilderness_landmarks.gd")
const Trails=preload("res://wilderness_paths.gd")
const HALF=Vector2(1200,900)
const W=180
const H=135
const FOG=Color("#1c2a3c")
const AMBER=Color("#efcb90")
const MINT=Color("#81ded8")
var previous:Dictionary={}
var texture:ImageTexture
var labels:Array[Rect2]=[]

static func centre(p:Vector3)->Vector3:
	return Vector3(clampf(roundf(p.x/200.)*200.,Sim.Land.Wild.WEST+HALF.x,Sim.Land.Wild.EAST-HALF.x),0,clampf(roundf(p.z/200.)*200.,Sim.Land.Wild.NORTH+HALF.y,Sim.Land.Wild.SOUTH-HALF.y))

static func within(p:Vector3)->bool:
	return is_finite(p.x) and is_finite(p.z) and p.x>=Sim.Land.Wild.WEST+.6 and p.x<=Sim.Land.Wild.EAST-.6 and p.z>=Sim.Land.Wild.NORTH+.6 and p.z<=Sim.Land.Wild.SOUTH-.6

static func known(s:Dictionary,p:Vector3)->bool:
	if not within(p): return false
	if Sim.Land.Wild.edge(p)<=0: return Survey.known(s.get("chart",PackedInt32Array()),p)
	return Survey.seen(s.get("broad",PackedInt32Array()),Survey.outer_cell(p))

static func point(rect:Rect2,focus:Vector3,at:Vector2)->Variant:
	if not rect.has_point(at): return null
	var uv:Vector2=(at-rect.position)/rect.size
	var p:=focus+Vector3((uv.x-.5)*HALF.x*2.,0,(uv.y-.5)*HALF.y*2.)
	return p if within(p) else null

static func project(rect:Rect2,focus:Vector3,p:Vector3)->Vector2:
	var delta:=p-focus
	return rect.position+Vector2(.5+delta.x/(2.*HALF.x),.5+delta.z/(2.*HALF.y))*rect.size

static func pin(s:Dictionary,rect:Rect2,focus:Vector3,at:Vector2)->Variant:
	var p:Variant=point(rect,focus,at)
	if p==null or not known(s,p): return null
	return p

static func terrain(p:Vector3,modern:=true)->Color:
	var h:=Relief.height_at(p,modern)
	var world=Sim.Land.Wild
	var col:=world.paint(p,h,world.province(p),modern) if world.edge(p)>0 else Color("#749563") if h>-.24 else Color("#347d9c")
	var shade:=clampf(.86+(h-Relief.height_at(p+Vector3(-20,0,-20),modern))*.017,.55,1.12)
	if h>0 and fposmod(h,12.)<1.6: shade*=.79
	return col*shade

# Draw only surveyed pixels. This is a cartographic road width,
# not an exact path to any resource, and may never color opaque fog.
static func road_pixel(p:Vector3,modern:=true)->bool:
	return Trails.nearest(p,21.,modern)<11.

func map_texture(focus:Vector3,s:Dictionary,observer:=Vector3.INF,modern:=true)->ImageTexture:
	if observer==Vector3.INF: observer=focus
	observer=Vector3(roundf(observer.x/40.)*40.,0,roundf(observer.z/40.)*40.)
	var key:={"modern":modern,"focus":focus,"observer":observer,"chart":s.get("chart",PackedInt32Array()),"broad":s.get("broad",PackedInt32Array())}
	if texture and previous==key: return texture
	var img:=Image.create_empty(W,H,false,Image.FORMAT_RGB8)
	var noise:=FastNoiseLite.new()
	noise.seed=1731
	noise.frequency=.047
	for y in range(H):
		for x in range(W):
			var p:=focus+Vector3(((x+.5)/W-.5)*HALF.x*2,0,((y+.5)/H-.5)*HALF.y*2)
			var mist:=FOG.lightened(.08+.058*noise.get_noise_2d(x,y))
			var col:=mist
			if known(s,p):
				col=terrain(p,modern)
				if road_pixel(p,modern): col=col.lerp(Color("#d2b68b"),.82)
				# Large continent cells grant a rough survey, not fine visibility.
				if Sim.Land.Wild.edge(p)>0:
					col=col.lerp(mist,.58*smoothstep(180.,410.,p.distance_to(observer)))
			img.set_pixel(x,y,col)
	texture=ImageTexture.create_from_image(img)
	previous=key.duplicate(true)
	return texture

func draw(hud:Control,rect:Rect2,focus:Vector3,s:Dictionary,me:Dictionary,route:Dictionary,buddy:int,modern:=true):
	labels.clear()
	labels.append(Rect2(rect.position,Vector2(48,25)))
	labels.append(Rect2(rect.position+Vector2(4,rect.size.y-36),Vector2(20+rect.size.x*500./(2.*HALF.x),36)))
	hud.draw_texture_rect(map_texture(focus,s,me.p,modern),rect,false)
	for i in range(Sim.Land.SITES.size()):
		if not (s.get("towns",0)&(1<<i)): continue
		var at:=project(rect,focus,Sim.Land.SITES[i])
		if rect.grow(-8).has_point(at):
			hud.draw_circle(at,5,AMBER)
			caption(hud,rect,at,Sim.Land.NAMES[i],AMBER)
	if known(s,Vector3.ZERO):
		var home:=project(rect,focus,Vector3.ZERO)
		if rect.grow(-8).has_point(home):
			hud.draw_circle(home,4,AMBER)
			caption(hud,rect,home,"Waystation",AMBER)
	for i in range(Sites.POINTS.size()):
		var p:Vector3=Sites.POINTS[i]
		if not known(s,p) or me.p.distance_to(p)>Sites.RANGE: continue
		var at:=project(rect,focus,p)
		if rect.grow(-8).has_point(at):
			hud.draw_arc(at,5,0,TAU,20,Sites.TINTS[i],2,true)
			caption(hud,rect,at,Sites.NAMES[i],Sites.TINTS[i])
	# Crossing symbols summarize explored routes; they don't reveal a remote
	# landmark or supply through personal fog.
	var bridges=Sim.Land.Wild.Bridge
	for i in range(bridges.NAMES.size() if modern else 1):
		var p:Vector3=bridges.centre(i)
		if not known(s,p) or me.p.distance_to(p)>220.:continue
		var at:=project(rect,focus,p)
		if rect.grow(-8).has_point(at):
			hud.draw_line(at+Vector2(-5,-4),at+Vector2(5,-4),AMBER,2.,true)
			hud.draw_line(at+Vector2(-5,4),at+Vector2(5,4),AMBER,2.,true)
			hud.draw_line(at+Vector2(-3,-4),at+Vector2(-3,4),AMBER,2.,true)
			hud.draw_line(at+Vector2(3,-4),at+Vector2(3,4),AMBER,2.,true)
			caption(hud,rect,at,bridges.NAMES[i],AMBER)
	if s.get("camp_services",false):
		for i in range(Sim.Camps.POINTS.size()):
			var p:Vector3=Sim.Camps.POINTS[i]
			if not known(s,p) or me.p.distance_to(p)>Sim.Camps.RANGE: continue
			var at:=project(rect,focus,p)
			if rect.grow(-8).has_point(at):
				hud.draw_circle(at,4,Sim.Camps.COLOR)
				caption(hud,rect,at,Sim.Camps.NAMES[i],Sim.Camps.COLOR)
	if s.get("field_mask",-1)>=0:
		for i in range(Sim.FieldJobs.COUNT):
			var point:=Sim.FieldJobs.point(i)
			if not known(s,point) or me.p.distance_to(point)>Sim.Camps.RANGE: continue
			var at:=project(rect,focus,point)
			if rect.grow(-8).has_point(at): hud.draw_circle(at,3,Sim.FieldJobs.COLOR if not (s.field_mask&(1<<i)) else Color("#59666c"))
	for e in s.foes.values():
		if not known(s,e.p) or me.p.distance_to(e.p)>40.: continue
		var at:=project(rect,focus,e.p)
		if rect.grow(-8).has_point(at):
			hud.draw_circle(at,4,Color("#e77d74"))
	var goal:Variant=route.get("p")
	if goal is Vector3 and (not route.get("trail",false)) and (not route.get("approximate",false) or me.p.distance_to(goal)<=12.):
		var at:=project(rect,focus,goal)
		if rect.grow(-8).has_point(at) and known(s,goal): hud.draw_arc(at,9,0,TAU,24,AMBER,2,true)
	for actor in s.players.values():
		if actor.id!=me.id and not known(s,actor.p): continue
		var at:=project(rect,focus,actor.p)
		if not rect.grow(-6).has_point(at): continue
		hud.draw_circle(at,5 if actor.id==me.id else 4,Color.WHITE if actor.id==me.id else MINT)
		if actor.id==buddy: hud.draw_arc(at,9,0,TAU,24,MINT,2,true)
	# One scale mark, north at the top.
	var left:=rect.position+Vector2(12,rect.size.y-17)
	var right:=left+Vector2(rect.size.x*500./(2.*HALF.x),0)
	hud.draw_line(left,right,Color.WHITE,2.)
	hud.text(left-Vector2(0,7),"500 m",11,Color.WHITE)
	hud.text(rect.position+Vector2(10,19),"N ↑",12,Color.WHITE)

# Keep markers when the label area is crowded. A caption is optional;
# fog and the actor positions are never changed to make space for text.
static func label_place(rect:Rect2,at:Vector2,w:float,used:Array[Rect2])->Rect2:
	if w+4.>rect.size.x or rect.size.y<20.: return Rect2()
	for offset in [Vector2(-w*.5,-23),Vector2(-w*.5,9),Vector2(10,-8),Vector2(-w-10,-8),Vector2(-w*.5,-43),Vector2(-w*.5,29)]:
		var pos:=at+Vector2(offset)
		pos=Vector2(clampf(pos.x,rect.position.x+2,rect.end.x-w-2),clampf(pos.y,rect.position.y+2,rect.end.y-18))
		var candidate:=Rect2(pos,Vector2(w,16))
		var free:=not candidate.grow(2).has_point(at)
		for prior in used:
			if candidate.grow(2).intersects(prior): free=false; break
		if free: return candidate
	return Rect2()

func caption(hud:Control,rect:Rect2,at:Vector2,words:String,color:Color):
	var w:float=hud.font.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,11).x+8
	var area:=label_place(rect,at,w,labels)
	if not area.has_area(): return
	labels.append(area)
	var anchor:=at.clamp(area.position,area.end)
	hud.draw_line(at,anchor,Color(color,.72),1.,true)
	hud.draw_rect(area,Color("#132331e8"))
	hud.text(area.position+Vector2(4,12),words,11,color)
