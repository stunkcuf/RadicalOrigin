extends RefCounted
## Durable per-region campaign ledger. Active fields are retained for compatibility
## with the existing combat, gathering and quest systems and older saves.
const Lore=preload("res://lore.gd")
const TOTAL=7

static func ids(raw:Variant,limit:int)->Array:
	var result:Array=[]
	if raw is Array:
		for v in raw:
			if (v is int or v is float) and int(v)==v and int(v)>=0 and int(v)<limit and not int(v) in result:
				result.append(int(v))
	return result

static func empty()->Dictionary:
	return {"collected":[],"defeated":[],"caches":[]}

static func complete(index:int,cache_ids: Array)->Dictionary:
	return {"collected":[0,1,2],"defeated":range(int(Lore.REGIONS[index].count)),"caches":cache_ids.duplicate()}

static func snapshot(state:Dictionary)->Dictionary:
	var index:int=int(state.region)
	var count:int=int(Lore.REGIONS[index].count)
	var defeated:=ids(state.get("defeated",[]),count)
	# Older saves tracked a count, not identities; reproduce their spawn behavior.
	if defeated.size()!=int(state.kills): defeated=range(clampi(int(state.kills),0,count))
	return {"collected":ids(state.get("collected",[]),3),"defeated":defeated,"caches":ids(state.get("caches",[]),2)}

static func apply(state:Dictionary,record:Dictionary):
	state.collected=record.collected.duplicate()
	state.defeated=record.defeated.duplicate()
	state.caches=record.caches.duplicate()
	state.found=state.collected.size()
	state.kills=state.defeated.size()

static func initialize(state:Dictionary):
	if state.has("region_progress"): return
	var current:int=int(state.region)
	var table:Dictionary={}
	var cleared:=ids(state.get("cleared_regions",[]),TOTAL)
	# An older campaign could only reach a region by clearing every preceding
	# gate. Old cache IDs existed only for the current region: suppress historical
	# caches rather than risk awarding the same loot a second time.
	for i in range(current):
		table[str(i)]=complete(i,[0,1])
		if not i in cleared: cleared.append(i)
	table[str(current)]=snapshot(state)
	if current==TOTAL-1 and int(state.get("ending",-1))>=0 and state.found==3 and state.kills==Lore.REGIONS[current].count and not current in cleared:
		cleared.append(current)
	state.region_progress=table
	state.frontier=current
	state.cleared_regions=cleared
	apply(state,table[str(current)])

static func normalize_save(state:Dictionary)->bool:
	if not state.has("region_progress"):
		if state.has("visited"): return false
		initialize(state)
		return true
	var raw:Variant=state.region_progress
	var boundary:Variant=state.get("frontier",-1)
	if not raw is Dictionary or not (boundary is int or boundary is float): return false
	var frontier:int=int(boundary)
	if frontier!=boundary or frontier<int(state.region) or frontier>=TOTAL: return false
	var normalized:Dictionary={}
	var route:=range(frontier+1)
	if state.has("visited"):
		route=ids(state.visited,TOTAL)
		if not state.visited is Array or route.size()!=state.visited.size() or not state.region in route or not frontier in route or route.max()!=frontier or route.size()!=raw.size(): return false
		state.visited=route
	for i in route:
		var r:Variant=raw.get(str(i))
		if not r is Dictionary: return false
		var record:Dictionary={}
		for key in ["collected","defeated","caches"]:
			var limit:int=3 if key=="collected" else int(Lore.REGIONS[i].count) if key=="defeated" else 2
			var source:Variant=r.get(key)
			if not source is Array: return false
			var values:=ids(source,limit)
			if values.size()!=source.size(): return false
			record[key]=values
		if not state.has("visited") and i<frontier and (record.collected.size()!=3 or record.defeated.size()!=Lore.REGIONS[i].count): return false
		normalized[str(i)]=record
	var current:Dictionary=normalized[str(state.region)]
	# Save is atomic: active values and stored snapshot must agree. Reject damaged
	# ledgers instead of treating an already rewarded zone as fresh.
	if current.collected.size()!=int(state.found) or current.defeated.size()!=int(state.kills): return false
	if current.collected!=ids(state.collected,3) or current.caches!=ids(state.get("caches",[]),2): return false
	if current.defeated!=ids(state.get("defeated",[]),int(Lore.REGIONS[state.region].count)): return false
	state.region_progress=normalized
	state.frontier=frontier
	var cleared:=ids(state.get("cleared_regions",[]),TOTAL)
	if state.has("visited"):
		for i in cleared:
			if not i in route: return false
			var saved:Dictionary=normalized[str(i)]
			if saved.collected.size()!=3 or saved.defeated.size()!=Lore.REGIONS[i].count: return false
	else:
		for i in range(frontier):
			if not i in cleared: cleared.append(i)
	state.cleared_regions=cleared
	apply(state,current)
	return true

static func track(state:Dictionary):
	initialize(state)
	state.region_progress[str(state.region)]=snapshot(state)

static func record(state:Dictionary,index:int)->Dictionary:
	if index==int(state.region): return snapshot(state)
	var table:Dictionary=state.get("region_progress",{})
	return table.get(str(index),empty()).duplicate(true)

static func frontier(state:Dictionary)->int:
	return int(state.get("frontier",state.region))

static func unlocked(state:Dictionary,index:int)->bool:
	return index in state.visited if state.has("visited") else index>=0 and index<=frontier(state)

static func cleared(state:Dictionary,index:int)->bool:
	return (not state.has("visited") and index<frontier(state)) or index in state.get("cleared_regions",[])

static func discover(state:Dictionary,index:int):
	initialize(state)
	if not state.has("visited"): state.visited=range(frontier(state)+1)
	if index in state.visited or index<0 or index>=TOTAL: return
	state.visited.append(index)
	state.frontier=maxi(index,frontier(state))
	state.region_progress[str(index)]=empty()

static func move_to(state:Dictionary,index:int)->bool:
	if not unlocked(state,index) or index==int(state.region): return false
	track(state)
	var destination:=record(state,index)
	state.region=index
	apply(state,destination)
	return true
