extends RefCounted
## One record per character. Chapter order is open. Only the choice at the
## Core requires every reward. Story ids and text come from the original game.
const Lore=preload("res://lore.gd")
const Land=preload("res://eldryth_land.gd")
const Combat=preload("res://enemy_combat.gd")
const GUIDE=Vector3(-4,0,34)
const SHARDS=[Vector3(-19,0,15),Vector3(20,0,-10),Vector3(-22,0,-41)]
const HOMES=[Vector3(-32,0,4),Vector3(0,0,-22),Vector3(32,0,4),Vector3(-32,0,-24),Vector3(32,0,-24),Vector3(0,0,4),Vector3(0,0,-51)]
const TALK=1024
const CLAIM=2048
const CHOICE=11
const EMPTY=[0,0,0,0,0,0,0,0]
const GIFT=2
const REACH=3.5

static func home(i:int,j:int)->Vector3:
	return Land.SITES[i]+(HOMES[1] if i==6 else HOMES[j])

static func complete(i:int)->int:
	return (1<<(3+int(Lore.REGIONS[i].count)))-1

static func ready(bits:int,i:int)->bool:
	return (bits&complete(i))==complete(i)

static func valid(book:Variant)->bool:
	if not book is Array or book.size()!=8: return false
	for i in range(8):
		var n:Variant=book[i]
		if not (n is int or n is float) or not is_finite(n) or n<0 or n>4095 or int(n)!=n: return false
		if i==7: return n<=3 and (n==0 or finished(book))
		if int(n)&~(complete(i)|TALK|CLAIM): return false
		if int(n)&CLAIM and (not ready(int(n),i) or not (int(n)&TALK)): return false
	return true

static func finished(book:Array)->bool:
	for i in range(7):
		if not (int(book[i])&CLAIM): return false
	return true

static func count(bits:int)->int:
	var n:=0
	while bits>0:
		bits&=bits-1
		n+=1
	return n

static func use(book:Array,pos:Vector3,code:int)->String:
	var i:=Land.Sites.nearby(pos)
	if i<0: return ""
	var q:Vector3=pos-Land.SITES[i]
	var b:int=book[i]
	if code>=CHOICE and code<CHOICE+3:
		if i==6 and q.distance_to(GUIDE)<=REACH and finished(book) and book[7]==0:
			return "story_7_"+str(code-CHOICE+1)
		return ""
	if code!=5 or (b&CLAIM): return ""
	if q.distance_to(GUIDE)<=REACH:
		if ready(b,i): return "story_%d_%d"%[i,CLAIM]
		if not (b&TALK): return "story_%d_%d"%[i,TALK]
	for j in range(3):
		if q.distance_to(SHARDS[j])<=REACH and not (b&(1<<j)): return "story_%d_%d"%[i,1<<j]
	return ""

static func advance(p:Dictionary,op:String)->bool:
	var parts:=op.split("_")
	if parts.size()!=3 or not parts[1].is_valid_int() or not parts[2].is_valid_int(): return false
	var i:=int(parts[1])
	var flag:=int(parts[2])
	if i<0 or i>7 or flag<=0 or flag>CLAIM: return false
	if i==7:
		if flag>3 or not finished(p.story) or p.story[7]!=0: return false
		p.story[7]=flag
		return true
	if flag&(flag-1) or p.story[i]&flag: return false
	if flag==CLAIM:
		if not ready(p.story[i],i): return false
		p.story[i]|=TALK
		p.aether=mini(999999,p.aether+GIFT)
	elif flag!=TALK and not (flag&complete(i)): return false
	p.story[i]|=flag
	return true

static func prompt(book:Array,pos:Vector3)->String:
	var i:=Land.Sites.nearby(pos)
	if i<0: return ""
	var b:int=book[i]
	if pos.distance_to(Land.SITES[i]+GUIDE)<=REACH:
		if finished(book) and i==6 and book[7]==0: return "L   Decide the fate of the light"
		if b&CLAIM: return "L   Read "+Lore.REGIONS[i].reward
		if ready(b,i): return "E   Claim "+Lore.REGIONS[i].reward
		if b&TALK: return "L   Read the guide’s account"
		return "E   Speak to "+Lore.REGIONS[i].npc
	if not use(book,pos,5).is_empty(): return "E   Recover memory fragment"
	return ""

static func objective(book:Array,i:int,pos:Vector3)->String:
	var b:int=book[i]
	var npc:String=Lore.REGIONS[i].npc
	var bearing:=Land.bearing(pos,Land.SITES[i]+GUIDE)
	if b&CLAIM:
		if i==6 and finished(book) and book[7]==0: return "Return to the Echo   •   "+bearing
		return Lore.REGIONS[i].reward+"   •   Restored"
	if ready(b,i): return "Return to "+npc+"   •   "+bearing
	if b==0: return npc+"   •   "+bearing
	return "Fragments  %d/3     Guardians  %d/%d"%[count(b&7),count((b>>3)&127),Lore.REGIONS[i].count]

# Shared monsters. Each spawn id refers to a specific encounter and can
# advance each living contributor once. Unoccupied sites cost no AI ticks.
var cooldown:Dictionary={}
func populate(sim:RefCounted):
	var needed:Dictionary={}
	for p in sim.players.values():
		if p.hp<=0: continue
		var i:=Land.Sites.nearby(p.p)
		if i<0: continue
		for j in range(Lore.REGIONS[i].count):
			var id:=i*8+j
			if (p.story[i]&(8<<j)) or sim.tick<cooldown.get(id,0): continue
			if p.p.distance_to(home(i,j))<44: needed[id]=true
	for e in sim.foes.values():
		if not e.has("chapter"): continue
		if not needed.erase(e.story_id) and not e.alert: sim.foes.erase(e.id)
	for id in needed:
		var i:=int(id)>>3
		var j:=int(id)&7
		var at:=home(i,j)
		var hp:float=[148.,168.,185.,204.,220.,242.,420.][i]
		sim.foes[sim.next_enemy]={"id":sim.next_enemy,"profile":Combat.profile(i,j),"p":at,"home":at,
			"chapter":i,"story_id":id,"site":j,"alert":false,"hp":hp,"max_hp":hp,"yaw":PI,
			"cast":{},"wind":0.,"cd":.6,"sequence":0,"contributors":{}}
		sim.next_enemy+=1

func defeat(sim:RefCounted,e:Dictionary):
	cooldown[e.story_id]=sim.tick+200
	for id in e.contributors:
		if sim.hub_fault or not sim.players.has(id): continue
		var p:Dictionary=sim.players[id]
		if p.hp>0 and p.p.distance_to(e.home)<=sim.WILD_LEASH and not (p.story[e.chapter]&(8<<e.site)):
			sim.story_commit(p,"story_%d_%d"%[e.chapter,8<<e.site])

static func visible(enemies:Dictionary,pos:Vector3,expanded:=false)->Dictionary:
	# Legacy wire packets allow at most three enemy rows and one of each
	# non-story species. Include nearby actors only, even when there are fewer
	# than four in the entire realm. Distant simultaneous encounters must not
	# invalidate a client snapshot or show red dots across the continent.
	var nearby:=enemies.values().filter(func(e):return pos.distance_squared_to(e.p)<65.*65.)
	nearby.sort_custom(func(a,b):
		var da:=pos.distance_squared_to(a.p)
		var db:=pos.distance_squared_to(b.p)
		return a.id<b.id if is_equal_approx(da,db) else da<db)
	var result:Dictionary={}
	var species:Dictionary={}
	for e in nearby:
		if not expanded and not e.has("chapter"):
			if species.has(e.profile.id): continue
			species[e.profile.id]=true
		result[e.id]=e
		if result.size()==(6 if expanded else 3): break
	return result

static func nearest(book:Array,i:int,pos:Vector3)->String:
	var points:Array[Vector3]=[]
	for j in range(3):
		if not (book[i]&(1<<j)): points.append(Land.SITES[i]+SHARDS[j])
	for j in range(Lore.REGIONS[i].count):
		if not (book[i]&(8<<j)): points.append(home(i,j))
	if points.is_empty(): return ""
	var next:=points[0]
	for p in points:
		if p.distance_squared_to(pos)<next.distance_squared_to(pos): next=p
	return Land.bearing(pos,next)
