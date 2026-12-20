extends RefCounted
## Optional private, reliable combat receipts. They report authority outcomes;
## nothing here grants damage, a reward, a target or permission to attack.
const BUILD=3043
const FEATURE=370242
const DAMAGE=0
const CAST=1
const COOLDOWN=2
const RANGE=3
const COVER=4
const NO_TARGET=5
const SAFE=6
const UNAVAILABLE=7
const DOWNED=8
const MAX_SEQUENCE=2147483647
const MAX_DAMAGE_TENTHS=1000000
const MAX_HITS=128

static func packet(zone:int,sequence:int,skill:int,result:int,damage:float,hits:int,kills:int)->PackedInt32Array:
	return PackedInt32Array([FEATURE,zone,sequence,skill,result,clampi(roundi(damage*10.),0,MAX_DAMAGE_TENTHS),clampi(hits,0,MAX_HITS),clampi(kills,0,MAX_HITS)])

static func read(p:PackedInt32Array)->Dictionary:
	if p.size()!=8 or p[0]!=FEATURE or p[1]<0 or p[1]>4 or p[2]<1 or p[2]>MAX_SEQUENCE or p[3] not in [1,2,preload("res://realm_combat_kit.gd").ALTERNATE] or p[4]<DAMAGE or p[4]>DOWNED or p[5]<0 or p[5]>MAX_DAMAGE_TENTHS or p[6]<0 or p[6]>MAX_HITS or p[7]<0 or p[7]>p[6]: return {}
	if p[4]==DAMAGE:
		if p[5]<=0 or p[6]<=0: return {}
	elif p[5]!=0 or p[6]!=0 or p[7]!=0: return {}
	return {"zone":p[1],"sequence":p[2],"skill":p[3],"result":p[4],"damage":float(p[5])*.1,"hits":p[6],"kills":p[7]}

static func reason(result:int)->String:
	match result:
		COOLDOWN: return "Recharging"
		RANGE: return "Move closer"
		COVER: return "Line blocked • move around cover"
		NO_TARGET: return "No target • click or Tab"
		SAFE: return "Protected area • leave camp"
		DOWNED: return "Cannot attack while downed"
		_: return "Attack unavailable"

static func text_for(r:Dictionary,ability:String)->String:
	if r.result==DAMAGE:
		var amount:float=r.damage
		var display:="%d"%roundi(amount) if is_equal_approx(amount,roundf(amount)) else "%.1f"%amount
		var line:="%s • %s damage"%[ability,display]
		if r.hits>1: line+=" • %d hits"%r.hits
		if r.kills>0: line+=" • %d defeated"%r.kills
		return line
	if r.result==CAST: return ability+" • Cast complete"
	return ability+" • "+reason(r.result)
