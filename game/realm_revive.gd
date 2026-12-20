extends RefCounted
## Explicit rescue uses the existing reliable action RPC (64-bit GDScript int).
## Keep the full peer ID and never fall back to a quest, travel or another ally.
const BUILD=3070
const BASE=4294967296
const MAX_PEER=2147483647
const REACH=3.0
const PHASES=["outpost","wilds","wave","alignment","shield","intermission","frontier","reservoir"]

static func encode(peer_id:int)->int:
	return BASE+peer_id if peer_id>0 and peer_id<=MAX_PEER else 0

static func decode(code:int)->int:
	return code-BASE if code>BASE and code<=BASE+MAX_PEER else 0

static func eligible(me:Dictionary,ally:Dictionary,clear:Callable)->bool:
	if me.is_empty() or ally.is_empty() or me.id==ally.id or encode(int(ally.id))==0: return false
	if me.hp<=0 or ally.hp>0 or me.get("travel_lock",0.)>0.05 or ally.get("travel_lock",0.)>0.05: return false
	return me.p.is_finite() and ally.p.is_finite() and me.p.distance_to(ally.p)<=REACH and bool(clear.call(me.p,ally.p))

static func nearest(me:Dictionary,players:Dictionary,clear:Callable)->Dictionary:
	var best:Dictionary={}
	var distance:=INF
	for ally in players.values():
		if not eligible(me,ally,clear): continue
		var next:float=me.p.distance_squared_to(ally.p)
		if best.is_empty() or next<distance or (next==distance and int(ally.id)<int(best.id)):
			best=ally
			distance=next
	return best
