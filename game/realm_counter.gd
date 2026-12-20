extends RefCounted
## A single, ephemeral counter opportunity: acknowledged Shift through a
## live attack's original footprint, then a basic hit on that same foe.
const BUILD=3059
const FEATURE=370285
const CAPABILITY=370287
const BONUS=1.20
const WINDOW=60 # 3 seconds at 20 Hz
const USED_TIME=26
const READY=1
const USED=2

static func clear(p:Dictionary):
	p.erase("counter")
	p.erase("counter_casts")
	p.erase("counter_dodge_until")

static func arm(p:Dictionary,casts:Dictionary,tick:int,guard:float):
	p.counter_casts=casts
	p.counter_dodge_until=tick+ceili(guard*20.)

static func resolve(p:Dictionary,e:Dictionary,tick:int)->bool:
	if not p.get("counter_view",false) or p.hp<=0 or p.travel_lock>0 or p.invuln<=0 or tick>=int(p.get("counter_dodge_until",0)): return false
	var casts:Dictionary=p.get("counter_casts",{})
	if not casts.has(e.id) or casts[e.id]!=e.sequence: return false
	# One opening per accepted dodge; never extend a live opening.
	p.erase("counter_casts")
	p.erase("counter_dodge_until")
	var prior:Dictionary=p.get("counter",{})
	if prior.get("state")==READY and int(prior.get("until",0))>tick: return false
	p.counter={"state":READY,"foe":e.id,"until":tick+WINDOW}
	return true

static func ready(p:Dictionary,e:Dictionary,tick:int)->bool:
	var c:Dictionary=p.get("counter",{})
	return p.get("counter_view",false) and p.hp>0 and p.travel_lock<=0 and c.get("state")==READY and int(c.get("until",0))>tick and c.get("foe")==e.id and e.hp>0

static func spend(p:Dictionary,e:Dictionary,tick:int):
	p.counter={"state":USED,"foe":e.id,"until":tick+USED_TIME}

static func packet(p:Dictionary,foes:Dictionary,zone:int,tick:int,eligible:bool)->PackedInt32Array:
	var c:Dictionary=p.get("counter",{})
	if not eligible or p.hp<=0 or p.travel_lock>0 or int(c.get("until",0))<=tick or (c.get("state")==READY and (not foes.has(c.foe) or foes[c.foe].hp<=0)):
		p.erase("counter")
		return PackedInt32Array([FEATURE,zone,0,0,0])
	return PackedInt32Array([FEATURE,zone,c.state,c.foe,ceili(float(c.until-tick)/2.)])

static func read(packet_:PackedInt32Array)->Dictionary:
	if packet_.size()!=5 or packet_[0]!=FEATURE or packet_[1]<0 or packet_[1]>4: return {}
	var state:=packet_[2]
	var foe:=packet_[3]
	var tenths:=packet_[4]
	if state==0:
		if foe!=0 or tenths!=0: return {}
	elif state not in [READY,USED] or foe<=0 or tenths<=0 or tenths>(WINDOW/2 if state==READY else USED_TIME/2): return {}
	return {"zone":packet_[1],"state":state,"foe":foe,"seconds":tenths*.1}
