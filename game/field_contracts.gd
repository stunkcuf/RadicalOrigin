extends RefCounted
## Optional regional contracts. Legacy saves read as available. Only accepted,
## durable milestones and claimed rewards enter the save; live encounters do not.
const COLOR=Color("#a9c7ff")
const TURN_IN_COLOR=Color("#f4d580")
const GIVER_POS=Vector3(-8,0,33)
const JOBS=[
	{"id":"lost","title":"A Light to Lead Them","short":"Lead the survivor","giver":"Tidewatch Scout","mode":"escort",
	"story":"A reincarnate has woken beyond the refuge without a name or a weapon. Find them on the causeway and walk beside them back through Tidewatch's gate.",
	"hint":"Follow the road back through the refuge gate. The survivor will keep pace; if you get too far apart, return to their blue marker.",
	"sites":[{"name":"Lost Reincarnate","p":Vector3(0,0,2),"action":"Lead the survivor","result":"I can see the refuge. Please stay close."}],
	"gold":32,"xp":55,"tonics":0},
	{"id":"heartwood","title":"The Heartwood Wards","short":"Awaken the wards","giver":"Grove Tender","mode":"visit",
	"story":"The corruption has silenced the old living wards. The forest is still alive beneath its wounds. Wake three rootstones to restore the grove's song.",
	"hint":"Follow the blue diamond marks. Awaken the rootstones in any order.",
	"sites":[{"name":"Dawn Rootstone","p":Vector3(-12,0,13),"action":"Awaken rootstone","result":"Dawn roots answer with new growth."},
	{"name":"Heartwood Rootstone","p":Vector3(12,0,-15),"action":"Awaken rootstone","result":"A heartbeat returns to the ancient grove."},
	{"name":"Twilight Rootstone","p":Vector3(-12,0,-28),"action":"Awaken rootstone","result":"The twilight roots remember the way home."}],
	"gold":40,"xp":70,"tonics":0},
	{"id":"circuit","title":"The Broken Circuit","short":"Align the circuit","giver":"Relay Engineer","mode":"order",
	"story":"The northern relays still carry the old Order's commands. A damaged local circuit is leaking energy. Reconnect the three terminals in the proper sequence.",
	"hint":"Ground first. Source second. Return last. Activating the wrong terminal leaves the circuit unchanged.",
	"order":[1,2,0],
	"sites":[{"name":"Return Terminal","p":Vector3(-12,0,10),"action":"Align return","result":"Return path locked. The circuit is stable."},
	{"name":"Ground Terminal","p":Vector3(12,0,-15),"action":"Align ground","result":"Ground established. Activate the source."},
	{"name":"Source Terminal","p":Vector3(-12,0,-28),"action":"Align source","result":"Source connected. Close the return path."}],
	"gold":48,"xp":85,"tonics":1},
	{"id":"names","title":"Names in the Dust","short":"Remember the lost","giver":"Keeper of Names","mode":"visit",
	"story":"The Eternal Order stripped these memories of their names. Three remembrance stones remain in the wastes. Hear and preserve the voices before the dusk takes them.",
	"hint":"Listen at all three remembrance stones. Each holds a different fragment of life before the fracture.",
	"sites":[{"name":"Stone of Hearths","p":Vector3(11,0,13),"action":"Hear the memory","result":"A baker remembers setting a place for a child who never returned."},
	{"name":"Stone of Oaths","p":Vector3(-12,0,-16),"action":"Hear the memory","result":"A guardian remembers refusing to surrender a soul to the Order."},
	{"name":"Stone of Rain","p":Vector3(12,0,-29),"action":"Hear the memory","result":"A traveler remembers rain in a world before the light."}],
	"gold":58,"xp":100,"tonics":0},
	{"id":"lumen","title":"Hold the Lumen","short":"Defend the resonator","giver":"Lumina Custodian","mode":"defend",
	"story":"A luminous resonator keeps wandering souls from breaking apart. Its damaged ward draws hostile astral echoes. Restart it, then survive both waves while it stabilizes.",
	"hint":"Stay within the marked defense area. Defeat both waves. Leaving the area or reawakening resets the encounter, not the accepted contract.",
	"sites":[{"name":"Lumen Resonator","p":Vector3(14,0,10),"action":"Start the ward","result":"Resonator online. Protect the light."}],
	"gold":75,"xp":130,"tonics":2},
	{"id":"bridge","title":"The Bridgeward Supply","short":"Deliver supplies","giver":"Bridge Quartermaster","mode":"deliver",
	"story":"The Spirit-Bound Shamans are rebuilding the route to Sanctum Prime. Carry the quartermaster's provision bundles to the two isolated bridgeward stations.",
	"hint":"The bundles are quest supplies, not your inventory. Deliver both to complete the contract.",
	"sites":[{"name":"Western Supply Cairn","p":Vector3(-12,0,9),"action":"Deliver provisions","result":"The western builders have their supplies."},
	{"name":"Bridgeward Depot","p":Vector3(12,0,-25),"action":"Deliver provisions","result":"The bridgeward depot is stocked."}],
	"gold":70,"xp":115,"tonics":1},
	{"id":"prime","title":"Silence the Overloads","short":"Stabilize the core","giver":"Threshold Technician","mode":"defend",
	"story":"A rogue capacitor continues to broadcast the Order's commands. Reboot it and withstand the last two waves of malfunctioning constructs. The Warden is a separate threat.",
	"hint":"Stay within the marked defense area until both waves are defeated. Contract constructs do not count as campaign guardians.",
	"sites":[{"name":"Prime Capacitor","p":Vector3(-14,0,10),"action":"Reboot capacitor","result":"Rebooting. Rogue constructs inbound."}],
	"gold":100,"xp":170,"tonics":2}
]

static func job(region:int)->Dictionary:
	return JOBS[region] if region>=0 and region<JOBS.size() else {}

static func sites(region:int)->Array:
	return job(region).get("sites",[])

static func reserve_radius(region:int)->float:
	return 8.7 if job(region).get("mode")=="defend" else 4.3

static func record(state:Dictionary,region:int)->Dictionary:
	var q:=job(region)
	if q.is_empty(): return {"status":"available","steps":[]}
	var table:Variant=state.get("field_contracts",{})
	var raw:Variant=table.get(q.id,{}) if table is Dictionary else {}
	if not raw is Dictionary: return {"status":"available","steps":[]}
	var status:String=str(raw.get("status","available"))
	if not status in ["active","ready","done"]: return {"status":"available","steps":[]}
	var steps:Array=[]
	var values:Variant=raw.get("steps",[])
	if values is Array:
		for v in values:
			if (v is int or v is float) and int(v)==v and int(v)>=0 and int(v)<q.sites.size() and not int(v) in steps:
				steps.append(int(v))
	return {"status":status,"steps":steps}

static func write_record(state:Dictionary,region:int,data:Dictionary):
	var old:Variant=state.get("field_contracts",{})
	var table:Dictionary=old.duplicate(true) if old is Dictionary else {}
	table[job(region).id]=data.duplicate(true)
	state.field_contracts=table

static func accept(state:Dictionary,region:int)->bool:
	if job(region).is_empty() or int(state.get("region",-1))!=region or record(state,region).status!="available": return false
	write_record(state,region,{"status":"active","steps":[]})
	return true

static func visit(state:Dictionary,region:int,id:int)->bool:
	var q:=job(region)
	if q.is_empty() or int(state.get("region",-1))!=region or not q.mode in ["visit","order","deliver"] or id<0 or id>=q.sites.size(): return false
	var r:=record(state,region)
	if r.status!="active" or id in r.steps or r.steps.size()>=q.sites.size(): return false
	if q.mode=="order" and int(q.order[r.steps.size()])!=id: return false
	r.steps.append(id)
	if r.steps.size()==q.sites.size(): r.status="ready"
	write_record(state,region,r)
	return true

static func complete_event(state:Dictionary,region:int,mode:String)->bool:
	if int(state.get("region",-1))!=region or not mode in ["escort","defend"] or job(region).get("mode")!=mode or record(state,region).status!="active": return false
	write_record(state,region,{"status":"ready","steps":[0]})
	return true

static func claim(state:Dictionary,region:int)->Dictionary:
	var q:=job(region)
	var r:=record(state,region)
	if q.is_empty() or int(state.get("region",-1))!=region or r.status!="ready": return {}
	r.status="done"
	write_record(state,region,r)
	state.gold=int(state.get("gold",0))+int(q.gold)
	if int(q.tonics)>0: state.tonics=maxi(0,int(state.get("tonics",0)))+int(q.tonics)
	return {"gold":q.gold,"xp":q.xp,"tonics":q.tonics}

static func summary(state:Dictionary,region:int)->String:
	var q:=job(region)
	var r:=record(state,region)
	match String(r.status):
		"available": return "Available at "+q.giver
		"ready": return "Return to "+q.giver
		"done": return "Reward claimed"
	if q.mode=="escort": return "Bring survivor to safety"
	if q.mode=="defend": return "Defeat both waves"
	return "%d / %d complete"%[r.steps.size(),q.sites.size()]
