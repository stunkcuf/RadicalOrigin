extends RefCounted
## Realm-only, durable experience and three independently trained combat perks.
## The wire feature is optional; old clients ignore it and old hosts cannot
## award levels or accept training. All XP and ranks originate on the server.
const FEATURE=370231
const FIRST_ACTION=370232
const MAX_LEVEL=20
const MAX_XP=19000
const MAX_RANK=7
const EMPTY=[0,0,0,0]
const NAMES=["Weapon mastery","Signature mastery","Evasion mastery"]
const EFFECTS=["+3% basic damage per rank","−4% signature cooldown per rank","−4% dodge cooldown per rank"]

static func threshold(lvl:int)->int:
	return 50*lvl*(lvl-1)

static func level(xp:int)->int:
	var result:=1
	while result<MAX_LEVEL and xp>=threshold(result+1): result+=1
	return result

static func points(data:Array)->int:
	return level(int(data[0]))-1-int(data[1])-int(data[2])-int(data[3])

static func valid(data:Variant)->bool:
	if not data is Array or data.size()!=4: return false
	for i in range(4):
		var v:Variant=data[i]
		if not (v is int or v is float) or not is_finite(float(v)) or float(v)<0 or float(v)>(MAX_XP if i==0 else MAX_RANK) or v!=int(v): return false
	return points(data)>=0

static func earn(data:Array,amount:int):
	data[0]=mini(MAX_XP,int(data[0])+maxi(0,amount))

static func reward(op:String)->int:
	match op:
		"hunt": return 25
		"champion": return 50
		"champion_link": return 75
		"deliver": return 50
		"craft": return 15
		"brew_tonic": return 10
		_: return 75 if op.begins_with("story_") and op.ends_with("_2048") else 0

static func can_train(data:Array,index:int)->bool:
	return valid(data) and index>=0 and index<3 and points(data)>0 and int(data[index+1])<MAX_RANK

static func train(data:Array,index:int)->bool:
	if not can_train(data,index): return false
	data[index+1]+=1
	return true

static func is_action(code:int)->bool:
	return code>=FIRST_ACTION and code<FIRST_ACTION+3

static func packet(data:Array)->PackedInt32Array:
	return PackedInt32Array([FEATURE,int(data[0]),int(data[1]),int(data[2]),int(data[3])])

static func read(raw:PackedInt32Array)->Array:
	if raw.size()!=5 or raw[0]!=FEATURE: return []
	var data:Array=Array(raw.slice(1))
	return data if valid(data) else []

static func factor(data:Array,index:int)->float:
	return 1.0+float(data[index+1])*(.03 if index==0 else -.04)
