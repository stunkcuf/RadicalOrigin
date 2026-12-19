extends RefCounted
## Personal view of the accepted realm snapshots. Nothing in this panel writes
## to the ledger. The forge and all pickup interactions still go through E.
const Sim=preload("res://trial_sim.gd")
const Gear=Sim.Gear
const Release=preload("res://release_info.gd")
const SIZE=Vector2(800,600)
const BREW=Rect2(320,498,220,36)
const DRINK=Rect2(558,498,214,36)
const TRACK=Rect2(320,548,208,34)
const FORGE=Rect2(558,548,214,34)
const INK=Color("#0e1d2a")
const EDGE=Color("#395461")
var view:SubViewport
var model:Node3D
var appearance:=[]
var selected:=""

static func stack(items:Array,id:String,title:String,n:int,color:Color,info:String,route:="",relic:=0):
	if n>0: items.append({"id":id,"title":title,"n":n,"color":color,"info":info,"route":route,"relic":relic})

static func stacks(me:Dictionary,book:Array,trail:=false,supplies:Array=[])->Array:
	var items:=[]
	stack(items,"ore","Lumenstone",me.ore,Color("#7be8e0"),"Gather three crystals. Forge a Conduit Seal at Renn’s workshop or a trail forge." if trail else "Gather three crystals. Press E at Renn’s workshop to shape them into a Conduit Seal.","commission")
	stack(items,"seal","Conduit Seal",me.seal,Color("#f6c77a"),"Deliver to Steward Ilyra or any trail keeper for Aether and a Ward upgrade." if trail else "Take the finished seal back to Steward Ilyra. Press E to deliver it for Aether.","commission")
	var memories:=0
	for i in range(mini(7,book.size())):
		if not (int(book[i])&Sim.Story.CLAIM): memories+=Sim.Story.count(int(book[i])&7)
	stack(items,"memory","Memory fragment",memories,Color("#c1bbff"),"Recover three fragments in each region. Defeat its guardians and return to the guide for your reward.","story")
	stack(items,"flower","Sunweave",Sim.Dial.count(me.glass),Color("#f5bc66"),"Find two blooms and remember the river at the sundial. Renn can fit Riverstride soles.","river")
	stack(items,"aether","Aether",me.aether,Color("#7cd1ff"),"Spend at Renn’s workshop. A forged relic stays yours even after you swap it out.","return")
	if me.glass&Sim.Dial.BOOTS:
		stack(items,"boots","Riverstride",1,Color("#9ae4cf"),"Fitted to your boots. Move 35% faster in the wilderness. Your relic slot stays free.")
	if me.atlas==Sim.Atlas.COMPLETE:
		stack(items,"compass","Wayfinder Compass",1,Color("#c3df99"),"The cartographer’s reward for charting all three echoes. You carry it on your travels.")
	for i in range(1,4):
		if Gear.owns(me.relics,i):
			var item:Dictionary=Gear.ITEMS[i]
			stack(items,"relic"+str(i),item.name,1,item.color,item.effect+(". Equipped." if me.relic==i else ". Stowed.")+" Swap for free at Renn’s workshop.","return",i)
	if Sim.Supplies.valid(supplies):
		for i in range(3):
			stack(items,["dawnleaf","sunresin","tonic"][i],Sim.Supplies.NAMES[i],supplies[i],Sim.Supplies.COLORS[i],["A wild healing herb. Gather freely, even without a commission.","Harvest amber resin from wild plants or personal forest-creature salvage. Brew at a forge.","Restores up to 65 HP. Press 5 when injured; shares recovery cooldown."][i])
	return items

# Render the same race, class and relic as the world avatar, once per change.
func prepare(h,me:Dictionary):
	var key:=[me.people,me.style,me.relic,me.glass&Sim.Dial.BOOTS,me.atlas==Sim.Atlas.COMPLETE]
	if key==appearance and is_instance_valid(view): return
	appearance=key
	if is_instance_valid(view): view.queue_free()
	view=SubViewport.new()
	view.size=Vector2i(480,500)
	view.own_world_3d=true
	view.transparent_bg=true
	view.render_target_update_mode=SubViewport.UPDATE_ONCE
	h.add_child(view)
	var cam:=Camera3D.new()
	view.add_child(cam)
	cam.position=Vector3(0,1.56,4.8)
	cam.look_at(Vector3(0,1.35,0))
	cam.fov=37.
	var env:=Environment.new()
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("#cbdffc")
	env.ambient_light_energy=.60
	cam.environment=env
	var sun:=DirectionalLight3D.new()
	view.add_child(sun)
	sun.rotation_degrees=Vector3(-32,-30,0)
	sun.light_energy=.89
	var g=h.trial.g
	var hero:Node3D=g.FactionArt.create(g,Vector3.ZERO,me.people,Sim.STYLES[me.style])
	hero.reparent(view,false)
	model=hero
	hero.rotation.y=2.68
	h.trial.GearArt.equip(g,hero,me.relic)
	if key[3]: h.trial.Outpost.DialArt.stride(g,hero,0.,false)
	if key[4]: h.trial.AtlasArt.compass(g,hero)

static func zoom(size:Vector2)->float:
	return minf(1.,minf((size.x-16)/SIZE.x,(size.y-16)/SIZE.y))

static func tile(i:int)->Rect2:
	return Rect2(Vector2(320+76*(i%6),81+76*floori(i/6.)),Vector2(70,70))

func pick(items:Array)->Dictionary:
	for item in items:
		if item.id==selected: return item
	return {} if items.is_empty() else items[0]

func rotate_model(size:Vector2,event:InputEventMouseMotion):
	if not is_instance_valid(model) or not (event.button_mask&MOUSE_BUTTON_MASK_LEFT): return
	var p:Vector2=(event.position-size*.5)/zoom(size)+SIZE*.5
	if Rect2(0,68,295,270).has_point(p):
		model.rotation.y+=event.relative.x*.018
		view.render_target_update_mode=SubViewport.UPDATE_ONCE

func click(h,at:Vector2,me:Dictionary):
	var p:Vector2=(at-h.size*.5)/zoom(h.size)+SIZE*.5
	var items:=stacks(me,h.trial.frame.get("story",[]),h.trial.field_mask>=0,h.trial.supplies)
	for i in range(items.size()):
		if tile(i).has_point(p): selected=items[i].id
	if BREW.has_point(p): h.trial.try_brew()
	if DRINK.has_point(p): h.trial.try_tonic()
	if FORGE.has_point(p): h.trial.inventory_open=false
	var route:String=pick(items).get("route","")
	if TRACK.has_point(p) and not route.is_empty():
		h.trial.meeting.clear()
		h.trial.route_mode=route
		h.trial.armory_open=false

func icon(h,p:Vector2,it:Dictionary):
	var c:Color=it.color
	if it.relic:
		h.relic_icon(p,it.relic,c)
		return
	match it.id:
		"dawnleaf":
			h.draw_line(p+Vector2(-8,18),p+Vector2(10,-18),c,3,true)
			for i in range(3):
				var a:=p+Vector2(i*5-5,9-i*10)
				h.draw_colored_polygon([a,a+Vector2(-16,-4),a+Vector2(-14,-11),a+Vector2(-4,-7)],c)
				h.draw_colored_polygon([a,a+Vector2(18,-5),a+Vector2(13,-13),a+Vector2(4,-8)],c.lightened(.2))
		"sunresin":
			h.draw_colored_polygon([p+Vector2(-15,13),p+Vector2(-18,-3),p+Vector2(0,-20),p+Vector2(16,-8),p+Vector2(13,14)],c.darkened(.2))
			h.draw_colored_polygon([p+Vector2(-18,-3),p+Vector2(0,-20),p+Vector2(5,1),p+Vector2(-4,12)],c)
			h.draw_line(p+Vector2(0,-20),p+Vector2(5,1),c.lightened(.5),2,true)
		"tonic":
			h.draw_rect(Rect2(p+Vector2(-7,-21),Vector2(14,7)),Color("#d4b481"))
			h.draw_colored_polygon([p+Vector2(-5,-14),p+Vector2(5,-14),p+Vector2(5,-5),p+Vector2(15,3),p+Vector2(12,19),p+Vector2(-12,19),p+Vector2(-15,3),p+Vector2(-5,-5)],c.darkened(.45))
			h.draw_rect(Rect2(p+Vector2(-9,3),Vector2(18,12)),c)
			h.draw_line(p+Vector2(-8,1),p+Vector2(-9,10),Color.WHITE,2,true)
		"seal","compass":
			h.draw_circle(p,18,c,false,3,true)
			h.draw_circle(p,13,c.darkened(.4),false,1.5,true)
			for i in range(4):
				var v:=Vector2.RIGHT.rotated(i*PI*.5)
				h.draw_line(p+v*15,p+v*22,c,2,true)
			h.draw_colored_polygon([p+Vector2(6,-13),p+Vector2(4,2),p+Vector2(-6,13),p+Vector2(-4,-2)],c)
			if it.id=="seal": h.draw_circle(p,8,c)
		"flower":
			for i in range(6):
				var v:=Vector2.UP.rotated(i*PI/3.)
				h.draw_colored_polygon([p,p+v.rotated(.5)*12,p+v*22,p+v.rotated(-.5)*12],c if i%2 else c.lightened(.4))
			h.draw_circle(p,6,c.darkened(.42))
		"boots":
			h.draw_colored_polygon([p+Vector2(-12,-17),p+Vector2(4,-17),p+Vector2(4,3),p+Vector2(17,10),p+Vector2(17,14),p+Vector2(-12,14)],c)
			h.draw_line(p+Vector2(-12,-9),p+Vector2(4,-9),INK,3)
		_:
			if it.id=="memory": h.draw_circle(p,19,c,false,1.5,true)
			for j in ([1,-1,0] if it.id=="ore" else [0]):
				var a:Vector2=p+Vector2(11*j,abs(j)*6)
				var v:Vector2=Vector2.UP.rotated(.39*j)*(19-abs(j)*6)
				var w:=v.orthogonal()*.54
				h.draw_colored_polygon([a-v,a-w,a+v],c.darkened(.28))
				h.draw_colored_polygon([a-v,a+w,a+v],c)
				h.draw_colored_polygon([a,a+w,a+v],c.lightened(.55))
			if it.id=="aether": h.draw_arc(p,19,-.9,2.1,24,c,2,true)

func draw(h,me:Dictionary):
	var scale_:float=zoom(h.size)
	h.draw_rect(Rect2(Vector2.ZERO,h.size),Color(0,0,0,.44))
	h.draw_set_transform((h.size-SIZE*scale_)*.5,0,Vector2.ONE*scale_)
	h.draw_rect(Rect2(Vector2.ZERO,SIZE),Color("#132635"))
	h.draw_rect(Rect2(Vector2.ZERO,SIZE),EDGE,false,2)
	h.draw_rect(Rect2(0,0,294,600),INK)
	h.center(Vector2(147,42),me.name,23,h.GOLD)
	h.center(Vector2(147,67),h.trial.g.FactionArt.NAMES[me.people]+"   •   "+Sim.STYLES[me.style],15,h.CYAN)
	for r in [105,96]: h.draw_circle(Vector2(147,204),r,EDGE,false,1,true)
	if is_instance_valid(view): h.draw_texture_rect(view.get_texture(),Rect2(27,78,240,250),false)
	h.center(Vector2(147,349),"%d / %d HP    •    +%d%% damage"%[me.hp,me.max_hp,Sim.sigil_bonus(me.expeditions)+Gear.damage(me.relic)],14)
	h.bar(Rect2(26,363,242,5),me.hp,me.max_hp,h.RED)
	h.text(Vector2(26,404),"Relic",14,h.DIM)
	h.text(Vector2(88,404),Gear.ITEMS[me.relic].name if me.relic else "None fitted",15,h.GOLD if me.relic else h.DIM)
	h.text(Vector2(26,435),"Boots",14,h.DIM)
	h.text(Vector2(88,435),"Riverstride" if me.glass&Sim.Dial.BOOTS else "No upgrade",15,h.CYAN if me.glass&Sim.Dial.BOOTS else h.DIM)
	h.center(Vector2(147,459),Release.status(h.trial.realm_build),12,h.CYAN if h.trial.realm_build==Release.BUILD else h.GOLD)
	h.center(Vector2(147,477),Release.services(h.trial.field_mask>=0,is_instance_valid(h.trial.local_root)),11,h.DIM)
	h.text(Vector2(320,46),"Inventory",25,h.GOLD)
	h.text(Vector2(638,44),"I  /  Esc    Close",15,h.DIM)
	var items:=stacks(me,h.trial.frame.get("story",[]),h.trial.field_mask>=0,h.trial.supplies)
	var focus:=pick(items)
	for i in range(18):
		var r:=tile(i)
		var on:bool=i<items.size() and items[i].id==focus.id
		h.draw_rect(r,Color("#2b4653") if on else INK)
		h.draw_rect(r,h.GOLD if on else EDGE,false,2 if on else 1)
		if i>=items.size(): continue
		icon(h,r.get_center()-Vector2(0,5),items[i])
		var count:=str(items[i].n)
		h.text(r.end-Vector2(7+h.font.get_string_size(count,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x,6),count,13)
	h.text(Vector2(320,329),focus.get("title","Your bag is empty"),20,focus.get("color",h.CYAN))
	h.passage(Vector2(320,357),focus.get("info","Look for glowing objects as you explore. Move close and press E to collect them."),448,h.DIM)
	if Sim.Supplies.valid(h.trial.supplies):
		var stock:Array=h.trial.supplies
		h.text(Vector2(320,440),"Field alchemy",19,h.GOLD)
		h.text(Vector2(320,465),"2 Dawnleaf + 1 Sunresin → Wayfarer tonic",14,h.CYAN)
		h.text(Vector2(320,485),"Owned: %d / %d herbs    %d / %d resin    •    %d tonics"%[stock[0],2,stock[1],1,stock[2]],14,h.DIM)
		h.armory_button(BREW,"Brew tonic" if h.trial.can_use_armory() else "Brew at a forge",h.trial.can_use_armory() and Sim.Supplies.can_brew(stock))
		h.armory_button(DRINK,"Use tonic  [5]",stock[2]>0 and me.hp<me.max_hp and me.heal<=0)
	else:
		h.text(Vector2(320,464),"Field alchemy requires compatible realm.",14,h.DIM)
	if not focus.get("route","").is_empty(): h.armory_button(TRACK,"Track on map",true)
	h.armory_button(FORGE,"Tab    Relic forge",true)
	h.text(Vector2(26,547),"Drag hero to rotate.",13,h.DIM)
	h.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
