extends RefCounted
## Cooperative champion finish. No new durable field: qualifying contributors
## receive a single higher-value hunt transaction, not a second payout.
const BUILD=3065
const FEATURE=370307
const CAPABILITY=370309
const WINDOW=240 # 12 seconds at 20 Hz
const RECEIPT=100
const CLEAR=0
const OPEN=1
const WAITING=2
const LINKED=3
const EARNED=4
const Champions=preload("res://realm_champions.gd")

static func eligible(p:Dictionary,e:Dictionary)->bool:
	return p.get("champion_link_view",false) and p.hp>0. and p.travel_lock<=0. and p.p.distance_to(e.home)<=Champions.LEASH

static func participants(e:Dictionary,players:Dictionary)->Array:
	var ids:Array=[]
	for id in e.get("champion_linked",{}):
		if players.has(id) and eligible(players[id],e) and e.contributors.has(id): ids.append(id)
	return ids

static func mark(e:Dictionary,p:Dictionary,players:Dictionary,tick:int):
	if not e.has("champion") or not eligible(p,e) or not e.contributors.get(p.id,false): return
	var recent:Dictionary=e.get("champion_counters",{})
	var linked:Dictionary=e.get("champion_linked",{})
	for id in recent.keys():
		if not players.has(id) or not eligible(players[id],e) or tick-int(recent[id])>=WINDOW:
			recent.erase(id)
		elif id!=p.id:
			linked[id]=true
			linked[p.id]=true
	recent[p.id]=tick
	e.champion_counters=recent
	e.champion_linked=linked

static func reset(e:Dictionary):
	e.erase("champion_counters")
	e.erase("champion_linked")

static func depart(e:Dictionary,id:int):
	e.get("champion_counters",{}).erase(id)
	e.get("champion_linked",{}).erase(id)

static func packet(p:Dictionary,foes:Dictionary,players:Dictionary,tick:int,in_hub:bool)->PackedInt32Array:
	if not in_hub or p.hp<=0. or p.travel_lock>0.:
		p.erase("champion_link_receipt")
		return PackedInt32Array([FEATURE,-1,CLEAR,0,0])
	var receipt:Dictionary=p.get("champion_link_receipt",{})
	if not receipt.is_empty() and tick<receipt.until:
		return PackedInt32Array([FEATURE,receipt.champion,EARNED,0,1])
	var e:Dictionary={}
	var distance:=INF
	for foe in foes.values():
		if not foe.has("champion") or foe.hp<=0.: continue
		var d:float=p.p.distance_to(foe.home)
		if d<=Champions.LEASH and d<distance:
			distance=d
			e=foe
	if e.is_empty(): return PackedInt32Array([FEATURE,-1,CLEAR,0,0])
	var ids:=participants(e,players)
	if ids.size()>=2 and p.id in ids: return PackedInt32Array([FEATURE,e.champion,LINKED,0,1])
	var own:=0
	var remaining:=0
	for id in e.get("champion_counters",{}):
		if not players.has(id) or not eligible(players[id],e): continue
		var left:=WINDOW+int(e.champion_counters[id])-tick
		if left<=0: continue
		remaining=maxi(remaining,ceili(float(left)/20.))
		if id==p.id: own=1
	if remaining>0: return PackedInt32Array([FEATURE,e.champion,WAITING,remaining,own])
	return PackedInt32Array([FEATURE,e.champion,OPEN,0,0])

static func read(raw:PackedInt32Array)->Dictionary:
	if raw.size()!=5 or raw[0]!=FEATURE or raw[2]<CLEAR or raw[2]>EARNED or raw[4] not in [0,1]: return {}
	if raw[2]==CLEAR:
		return {"champion":-1,"stage":CLEAR,"seconds":0,"own":false} if raw[1]==-1 and raw[3]==0 and raw[4]==0 else {}
	if raw[1]<0 or raw[1]>=Champions.HOMES.size(): return {}
	if raw[2]==WAITING:
		if raw[3]<1 or raw[3]>WINDOW/20: return {}
	elif raw[3]!=0 or raw[4]!=(1 if raw[2] in [LINKED,EARNED] else 0): return {}
	return {"champion":raw[1],"stage":raw[2],"seconds":raw[3],"own":raw[4]==1}

static func hint(view:Dictionary)->String:
	match view.get("stage",CLEAR):
		OPEN: return "Co-op • 2 heroes counter within 12s"
		WAITING: return ("Ally counter needed" if view.own else "Dodge-counter now")+" • %ds"%view.seconds
		LINKED: return "Linked • Finish together: +1 Aether / +25 XP"
		EARNED: return "Coordinated hunt complete • +1 Aether / +25 XP"
		_: return ""
