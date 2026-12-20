extends RefCounted
## Independently forged variations of the class weapon. Existing earned tier
## is always retained. Recovery builds preserve ownership but pause choices.
const BUILD=3051
const Release=preload("res://release_info.gd")
const Weapon=preload("res://realm_weapon.gd")
const FEATURE=370261
const FIRST_ACTION=370262
const EMPTY=[0,0]
const NAMES=["Balanced","Duelist","Channeler"]
const COLORS=[Color("#c4c7ce"),Color("#f3a45a"),Color("#bda5ff")]
const COST=[0,3,3]
const RESIN=[0,2,2]
const BASIC=[1.,1.12,.88]
const SIGNATURE=[1.,.88,1.12]

static func enabled()->bool:
	return Release.BUILD>=BUILD

static func integer(n:Variant,limit:int)->bool:
	return (n is int or n is float) and is_finite(float(n)) and n==int(n) and n>=0 and n<=limit

static func owns(mask:int,item:int)->bool:
	return item==0 or (item in [1,2] and (mask&(1<<(item-1)))!=0)

static func valid(a:Variant)->bool:
	return a is Array and a.size()==2 and integer(a[0],3) and integer(a[1],2) and owns(int(a[0]),int(a[1]))

static func current(p:Dictionary)->int:
	var a:Variant=p.get("weapon_choice",EMPTY)
	return int(a[1]) if enabled() and valid(a) else 0

static func factor(p:Dictionary,ability:int)->float:
	return BASIC[current(p)] if ability==1 else SIGNATURE[current(p)] if ability==2 else 1.

static func can_craft(p:Dictionary,stock:Array,item:int)->bool:
	return item in [1,2] and Weapon.tier(p)>=1 and int(p.get("aether",0))>=COST[item] and stock.size()==3 and stock[1]>=RESIN[item]

static func is_action(code:int)->bool:
	return code>=FIRST_ACTION and code<=FIRST_ACTION+2

static func change(p:Dictionary,item:int)->bool:
	if not enabled() or item not in [0,1,2] or not valid(p.get("weapon_choice")) or item==current(p): return false
	if not owns(p.weapon_choice[0],item):
		if not can_craft(p,p.supplies,item): return false
		p.aether-=COST[item]
		p.supplies[1]-=RESIN[item]
		p.weapon_choice[0]|=1<<(item-1)
	p.weapon_choice[1]=item
	return true

static func packet(zone:int,roster:Dictionary,id:int)->PackedInt32Array:
	var a:Array=roster[id].weapon_choice
	var out:=PackedInt32Array([FEATURE,zone,a[0],roster.size()])
	for other in roster: out.append_array(PackedInt32Array([other,current(roster[other])]))
	return out

static func read(data:PackedInt32Array,id:int)->Dictionary:
	if data.size()<6 or data[0]!=FEATURE or data[1]<0 or data[1]>4 or data[2]<0 or data[2]>3 or data[3]<1 or data[3]>8 or data.size()!=4+2*data[3]: return {}
	var roster:Dictionary={}
	for i in range(4,data.size(),2):
		if data[i]<=0 or roster.has(data[i]) or data[i+1]<0 or data[i+1]>2: return {}
		roster[data[i]]=data[i+1]
	if not roster.has(id) or not valid([data[2],roster[id]]): return {}
	return {"zone":data[1],"mask":data[2],"roster":roster}
