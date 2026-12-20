extends RefCounted
## Personal view of the accepted realm snapshots. Nothing in this panel writes
## to the ledger. The forge and all pickup interactions still go through E.
const Sim=preload("res://trial_sim.gd")
const Gear=Sim.Gear
const Weapon=Sim.Weapon
const Armor=Sim.Armor
const Armguard=Sim.Armguard
const Choices=Sim.Choices
const Sets=Sim.Loadouts
const Resonance=Sim.Resonance
const Release=preload("res://release_info.gd")
const SIZE=Vector2(1000,640)
const FILTERS=["All items","Materials","Quest items","Equipment"]
const MATERIALS=["dawnleaf","sunresin","tonic"]
const QUEST=["ore","seal","memory","flower"]
const BREW=Rect2(386,547,184,36)
const DRINK=Rect2(580,547,184,36)
const TRACK=Rect2(774,547,198,36)
const PRIMARY=Rect2(386,598,284,30)
const SECONDARY=Rect2(680,598,292,30)
const RELIC_SLOT=Rect2(18,129,65,65)
const BOOTS_SLOT=Rect2(18,235,65,65)
const COMPASS_SLOT=Rect2(274,129,65,65)
const WEAPON_SLOT=Rect2(274,235,65,65)
const CHEST_SLOT=Rect2(18,339,48,40)
const ARMGUARD_SLOT=Rect2(291,339,48,40)
const PREVIEW=Rect2(80,88,202,260)
const SET_TAB=Rect2(848,54,124,23)
const RESONANCE_RELIC=Rect2(386,547,378,36)
const CLOSE=Rect2(936,11,48,32)
const DECORATIONS=Rect2(22,535,314,28)
const INK=Color("#0e1d2a")
const EDGE=Color("#395461")
var view:SubViewport
var model:Node3D
var appearance:=[]
var selected:=""
var category:=0
var set_choice:=1

static func stack(items:Array,id:String,title:String,n:int,color:Color,info:String,route:="",relic:=0):
	if n>0: items.append({"id":id,"title":title,"n":n,"color":color,"info":info,"route":route,"relic":relic})

static func stacks(me:Dictionary,book:Array,trail:=false,supplies:Array=[],realm_build:=0)->Array:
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
			stack(items,"relic"+str(i),item.name,1,item.color,item.effect+(". Equipped." if me.relic==i else ". Stowed.")+" Re-equip for free when the realm permits.","forge",i)
	if Sim.Supplies.valid(supplies):
		var typed:=realm_build>=Sim.Loot.BUILD
		var info:=["A wild healing herb. Gather or recover from dusk hunters; no commission needed." if typed else "A wild healing herb. Gather freely, even without a commission.",
			"Harvest amber resin from wild plants or personal creature salvage. Brew at a forge." if typed else "Harvest wild amber resin. Brew at a forge.",
			"Brew at a forge or recover from elite guardians. Restores up to 65 HP; press 5 when injured." if typed else "Brew at a forge. Restores up to 65 HP; press 5 when injured."]
		for i in range(3):
			stack(items,["dawnleaf","sunresin","tonic"][i],Sim.Supplies.NAMES[i],supplies[i],Sim.Supplies.COLORS[i],info[i])
	return items

# Render the same race, class and relic as the world avatar, once per change.
func prepare(h,me:Dictionary):
	var key:=[me.people,me.style,me.relic,me.glass&Sim.Dial.BOOTS,me.atlas==Sim.Atlas.COMPLETE,me.get("heartwood",0)>0,me.get("tidal",0)>0,h.trial.g.show_earned_badges,Weapon.tier(me) if h.trial.realm_build>=Weapon.BUILD else 0,Armor.current(me) if h.trial.realm_build>=Armor.BUILD else 0,Choices.current(me) if h.trial.realm_build>=Choices.BUILD else 0,Armguard.tier(me) if h.trial.realm_build>=Armguard.BUILD else 0]
	if h.trial.realm_build>=Sets.BUILD: key.append(int(me.get("gear_set",0)))
	if h.trial.realm_build>=Resonance.BUILD: key.append(int(me.get("resonance",0)))
	if key==appearance and is_instance_valid(view): return
	appearance=key
	if is_instance_valid(view):
		# Keep the same render target; dispose only of the old model.
		if is_instance_valid(model): model.free()
		_build_model(h,me,key)
		return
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
	_build_model(h,me,key)

func _build_model(h,me:Dictionary,key:Array):
	var g=h.trial.g
	var hero:Node3D=g.FactionArt.create(g,Vector3.ZERO,me.people,Sim.STYLES[me.style])
	hero.reparent(view,false)
	model=hero
	hero.rotation.y=2.68
	h.trial.GearArt.equip(g,hero,me.relic)
	Weapon.equip(hero,key[8],key[10])
	Armor.equip(hero,key[9])
	Armguard.equip(g,hero,key[11])
	if key.size()>12: Sets.equip(g,hero,key[12])
	if key.size()>13: Resonance.equip(g,hero,key[13])
	if key[3]: h.trial.Outpost.DialArt.stride(g,hero,0.,false)
	if key[4] and key[7]: h.trial.AtlasArt.compass(g,hero)
	if key[5] and key[7]: h.trial.FrontierArt.insignia(g,hero)
	if key[6] and key[7]: h.trial.ReservoirArt.medallion(g,hero)
	view.render_target_update_mode=SubViewport.UPDATE_ONCE

static func zoom(size:Vector2)->float:
	return minf(1.,minf((size.x-16)/SIZE.x,(size.y-16)/SIZE.y))

static func tile(i:int,which:=0)->Rect2:
	if which==3: return Rect2(386+53.4*i,126,50,69)
	return Rect2(Vector2(386+98*(i%6),126+75*floori(i/6.)),Vector2(91,69))

static func filter_rect(i:int)->Rect2:
	return Rect2(386+147*i,80,140,34)

static func weapon_item(me:Dictionary)->Dictionary:
	var rank_:=Weapon.tier(me)
	return {"id":"weapon","title":Weapon.title(me.style,rank_),"n":1,"color":Weapon.COLORS[rank_],"info":"Main hand • Automatically fitted when earned. Increases basic attack damage independently of relics and weapon mastery.","route":Weapon.route(me),"relic":0,"status":"Equipped","style":me.style,"tier":rank_}

static func choice_item(me:Dictionary,item:int)->Dictionary:
	var rank_:=Weapon.tier(me)
	var data:Array=me.get("weapon_choice",Choices.EMPTY)
	var title:String=Weapon.title(me.style,rank_) if item==0 else Choices.NAMES[item]+" "+Weapon.title(me.style,rank_)
	var desc:="Balanced class weapon. No additional damage trade-off." if item==0 else "+12% basic damage, −12% damaging signature." if item==1 else "−12% basic damage, +12% damaging signature."
	return {"id":"weapon" if item==0 else "weapon"+str(item),"title":title,"n":1,"color":Weapon.COLORS[rank_] if item==0 else Choices.COLORS[item],"info":desc+" Retains the earned tier, reach, cooldowns and healing.","route":Weapon.route(me) if item==0 else "forge","relic":0,"choice":item,"style":me.style,"tier":rank_,"status":"Equipped" if data[1]==item else "Owned" if Choices.owns(data[0],item) else "Unowned"}

static func choice_offer(me:Dictionary,stock:Array,item:int,near:bool,swap:bool)->Dictionary:
	if not me.has("weapon_choice"): return {"label":"Waiting for realm","enabled":false,"detail":"Syncing your main hand."}
	if Choices.current(me)==item: return {"label":"Equipped","enabled":false,"detail":"Your selected class weapon."}
	if Choices.owns(me.weapon_choice[0],item): return {"label":"Equip weapon","enabled":swap,"detail":"Owned permanently. No materials spent when safe."}
	if Weapon.tier(me)<1: return {"label":"Earn Wayfarer first","enabled":false,"detail":"Complete two commissions before forging weapon variations."}
	return {"label":"Forge & equip" if near else "Visit a forge","enabled":near and swap and Choices.can_craft(me,stock,item),"detail":"Requires %d Aether + %d Sunresin; owned weapons can be swapped for free."%[Choices.COST[item],Choices.RESIN[item]]}

static func armor_item(me:Dictionary,item:int)->Dictionary:
	var a:Array=me.get("armor",Armor.EMPTY)
	var data:Dictionary=Armor.ITEMS[item]
	return {"id":"armor"+str(item),"title":data.name,"n":1,"color":data.color,"info":"Chest • "+data.effect+". Crafted once, kept when stowed or swapped.","route":"forge","relic":0,"chest":item,"status":"Equipped" if a[1]==item else "Owned" if Armor.owns(a[0],item) else "Unowned"}

static func armor_offer(me:Dictionary,stock:Array,item:int,near:bool,swap:bool)->Dictionary:
	if not me.has("armor"): return {"label":"Waiting for realm","enabled":false,"detail":"Syncing your chest equipment."}
	if Armor.current(me)==item: return {"label":"Equipped","enabled":false,"detail":"Stow this chest piece or select another. Your relic and weapon stay fitted."}
	if Armor.owns(me.armor[0],item): return {"label":"Equip chest","enabled":swap,"detail":"Owned permanently. No materials spent; change when safe."}
	var data:Dictionary=Armor.ITEMS[item]
	return {"label":"Forge & equip" if near else "Visit a forge","enabled":near and swap and Armor.affordable(me,stock,item),"detail":"Requires %d Aether + %d Sunresin. Gather amber resin in the wild or from personal loot."%[data.cost,data.resin]}

static func armguard_item(me:Dictionary)->Dictionary:
	var rank_:=Armguard.tier(me)
	return {"id":"armguard","title":Armguard.NAMES[rank_] if rank_>0 else "Ashglass Bracer","n":1,"color":Armguard.COLORS[rank_],"info":"Armguard • Earned through expedition victories; automatically fitted. Extends Shift dodge protection, not travel distance or cooldown.","route":Armguard.route(me),"relic":0,"status":"Equipped" if rank_>0 else "Unowned"}

static func equipment(me:Dictionary,realm_build:=0)->Array:
	# A catalog is not an ownership list. Only existing durable relics,
	# fitted boots and the earned compass are projected here.
	var items:=[]
	for item in range(1,4):
		var data:Dictionary=Gear.ITEMS[item]
		var status:="Equipped" if me.relic==item else "Owned" if Gear.owns(me.relics,item) else "Unowned"
		items.append({"id":"relic"+str(item),"title":data.name,"n":1,"color":data.color,"info":data.source,"route":"forge","relic":item,"status":status})
	var fitted:bool=(me.glass&Sim.Dial.BOOTS)!=0
	items.append({"id":"boots","title":"Riverstride","n":1,"color":Color("#9ae4cf"),"info":"+35% wilderness movement speed and less river drift.","route":"river","relic":0,"status":"Equipped" if fitted else "Unowned"})
	if me.atlas==Sim.Atlas.COMPLETE:
		items.append({"id":"compass","title":"Wayfinder Compass","n":1,"color":Color("#c3df99"),"info":"The cartographer’s reward for charting all three echoes. You carry it on your travels.","route":"","relic":0,"status":"Equipped"})
	if realm_build>=Choices.BUILD:
		for item in [0,1,2]: items.append(choice_item(me,item))
	elif realm_build>=Weapon.BUILD: items.append(weapon_item(me))
	if realm_build>=Armor.BUILD:
		for item in [1,2]: items.append(armor_item(me,item))
	if realm_build>=Armguard.BUILD: items.append(armguard_item(me))
	return items

static func listed(me:Dictionary,book:Array,trail:bool,supplies:Array,which:int,realm_build:=0)->Array:
	if which==3: return equipment(me,realm_build)
	var items:=stacks(me,book,trail,supplies,realm_build)
	if realm_build>=Choices.BUILD and me.has("weapon_choice"):
		for item in [0,1,2]:
			if Choices.owns(me.weapon_choice[0],item) and Choices.current(me)!=item: items.append(choice_item(me,item))
	if realm_build>=Armor.BUILD and me.has("armor"):
		for item in [1,2]:
			if Armor.owns(me.armor[0],item) and me.armor[1]!=item: items.append(armor_item(me,item))
	# Currency and worn gear have their own displays. Stowed relics
	# remain in the bag and in the equipment catalog.
	return items.filter(func(it):
		if it.id=="aether" or it.id in ["boots","compass"] or (it.relic>0 and it.relic==me.relic): return false
		return which==0 or (which==1 and it.id in MATERIALS) or (which==2 and it.id in QUEST))

static func stats(me:Dictionary,relic:int)->Array:
	var style:int=int(me.get("style",3))
	var sustain:int=Sim.sustain_heal(style,me.heartwood,relic) if style==3 else roundi(Sim.sustain_window(style,me.heartwood,relic)*1000.0)
	return [int(me.max_hp)-Gear.health(me.relic)+Gear.health(relic),Sim.sigil_bonus(me.expeditions)+Gear.damage(relic)+Armor.damage(me),sustain]

static func sustain_label(style:int)->String:
	return "Restoring Light" if style==3 else Sim.sustain_name(style)+" window"

static func sustain_unit(style:int)->String:
	return " HP" if style==3 else " ms"

static func relic_offer(me:Dictionary,book:Array,item:int,near:bool,field_safe:=false)->Dictionary:
	if item<1 or item>3: return {}
	if me.relic==item: return {"label":"Equipped","enabled":false,"detail":"This relic stays yours when stowed. Move away from danger or visit a forge." if not near and not field_safe else "Stow below to remove this relic without losing ownership."}
	var owned:=Gear.owns(me.relics,item)
	if item==Gear.PRISM and not owned and not Gear.prism_ready(me,book):
		return {"label":"Locked","enabled":false,"detail":"Complete a chapter, the Echo Atlas or a major encounter."}
	var price:=0 if owned else Gear.cost(item)
	if me.aether<price: return {"label":"Need %d more Aether"%(price-me.aether),"enabled":false,"detail":"Earn Aether from hunts, commissions and adventures."}
	var allowed:=near or (owned and field_safe)
	return {"label":"Equip relic" if owned else "Forge & equip  •  %d Aether"%price,"enabled":allowed,"detail":("No cost to swap an owned relic." if owned else "%d Aether will be spent."%price) if allowed else ("Move away from danger; older realms require a forge." if owned else "Craft this at a known forge when safe.")}

func pick(items:Array)->Dictionary:
	for item in items:
		if item.id==selected: return item
	return {} if items.is_empty() else items[0]

func rotate_model(size:Vector2,event:InputEventMouseMotion):
	if not is_instance_valid(model) or not (event.button_mask&MOUSE_BUTTON_MASK_LEFT): return
	var p:Vector2=(event.position-size*.5)/zoom(size)+SIZE*.5
	if PREVIEW.has_point(p):
		model.rotation.y+=event.relative.x*.018
		view.render_target_update_mode=SubViewport.UPDATE_ONCE

func track(h,route:String):
	if route.is_empty(): return
	h.trial.meeting.clear()
	h.trial.route_mode=route
	h.trial.armory_open=false

static func set_rect(rank_:int)->Rect2:
	return Rect2(386+294*((rank_-1)%2),126+105*floori((rank_-1)/2.),284,96)

static func set_ready(me:Dictionary)->bool:
	return me.has("gear_set") and Armor.valid(me.get("armor")) and Choices.valid(me.get("weapon_choice"))

static func set_status(me:Dictionary,rank_:int)->String:
	if not set_ready(me): return "Syncing"
	if me.get("resonance",0)==rank_: return "Active • Resonant"
	if me.gear_set==rank_: return "Active"
	var owned:=int(Armor.owns(me.armor[0],Sets.chest(rank_)))+int(Choices.owns(me.weapon_choice[0],Sets.weapon(rank_)))
	return "%d / 2 owned"%owned

static func set_need(me:Dictionary,rank_:int)->Array:
	if not set_ready(me): return []
	var chest:=Sets.chest(rank_)
	var weapon:=Sets.weapon(rank_)
	var a:int=0 if Armor.owns(me.armor[0],chest) else Armor.ITEMS[chest].cost
	var r:int=0 if Armor.owns(me.armor[0],chest) else Armor.ITEMS[chest].resin
	if not Choices.owns(me.weapon_choice[0],weapon):
		a+=Choices.COST[weapon]
		r+=Choices.RESIN[weapon]
	return [a,r]

static func resonance_need(me:Dictionary,rank_:int)->Array:
	var base:=set_need(me,rank_)
	if base.is_empty() or rank_ not in [1,2,3,4]: return []
	if not Gear.owns(me.relics,Resonance.RELICS[rank_]): base[0]+=Gear.cost(Resonance.RELICS[rank_])
	return base

static func resonance_requirement(rank_:int,advance:Array)->String:
	if rank_ not in [1,2,3,4]: return ""
	var index:int=Resonance.RANK_INDEX[rank_]
	var trained:int=advance[index] if Sim.Progress.valid(advance) else 0
	return "%s + %s %d/%d"%[Gear.ITEMS[Resonance.RELICS[rank_]].name,Sim.Progress.NAMES[index-1],trained,Resonance.RANK_REQUIRED]

static func resonance_status(me:Dictionary,rank_:int,advance:Array)->String:
	if not me.has("resonance"): return "Syncing realm"
	if me.resonance==rank_: return "Resonance active"
	if not Sim.Progress.valid(advance) or advance[Resonance.RANK_INDEX[rank_]]<Resonance.RANK_REQUIRED: return "Train the required mastery (minimum level 3)"
	if not Gear.owns(me.relics,Resonance.RELICS[rank_]): return "Forge the required relic"
	if me.relic!=Resonance.RELICS[rank_] or me.get("gear_set",0)!=rank_: return "Equip the matched pieces and relic"
	return "Waiting for attunement"

static func set_comparison(me:Dictionary,rank_:int,advance:Array)->String:
	var active:=int(me.get("gear_set",0))
	var style:=int(me.style)
	match rank_:
		Sets.VANGUARD:
			return "Incoming damage reduction: %.1f%% → 20.1%%"%((1.-Armor.incoming(me)*Sets.incoming_factor(active))*100.)
		Sets.RENEWAL:
			var base:float=[8.,7.,6.,10.][style]
			return "Class sustain [3]: %.2fs → %.2fs"%[base*Sets.sustain_factor(active),base*.88]
		Sets.PURSUIT:
			var base:float=(1.8-Sim.Reservoir.dodge_bonus(me.get("tidal",0)))*(Sim.Progress.factor(advance,2) if Sim.Progress.valid(advance) else 1.)
			return "Dodge [Shift]: %.2fs → %.2fs"%[base*Sets.dodge_factor(active),base*.90]
		Sets.CONDUIT:
			var base:float=Sim.Kit.cd(style,2)*(Sim.Progress.factor(advance,1) if Sim.Progress.valid(advance) else 1.)
			return "Shared signature [2 / 6]: %.2fs → %.2fs"%[base*Sets.signature_factor(active),base*.90]
	return ""

func draw_sets(h,me:Dictionary,stock:Array,near:bool,swap:bool):
	for rank_ in range(1,5):
		var r:=set_rect(rank_)
		var c:Color=Sets.COLORS[rank_]
		h.draw_rect(r,Color("#2b4653") if rank_==set_choice else INK)
		h.draw_rect(r,c if rank_==set_choice else EDGE,false,2 if rank_==set_choice else 1)
		h.text(r.position+Vector2(10,22),Sets.NAMES[rank_],18,c)
		h.text(r.position+Vector2(10,42),Sets.EFFECTS[rank_],13,h.DIM)
		h.text(r.position+Vector2(10,62),Armor.ITEMS[Sets.chest(rank_)].name+" + "+Choices.NAMES[Sets.weapon(rank_)],13)
		h.text(r.position+Vector2(10,83),set_status(me,rank_),13,h.CYAN if me.get("gear_set",0)==rank_ else h.DIM)
	var rank_:=set_choice
	var chest:=Sets.chest(rank_)
	var weapon:=Sets.weapon(rank_)
	h.text(Vector2(386,362),Sets.NAMES[rank_],23,Sets.COLORS[rank_])
	if not set_ready(me):
		h.text(Vector2(386,402),"Waiting for accepted equipment and set status.",16,h.DIM)
		return
	var advanced:bool=h.trial.realm_build>=Resonance.BUILD
	if advanced:
		h.text(Vector2(386,384),set_comparison(me,rank_,h.trial.advancement),15,h.CYAN)
		h.text(Vector2(386,407),Resonance.NAMES[rank_]+" • "+Resonance.EFFECTS[rank_],15,Resonance.COLORS[rank_])
		h.text(Vector2(386,430),resonance_requirement(rank_,h.trial.advancement),14,h.DIM)
		h.text(Vector2(386,451),resonance_status(me,rank_,h.trial.advancement),14,h.CYAN if me.get("resonance",0)==rank_ else h.DIM)
		var costs:=resonance_need(me,rank_)
		h.text(Vector2(386,475),"Remaining set + relic: %d Aether + %d Sunresin"%costs,16,h.GOLD)
		h.text(Vector2(386,497),"Available: %d Aether + %d Sunresin"%[me.aether,stock[1] if stock.size()==3 else 0],14,h.DIM)
		var item:int=Resonance.RELICS[rank_]
		var book:Array=h.trial.frame.get("story",[])
		var ro:=relic_offer(me,book,item,near and swap,swap)
		var guide:="Earn Wayfarer first (two commissions)." if Weapon.tier(me)<1 else "Champion hunts fund Aether, XP and salvage; train mastery with K."
		if item==Gear.PRISM and not Gear.owns(me.relics,item) and not Gear.prism_ready(me,book): guide="Prism unlock: finish a chapter, Atlas or major encounter."
		h.text(Vector2(386,519),guide,13,h.DIM)
		h.armory_button(RESONANCE_RELIC,"Relic: "+ro.label,ro.enabled)
	else:
		h.text(Vector2(386,396),set_comparison(me,rank_,h.trial.advancement),18,h.CYAN)
		h.text(Vector2(386,423),["","Stacks with the vest’s protection; no change to the dodge window.","Skill 3 only; tonic recovery duration is unchanged.","Protection and distance unchanged; stacks with evasion mastery.","Both signatures share the same cooldown; damage unchanged."][rank_],14,h.DIM)
		var needed:=set_need(me,rank_)
		h.text(Vector2(386,456),"Remaining crafting cost: %d Aether + %d Sunresin"%needed,17,h.GOLD)
		h.text(Vector2(386,480),"Available: %d Aether + %d Sunresin"%[me.aether,stock[1] if stock.size()==3 else 0],15,h.DIM)
		h.text(Vector2(386,513),"Earn Wayfarer first (two commissions)." if Weapon.tier(me)<1 else "Owned pieces swap free when safe; forge missing pieces separately.",14,h.DIM)
	var co:=armor_offer(me,stock,chest,near,swap)
	var wo:=choice_offer(me,stock,weapon,near,swap)
	h.armory_button(PRIMARY,"Chest: "+co.label,co.enabled)
	h.armory_button(SECONDARY,"Weapon: "+wo.label,wo.enabled)
	h.armory_button(TRACK,"Find nearest forge",true)

func click(h,at:Vector2,me:Dictionary):
	var p:Vector2=(at-h.size*.5)/zoom(h.size)+SIZE*.5
	var book:Array=h.trial.frame.get("story",[])
	var stock:Array=h.trial.supplies
	var near:bool=h.trial.can_use_armory()
	var swap:bool=h.trial.can_swap_relics()
	if CLOSE.has_point(p): h.trial.armory_open=false;return
	if h.trial.realm_build< Sets.BUILD and category==4: category=3
	if h.trial.realm_build>=Sets.BUILD and SET_TAB.has_point(p):
		category=4
		set_choice=maxi(1,int(me.get("gear_set",0)))
		return
	if DECORATIONS.has_point(p): h.trial.g.toggle_earned_badges(); prepare(h,me);return
	for i in range(FILTERS.size()):
		if filter_rect(i).has_point(p): category=i;selected="";return
	if RELIC_SLOT.has_point(p): category=3;selected="relic"+str(maxi(1,me.relic));return
	if BOOTS_SLOT.has_point(p): category=3;selected="boots";return
	if COMPASS_SLOT.has_point(p) and me.atlas==Sim.Atlas.COMPLETE: category=3;selected="compass";return
	if WEAPON_SLOT.has_point(p) and h.trial.realm_build>=Weapon.BUILD: category=3;selected="weapon"+(str(Choices.current(me)) if h.trial.realm_build>=Choices.BUILD and Choices.current(me)>0 else "");return
	if CHEST_SLOT.has_point(p) and h.trial.realm_build>=Armor.BUILD: category=3;selected="armor"+str(maxi(1,Armor.current(me)));return
	if ARMGUARD_SLOT.has_point(p) and h.trial.realm_build>=Armguard.BUILD: category=3;selected="armguard";return
	if category==4:
		for rank_ in range(1,5):
			if set_rect(rank_).has_point(p): set_choice=rank_;return
		if not set_ready(me): return
		var chest:=Sets.chest(set_choice)
		var weapon:=Sets.weapon(set_choice)
		if h.trial.realm_build>=Resonance.BUILD and RESONANCE_RELIC.has_point(p):
			var item:int=Resonance.RELICS[set_choice]
			if relic_offer(me,book,item,near and swap,swap).enabled: h.trial.try_relic(item)
			return
		if PRIMARY.has_point(p) and armor_offer(me,stock,chest,near,swap).enabled: h.trial.try_armor(chest)
		if SECONDARY.has_point(p) and choice_offer(me,stock,weapon,near,swap).enabled: h.trial.try_weapon(weapon)
		if TRACK.has_point(p): track(h,"forge")
		return
	var items:=listed(me,book,h.trial.field_mask>=0,stock,category,h.trial.realm_build)
	for i in range(items.size()):
		if tile(i,category).has_point(p): selected=items[i].id;return
	var focus:=pick(items)
	if BREW.has_point(p) and category!=3 and near and Sim.Supplies.can_brew(stock): h.trial.try_brew()
	if DRINK.has_point(p) and category!=3: h.trial.try_tonic()
	if category==3:
		if PRIMARY.has_point(p) and not focus.is_empty():
			if focus.relic and relic_offer(me,book,focus.relic,near and swap,swap).enabled: h.trial.try_relic(focus.relic)
			elif focus.has("choice") and choice_offer(me,stock,focus.choice,near,swap).enabled: h.trial.try_weapon(focus.choice)
			elif focus.get("chest",0) and armor_offer(me,stock,focus.chest,near,swap).enabled: h.trial.try_armor(focus.chest)
			elif focus.id=="boots" and h.trial.can_fit_stride() and Sim.Dial.ready(me.glass): h.trial.try_stride()
		if SECONDARY.has_point(p) and swap:
			if focus.get("chest",0)>0 and Armor.current(me)>0: h.trial.try_armor(0)
			elif focus.get("relic",0)>0 and me.relic>0: h.trial.try_relic(0)
		if TRACK.has_point(p) and not focus.get("route","").is_empty(): track(h,focus.route)
	else:
		if TRACK.has_point(p): track(h,focus.get("route","forge") if not focus.is_empty() and not focus.route.is_empty() else "forge")
		if PRIMARY.has_point(p): category=3;selected=""
		if SECONDARY.has_point(p): h.trial.inventory_open=false

func icon(h,p:Vector2,it:Dictionary):
	var c:Color=it.color
	if it.relic:
		h.relic_icon(p,it.relic,c)
		return
	match it.id:
		"armguard":
			h.draw_colored_polygon([p+Vector2(-13,-17),p+Vector2(13,-17),p+Vector2(10,17),p+Vector2(-10,17)],c.darkened(.34))
			h.draw_line(p+Vector2(-13,-15),p+Vector2(13,-15),c,4,true)
			h.draw_line(p+Vector2(-10,15),p+Vector2(10,15),c,4,true)
			h.draw_colored_polygon([p+Vector2(0,-9),p+Vector2(7,0),p+Vector2(0,9),p+Vector2(-7,0)],c.lightened(.32))
		"armor1","armor2":
			h.draw_colored_polygon([p+Vector2(-18,-11),p+Vector2(-8,-18),p+Vector2(0,-12),p+Vector2(8,-18),p+Vector2(18,-11),p+Vector2(12,1),p+Vector2(10,17),p+Vector2(-10,17),p+Vector2(-12,1)],c.darkened(.22))
			h.draw_colored_polygon([p+Vector2(-9,-7),p+Vector2(0,-12),p+Vector2(9,-7),p+Vector2(8,10),p+Vector2(0,15),p+Vector2(-8,10)],c)
			h.draw_line(p+Vector2(-8,5),p+Vector2(8,5),c.lightened(.45),2,true)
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
		"weapon","weapon1","weapon2":
			match int(it.style):
				0: # Vanguard blade
					h.draw_colored_polygon([p+Vector2(-12,10),p+Vector2(8,-21),p+Vector2(17,-17),p+Vector2(-3,13)],c)
					h.draw_line(p+Vector2(-17,5),p+Vector2(0,16),c.lightened(.35),4,true)
					h.draw_line(p+Vector2(-9,11),p+Vector2(-15,20),c.darkened(.2),4,true)
				1: # Focus crystal
					h.draw_circle(p+Vector2(2,-7),15,c,false,3,true)
					h.draw_colored_polygon([p+Vector2(2,-20),p+Vector2(11,-7),p+Vector2(2,6),p+Vector2(-7,-7)],c)
					h.draw_line(p+Vector2(2,8),p+Vector2(-7,20),c,4,true)
				2: # Veilblade
					h.draw_colored_polygon([p+Vector2(-14,12),p+Vector2(3,-18),p+Vector2(18,-14),p+Vector2(9,0),p+Vector2(-5,9)],c)
					h.draw_line(p+Vector2(-17,8),p+Vector2(0,15),c.lightened(.4),3,true)
					h.draw_line(p+Vector2(-10,12),p+Vector2(-16,21),c,4,true)
				3: # Dawn censer
					h.draw_arc(p+Vector2(0,-10),9,PI,TAU,18,c,3,true)
					h.draw_colored_polygon([p+Vector2(-14,-8),p+Vector2(14,-8),p+Vector2(10,10),p+Vector2(-10,10)],c)
					h.draw_line(p+Vector2(0,11),p+Vector2(0,22),c,4,true)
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

func slot(h,r:Rect2,label:String,it:Dictionary,caption:String,active:bool):
	h.draw_rect(r,Color("#263d4a") if active else INK)
	h.draw_rect(r,it.get("color",EDGE) if active else EDGE,false,1.5)
	if active: icon(h,r.get_center(),it)
	else:
		h.draw_arc(r.get_center(),19,0,TAU,24,EDGE,1.5,true)
		h.draw_line(r.get_center()+Vector2(-8,0),r.get_center()+Vector2(8,0),EDGE,2,true)
	h.center(Vector2(r.get_center().x,r.position.y-9),label,12,h.DIM)
	h.center(Vector2(r.get_center().x,r.end.y+15),caption,11,it.get("color",h.DIM) if active else h.DIM)

func draw(h,me:Dictionary):
	if h.trial.realm_build<Sets.BUILD and category==4: category=3
	var scale_:float=zoom(h.size)
	h.draw_rect(Rect2(Vector2.ZERO,h.size),Color(0,0,0,.48))
	h.draw_set_transform((h.size-SIZE*scale_)*.5,0,Vector2.ONE*scale_)
	h.draw_rect(Rect2(Vector2.ZERO,SIZE),Color("#132635"))
	h.draw_rect(Rect2(Vector2.ZERO,SIZE),EDGE,false,2)
	h.draw_rect(Rect2(0,0,358,SIZE.y),INK)
	h.draw_line(Vector2(358,0),Vector2(358,640),EDGE,2)
	h.center(Vector2(179,39),me.name,25,h.GOLD)
	h.center(Vector2(179,64),h.trial.g.FactionArt.NAMES[me.people]+"   •   "+Sim.STYLES[me.style],15,h.CYAN)
	for r in [103,94]: h.draw_circle(Vector2(180,218),r,EDGE,false,1,true)
	if is_instance_valid(view): h.draw_texture_rect(view.get_texture(),PREVIEW,false)
	var catalog:=equipment(me,h.trial.realm_build)
	var fitted:bool=(me.glass&Sim.Dial.BOOTS)!=0
	slot(h,RELIC_SLOT,"Relic",catalog[maxi(0,me.relic-1)],"Fitted" if me.relic else "Empty",me.relic>0)
	slot(h,BOOTS_SLOT,"Boots",catalog[3],"Riverstride" if fitted else "Starter",fitted)
	var has_compass:bool=me.atlas==Sim.Atlas.COMPLETE
	slot(h,COMPASS_SLOT,"Compass",catalog[4] if has_compass else {},"Fitted" if has_compass else "Empty",has_compass)
	if h.trial.realm_build>=Choices.BUILD: slot(h,WEAPON_SLOT,"Main hand",choice_item(me,Choices.current(me)),Choices.NAMES[Choices.current(me)],true)
	elif h.trial.realm_build>=Weapon.BUILD: slot(h,WEAPON_SLOT,"Main hand",weapon_item(me),Weapon.PREFIX[Weapon.tier(me)],true)
	if h.trial.realm_build>=Armor.BUILD:
		var chest:=Armor.current(me)
		slot(h,CHEST_SLOT,"Chest",armor_item(me,maxi(1,chest)),"Fitted" if chest else "Empty",chest>0)
	if h.trial.realm_build>=Armguard.BUILD:
		var fitted_guard:=Armguard.tier(me)>0
		slot(h,ARMGUARD_SLOT,"Armguard",armguard_item(me),"Fitted" if fitted_guard else "Earn",fitted_guard)
	h.center(Vector2(179,362),"Drag hero to rotate",12,h.DIM)
	var badges:=PackedStringArray()
	if me.get("heartwood",0)>0: badges.append("Heartwood Insignia")
	if me.get("tidal",0)>0: badges.append("Tideglass Medallion")
	if not badges.is_empty(): h.center(Vector2(179,382),"Earned badges: "+" / ".join(badges),11,h.CYAN)
	h.text(Vector2(22,401),"CHARACTER",13,h.GOLD)
	var current:=stats(me,me.relic)
	h.text(Vector2(22,428),"Health",15,h.DIM)
	h.text(Vector2(214,428),"%d / %d"%[me.hp,me.max_hp],17)
	h.bar(Rect2(22,438,314,7),me.hp,me.max_hp,h.RED)
	h.text(Vector2(22,471),"All damage bonus",15,h.DIM)
	h.text(Vector2(256,471),"+%d%%"%current[1],17,h.CYAN)
	h.text(Vector2(22,499),sustain_label(me.style),15,h.DIM)
	h.text(Vector2(256,499),str(current[2])+sustain_unit(me.style),17,h.CYAN)
	h.text(Vector2(22,527),"Wilderness speed",15,h.DIM)
	h.text(Vector2(256,527),"+35%" if fitted else "Base",17,h.CYAN)
	h.armory_button(DECORATIONS,"Earned badges: visible" if h.trial.g.show_earned_badges else "Earned badges: hidden (local)",true)
	h.center(Vector2(179,571),Release.status(h.trial.realm_build),12,h.CYAN if h.trial.realm_build==Release.BUILD else h.GOLD)
	h.center(Vector2(179,592),Release.services(h.trial.field_mask>=0,is_instance_valid(h.trial.local_root)),11,h.DIM)
	h.center(Vector2(179,619),"I / B  Bag     •     Esc  Close",12,h.DIM)
	h.text(Vector2(386,43),"Inventory & equipment",25,h.GOLD)
	h.text(Vector2(760,43),"◆  %d Aether"%me.aether,18,h.CYAN)
	h.armory_button(CLOSE,"X",true)
	if h.trial.realm_build>=Sets.BUILD:
		var rank_:int=me.get("gear_set",0)
		h.text(Vector2(386,69),"Matched set: "+Sets.NAMES[rank_] if rank_ else "Match crafted chest and weapon",15,Sets.COLORS[rank_])
		h.armory_button(SET_TAB,"Loadout sets",true,category==4)
	for i in range(FILTERS.size()): h.armory_button(filter_rect(i),FILTERS[i],true,i==category)
	var book:Array=h.trial.frame.get("story",[])
	var stock:Array=h.trial.supplies
	if category==4:
		draw_sets(h,me,stock,h.trial.can_use_armory(),h.trial.can_swap_relics())
		h.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
		return
	var items:=listed(me,book,h.trial.field_mask>=0,stock,category,h.trial.realm_build)
	var focus:=pick(items)
	var near:bool=h.trial.can_use_armory()
	var swap:bool=h.trial.can_swap_relics()
	for i in range(11 if category==3 else 18):
		var r:=tile(i,category)
		var on:bool=i<items.size() and items[i].id==focus.id
		h.draw_rect(r,Color("#2b4653") if on else INK)
		h.draw_rect(r,h.GOLD if on else EDGE,false,2 if on else 1)
		if i>=items.size(): continue
		var it:Dictionary=items[i]
		icon(h,r.get_center()-Vector2(0,5),it)
		if category==3:
			var status:String=it.status
			h.center(Vector2(r.get_center().x,r.end.y-4),status,11,h.CYAN if status=="Equipped" else h.DIM)
		else:
			var count:=str(it.n)
			h.text(r.end-Vector2(7+h.font.get_string_size(count,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x,6),count,13)
	if category==3:
		var left:=386.
		h.text(Vector2(left,222),focus.get("title","Select equipment"),23,focus.get("color",h.CYAN))
		h.passage(Vector2(left,250),focus.get("info",""),580,h.DIM)
		if focus.get("relic",0)>0:
			var item:int=focus.relic
			var next:=stats(me,item)
			h.text(Vector2(left,325),"STAT COMPARISON",14,h.GOLD)
			h.text(Vector2(663,325),"Current",14,h.DIM)
			h.text(Vector2(819,325),"With relic",14,h.DIM)
			for i in range(3):
				var y:=352+41*i
				h.draw_rect(Rect2(left,y-19,586,35),INK)
				h.text(Vector2(left+12,y+4),["Maximum health","Damage bonus",sustain_label(me.style)][i],16)
				var unit:String=[" HP","%",sustain_unit(me.style)][i]
				h.text(Vector2(663,y+4),str(current[i])+unit,16,h.DIM)
				h.text(Vector2(819,y+4),str(next[i])+unit,16,h.CYAN if next[i]>current[i] else h.RED if next[i]<current[i] else h.DIM)
			var offer:=relic_offer(me,book,item,near and swap,swap)
			h.passage(Vector2(left,497),offer.detail,580,h.DIM)
			h.armory_button(PRIMARY,offer.label,offer.enabled)
		elif focus.get("chest",0)>0:
			var item:int=focus.chest
			var offer:=armor_offer(me,stock,item,near,swap)
			h.text(Vector2(left,325),"Chest comparison",18,h.GOLD)
			if set_ready(me) and h.trial.realm_build>=Sets.BUILD:
				var next_rank:=Sets.pair(item,Choices.current(me))
				h.text(Vector2(left,365),"Incoming damage reduction: %.1f%% → %.1f%%"%[(1.-Armor.incoming(me)*Sets.incoming_factor(me.gear_set))*100.,(1.-(.85 if item==1 else 1.)*Sets.incoming_factor(next_rank))*100.],17,h.CYAN)
				h.text(Vector2(left,520),"Set after equip: "+Sets.NAMES[next_rank],15,Sets.COLORS[next_rank])
			else: h.text(Vector2(left,365),"Incoming damage: %s  →  %s"%["−15%" if Armor.current(me)==1 else "Base","−15%" if item==1 else "Base"],17,h.CYAN)
			h.text(Vector2(left,405),"All damage bonus: +%d%%  →  +%d%%"%[current[1],current[1]-Armor.damage(me)+(8 if item==2 else 0)],17,h.CYAN)
			h.passage(Vector2(left,454),offer.detail,580,h.DIM)
			h.armory_button(PRIMARY,offer.label,offer.enabled)
		elif focus.get("id","")=="boots":
			h.text(Vector2(left,328),"Riverstride crafting requirements",18,h.GOLD)
			h.text(Vector2(left,367),"Sunweave  %d / 2"%Sim.Dial.count(me.glass),17,h.CYAN)
			h.text(Vector2(left,401),"Sundial memory  "+("Recovered" if me.glass&Sim.Dial.MEMORY else "Not recovered"),17,h.CYAN)
			h.passage(Vector2(left,454),Sim.Dial.next(me.glass),580,h.DIM)
			h.armory_button(PRIMARY,"Fitted" if fitted else "Fit Riverstride" if Sim.Dial.ready(me.glass) else "Find materials",h.trial.can_fit_stride() and Sim.Dial.ready(me.glass))
		elif focus.has("choice"):
			var item:int=focus.choice
			var offer:=choice_offer(me,stock,item,near,swap)
			var present:=Choices.current(me)
			var tier_factor:=Weapon.factor(me)
			h.text(Vector2(left,325),"Weapon damage comparison",18,h.GOLD)
			h.text(Vector2(left,365),"Basic: %d%%  →  %d%% of base"%[roundi(100*tier_factor*Choices.BASIC[present]),roundi(100*tier_factor*Choices.BASIC[item])],17,h.CYAN)
			h.text(Vector2(left,405),"Signature damage: %d%%  →  %d%%"%[roundi(100*Choices.SIGNATURE[present]),roundi(100*Choices.SIGNATURE[item])],17,h.CYAN)
			h.passage(Vector2(left,438),offer.detail,580,h.DIM)
			if set_ready(me) and h.trial.realm_build>=Sets.BUILD:
				var next_rank:=Sets.pair(Armor.current(me),item)
				h.text(Vector2(left,520),"Set after equip: "+Sets.NAMES[next_rank],15,Sets.COLORS[next_rank])
			h.armory_button(PRIMARY,offer.label,offer.enabled)
		elif focus.get("id","")=="armguard":
			var rank_:=Armguard.tier(me)
			h.text(Vector2(left,325),"Dodge protection window",18,h.GOLD)
			h.text(Vector2(left,365),"%.2fs   •   +%.2fs over base"%[Armguard.guard(me),Armguard.guard(me)-Armguard.GUARD[0]],20,h.CYAN)
			h.text(Vector2(left,407),"Next upgrade",16,h.GOLD)
			h.passage(Vector2(left,438),Armguard.requirement(me),580,h.DIM)
			h.armory_button(PRIMARY,"Automatically fitted" if rank_>0 else "Earn in Ashglass",false)
		elif focus.get("id","")=="weapon":
			var rank_:=Weapon.tier(me)
			h.text(Vector2(left,325),"Basic attack bonus",18,h.GOLD)
			h.text(Vector2(left,363),"+%d%%"%Weapon.BONUS[rank_],28,h.CYAN)
			h.text(Vector2(left,407),"Next upgrade",16,h.GOLD)
			h.passage(Vector2(left,438),Weapon.requirement(me),580,h.DIM)
			h.armory_button(PRIMARY,"Automatically equipped",false)
		if not focus.get("route","").is_empty(): h.armory_button(TRACK,"Track on map",true)
		if focus.get("chest",0)>0:
			h.armory_button(SECONDARY,"Stow chest" if swap else "Stow when safe",swap and Armor.current(me)>0)
		elif focus.get("relic",0)>0:
			h.armory_button(SECONDARY,"Stow active relic" if swap else "Stow when safe",swap and me.relic!=0)
	else:
		h.text(Vector2(386,378),focus.get("title","No items in this category"),20,focus.get("color",h.CYAN))
		h.passage(Vector2(386,404),focus.get("info","Explore the world, gather materials and fight creatures to fill your bag."),580,h.DIM)
		if Sim.Supplies.valid(stock):
			h.text(Vector2(386,478),"Field alchemy",19,h.GOLD)
			h.text(Vector2(386,503),"2 Dawnleaf + 1 Sunresin → Wayfarer tonic",15,h.CYAN)
			h.text(Vector2(386,525),"Owned: %d / 2 herbs    %d / 1 resin     •     %d / 20 tonics"%stock,14,h.DIM)
			h.armory_button(BREW,"Brew tonic" if near else "Visit a forge",near and Sim.Supplies.can_brew(stock))
			h.armory_button(DRINK,"Use tonic  [5]",stock[2]>0 and me.hp<me.max_hp and me.heal<=0 and me.hp>0)
		else: h.text(Vector2(386,505),"Field alchemy requires a compatible realm.",14,h.DIM)
		h.armory_button(TRACK,"Track item source" if not focus.get("route","").is_empty() else "Find nearest forge",true)
		h.armory_button(PRIMARY,"Equipment catalog",true)
		h.armory_button(SECONDARY,"Tab   Relic forge",true)
	h.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
