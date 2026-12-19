extends RefCounted
## Original independent field supplies. Stack templates are not unique gear.
const FEATURE=370191
const BREW=16
const DRINK=17
const LIMITS=[99,99,20]
const NAMES=["Dawnleaf","Sunresin","Wayfarer tonic"]
const COLORS=[Color("#91d775"),Color("#ffd18b"),Color("#7ce7da")]
const EMPTY=[0,0,0]
const COST=[2,1]
const HEAL=65.
const RECOVERY=12.

static func valid(stock:Variant)->bool:
	if not stock is Array or stock.size()!=3: return false
	for i in range(3):
		var v:Variant=stock[i]
		if not (v is int or v is float) or not is_finite(float(v)) or v!=int(v) or v<0 or v>LIMITS[i]: return false
	return true

static func can_brew(stock:Array)->bool:
	return valid(stock) and stock[0]>=COST[0] and stock[1]>=COST[1] and stock[2]<LIMITS[2]

static func change(stock:Array,op:String)->bool:
	if not valid(stock): return false
	match op:
		"gather_dawnleaf","gather_sunresin":
			var i:=int(op=="gather_sunresin")
			if stock[i]>=LIMITS[i]: return false
			stock[i]+=1
		"recover_tonic":
			if stock[2]>=LIMITS[2]: return false
			stock[2]+=1
		"brew_tonic":
			if not can_brew(stock): return false
			stock[0]-=COST[0]
			stock[1]-=COST[1]
			stock[2]+=1
		"drink_tonic":
			if stock[2]<=0: return false
			stock[2]-=1
		_: return false
	return true
