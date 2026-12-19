extends RefCounted
## Original personal relic loadout and server-owned crafting economy.
## Clear counters stay lifetime records; only earned Aether is spent.
const MAX_AETHER=999999
const NONE=0
const BULWARK=1
const PRISM=2
const HEARTROOT=3
const ALL=7
const ITEMS=[
	{},
	{"name":"Lumen Bulwark","cost":2,"effect":"+24 maximum HP","source":"An alloy shield woven from Lumenstone.","color":Color("#82d9ee")},
	{"name":"Stormglass Prism","cost":3,"effect":"+12% damage","source":"A prismatic shard that focuses resonance.","color":Color("#e7b37d")},
	{"name":"Heartroot Charm","cost":2,"effect":"Strengthens your class sustain action","source":"A living seed bound in brass.","color":Color("#a6e3a4")}
]
const FIRST_ACTION=6
const STOW_ACTION=9
# Additive reliable capability packet; older clients ignore it, while
# newer clients keep forge-only behavior on old realms.
const BUILD=3042
const SAFETY_FEATURE=370241

static func safety_packet(safe:bool)->PackedInt32Array:
	return PackedInt32Array([SAFETY_FEATURE,int(safe)])

static func read_safety(packet:PackedInt32Array)->int:
	return packet[1] if packet.size()==2 and packet[0]==SAFETY_FEATURE and packet[1] in [0,1] else -1

static func owns(mask:int,item:int)->bool:
	return item>=BULWARK and item<=HEARTROOT and (mask&(1<<(item-1)))!=0

static func valid(mask:int,item:int)->bool:
	return mask>=0 and mask<=ALL and (item==NONE or owns(mask,item))

static func cost(item:int)->int:
	return int(ITEMS[item].cost) if item in [BULWARK,PRISM,HEARTROOT] else 0

static func health(item:int)->int:
	return 24 if item==BULWARK else 0

static func damage(item:int)->int:
	return 12 if item==PRISM else 0

static func recovery(item:int)->int:
	return 12 if item==HEARTROOT else 0

static func is_action(code:int)->bool:
	return code>=FIRST_ACTION and code<=STOW_ACTION

static func action_item(code:int)->int:
	return NONE if code==STOW_ACTION else code-FIRST_ACTION+1

static func action_code(item:int)->int:
	return STOW_ACTION if item==NONE else FIRST_ACTION+item-1

static func reward(field:String)->int:
	match field:
		"clears","tidal": return 3
		"expeditions","heartwood": return 2
		"commissions": return 1
	return 0

static func legacy_balance(p:Dictionary)->int:
	return mini(MAX_AETHER,int(p.clears)*reward("clears")+int(p.commissions)*reward("commissions")+int(p.expeditions)*reward("expeditions")+int(p.heartwood)*reward("heartwood"))

# A repeatable commission and Ashglass alone should not unlock the Prism.
# Any chapter reward, survey or advanced combat clear counts. Ownership wins.
static func prism_ready(p:Dictionary,book:Array)->bool:
	if p.clears>0 or p.heartwood>0 or p.tidal>0 or p.atlas==preload("res://realm_atlas.gd").COMPLETE: return true
	for i in range(mini(7,book.size())):
		if int(book[i])&preload("res://realm_story.gd").CLAIM: return true
	return false

# The server derives this operation from a bounded action, never accepts
# a price, owned item, currency, or equipment stat supplied by a client.
static func change(p:Dictionary,item:int)->bool:
	if item<0 or item>HEARTROOT or p.relic==item: return false
	if item!=NONE and not owns(p.relics,item):
		if item==PRISM and not prism_ready(p,p.get("story",[])): return false
		var price:=cost(item)
		if p.aether<price: return false
		p.aether-=price
		p.relics=int(p.relics)|(1<<(item-1))
	p.relic=item
	return true
