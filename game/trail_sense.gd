extends RefCounted
## Nearby opportunities are deliberately approximate. The authority already
## limits each collection to the player's area of interest; this helper only
## turns that received state into a broad direction and a reason to detour.
## It never reveals a global spawn table, sends an action or changes a save.
const Supplies=preload("res://realm_supplies.gd")
const Herbs=preload("res://wilderness_supplies.gd")
const Veins=preload("res://wilderness_veins.gd")
const Landmarks=preload("res://wilderness_landmarks.gd")
const Encounters=preload("res://wild_encounters.gd")
const RANGE=62.

static func heading(origin:Vector3,target:Vector3)->String:
	var d:=target-origin
	return ["north","northeast","east","southeast","south","southwest","west","northwest"][posmod(roundi(atan2(d.x,-d.z)/(PI*.25)),8)]

static func distance_band(distance:float)->String:
	if distance<=5.: return "within reach"
	if distance<=18.: return "close"
	if distance<=38.: return "nearby"
	return "on the horizon"

static func offer(result:Array,origin:Vector3,p:Vector3,title:String,detail:String,glyph:String,color:Color,priority:float):
	var distance:=Vector2(p.x-origin.x,p.z-origin.z).length()
	if distance>RANGE or distance<3.2: return
	result.append({"p":p,"title":title,"detail":detail,"glyph":glyph,"color":color,
		"distance":distance,"score":distance+priority})

static func find(origin:Vector3,frame:Dictionary,herbs:Dictionary,veins:Dictionary,landmarks:Dictionary,loot:Dictionary,stock:Array)->Dictionary:
	var found:Array=[]
	for id in loot:
		var drop:Dictionary=loot[id]
		var kind:int=int(drop.get("kind",1))
		if kind<0 or kind>=Supplies.NAMES.size(): continue
		offer(found,origin,drop.p,Supplies.NAMES[kind]+" salvage","Your defeated foe left a personal cache","◆",Supplies.COLORS[kind],-24.)
	for i in landmarks:
		if landmarks[i] or int(i)<0 or int(i)>=Landmarks.POINTS.size(): continue
		offer(found,origin,Landmarks.POINTS[int(i)],Landmarks.NAMES[int(i)],Landmarks.NOTES[int(i)],"◈",Landmarks.TINTS[int(i)],-12.)
	for cell in herbs:
		if herbs[cell]: continue
		var kind:=Herbs.kind(cell)
		if stock.size()==3 and stock[kind]>=Supplies.LIMITS[kind]: continue
		offer(found,origin,Herbs.point(cell),Supplies.NAMES[kind]+" signs","An independent gathering detour","✦",Supplies.COLORS[kind],0.)
	for cell in veins:
		if veins[cell]: continue
		offer(found,origin,Veins.point(cell),"Lumenstone glimmer","Commission crystal off the road","◇",Color("#8fe5dd"),2.)
	for enemy in frame.get("foes",{}).values():
		if float(enemy.get("hp",0))<=0: continue
		var name:=Encounters.foe_name(enemy)
		if name.is_empty(): name=str(enemy.get("profile",{}).get("role","Wild creature"))
		var champion:=Encounters.Champions.index(enemy)
		offer(found,origin,enemy.p,name,"Optional champion • enrages at half health" if champion>=0 else "Movement in the wilds • fight or detour","×",Color("#f4c376") if champion>=0 else Color("#df777d"),12.)
	if found.is_empty(): return {}
	found.sort_custom(func(a,b):return a.score<b.score if not is_equal_approx(a.score,b.score) else a.title<b.title)
	var result:Dictionary=found[0].duplicate()
	result["direction"]=heading(origin,result.p)
	result["band"]=distance_band(result.distance)
	return result
