extends RefCounted
## Resource ledger and recipe transactions. Existing campaign saves need no migration.
const MATERIALS = ["ore","herb","crystal"]
const MATERIAL_NAMES = {"ore":"Ironroot Ore","herb":"Dawnleaf","crystal":"Echo Quartz"}
const PREFIX = ["Shoreforged","Gaian","Relayspun","Duskweave","Astral","Mitpal","Prime"]
const NODE_COUNT = 9
const BAG_LIMIT = 50
const BLUEPRINTS = [
	{"id":"weapon","slot":"Weapon","suffix":"Edge","cost":{"ore":3,"crystal":2},"fee":6},
	{"id":"armor","slot":"Armor","suffix":"Aegis","cost":{"ore":3,"herb":2},"fee":6},
	{"id":"focus","slot":"Focus","suffix":"Conduit","cost":{"crystal":3,"herb":2},"fee":6},
	{"id":"tonic","slot":"","suffix":"Dawnleaf Tonic ×2","cost":{"herb":2,"crystal":1},"fee":4}
]

static func kind(id:int)->String:
	return MATERIALS[posmod(id,MATERIALS.size())]

static func count(state:Dictionary,id:String)->int:
	var materials:Variant=state.get("materials",{})
	if not materials is Dictionary: return 0
	return maxi(0,int(materials.get(id,0)))

static func tonic_count(state:Dictionary)->int:
	return maxi(0,int(state.get("tonics",0)))

static func gathered(state:Dictionary,region:int)->Array:
	var sites:Variant=state.get("gathered_sites",{})
	if not sites is Dictionary: return []
	var result:Variant=sites.get(str(region),[])
	var ids:Array=[]
	if result is Array:
		for value in result:
			if (value is int or value is float) and int(value)==value and int(value)>=0 and int(value)<NODE_COUNT and not int(value) in ids:
				ids.append(int(value))
	return ids

static func gather(state:Dictionary,region:int,id:int)->bool:
	if region!=int(state.get("region",-1)) or id<0 or id>=NODE_COUNT: return false
	var prior:=gathered(state,region)
	if id in prior: return false
	var sites:Variant=state.get("gathered_sites",{})
	var ledger:Dictionary=sites.duplicate(true) if sites is Dictionary else {}
	prior.append(id)
	ledger[str(region)]=prior
	var held:Variant=state.get("materials",{})
	var mats:Dictionary=held.duplicate(true) if held is Dictionary else {}
	var resource:=kind(id)
	mats[resource]=count(state,resource)+2
	state.materials=mats
	state.gathered_sites=ledger
	return true

static func survey_done(state:Dictionary,region:int)->bool:
	var surveyed:Variant=state.get("survey_claimed",[])
	if surveyed is Array:
		for value in surveyed:
			if (value is int or value is float) and int(value)==region: return true
	return false

static func survey_ready(state:Dictionary,region:int)->bool:
	if survey_done(state,region): return false
	var kinds:Dictionary={}
	for id in gathered(state,region):
		if int(id)>=0 and int(id)<NODE_COUNT: kinds[kind(int(id))]=true
	return kinds.size()==MATERIALS.size()

static func claim_survey(state:Dictionary,region:int)->bool:
	if region!=int(state.get("region",-1)) or not survey_ready(state,region): return false
	var prior:Variant=state.get("survey_claimed",[])
	var claimed:Array=prior.duplicate() if prior is Array else []
	claimed.append(region)
	state.survey_claimed=claimed
	state.gold=int(state.get("gold",0))+18+region*5
	return true

static func restoration_discount(state:Dictionary,region:int)->int:
	var table:Variant=state.get("restoration",{})
	if not table is Dictionary: return 0
	var r:Variant=table.get(str(region),{})
	return 2 if r is Dictionary and int(r.get("tier",0)) in [2,3] else 0

static func recipe(id:String,region:int,discount:=0)->Dictionary:
	if region<0 or region>=PREFIX.size(): return {}
	for bp in BLUEPRINTS:
		if bp.id==id:
			var r:Dictionary=bp.duplicate(true)
			r.name=bp.suffix if bp.id=="tonic" else PREFIX[region]+" "+bp.suffix
			r.power=0 if bp.id=="tonic" else 4+region*3
			r.fee=maxi(1,int(bp.fee)+2*region-clampi(discount,0,2))
			return r
	return {}

static func blocked_reason(state:Dictionary,r:Dictionary)->String:
	if r.is_empty(): return "Unknown recipe"
	if int(state.get("gold",0))<int(r.fee): return "Not enough gold"
	if r.slot!="" and state.get("inventory",[]).size()>=BAG_LIMIT: return "Pack full"
	for id in r.cost:
		if count(state,id)<int(r.cost[id]): return "Missing "+MATERIAL_NAMES[id]
	return ""

static func craft(state:Dictionary,id:String,region:int)->bool:
	if region!=int(state.get("region",-1)): return false
	var r:=recipe(id,region,restoration_discount(state,region))
	if not blocked_reason(state,r).is_empty(): return false
	var held:Variant=state.get("materials",{})
	var mats:Dictionary=held.duplicate(true) if held is Dictionary else {}
	for k in r.cost: mats[k]=count(state,k)-int(r.cost[k])
	if r.slot=="":
		state.tonics=tonic_count(state)+2
	else:
		var bag:Array=state.get("inventory",[]).duplicate(true)
		bag.append({"name":r.name,"slot":r.slot,"power":r.power,"quality":"Crafted"})
		state.inventory=bag
	state.materials=mats
	state.gold=int(state.get("gold",0))-int(r.fee)
	return true
