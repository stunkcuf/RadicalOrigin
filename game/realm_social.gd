extends RefCounted
## Ephemeral, server-owned communication, independent from progression
## and unreliable combat snapshots. Sender, zone, position and recipients
## are resolved from authenticated simulation membership, never client data.
const Sim=preload("res://trial_sim.gd")
const Meeting=preload("res://meeting_trail.gd")
const MEET_BUILD=3071
const MEET_CHANNEL=2
const MEET_TEXT="Meet at the Waystation • H to track"
const ZONE=0
const REALM=1
const CHAT=0
const RALLY=1
const MEET=2
const MAX_TEXT=160
const HISTORY=24
const CHAT_LIFETIME=14.0
const PING_LIFETIME=7.0
const CHAT_INTERVAL=850
const CHAT_WINDOW=10000
const CHAT_BURST=4
const PING_INTERVAL=3000
const ZONE_NAMES=["Waystation","Ashglass","Convergence","Heartwood","Tideglass"]
const RALLY_COLOR=Color("#ebbd73")

var messages:Dictionary={}
var pings:Dictionary={}
var rejected:=0
var chats_sent:=0
var pings_sent:=0

# Reject control/format/bidi characters and multiline payloads. Plain Unicode
# text is allowed; presentation uses add_text, not markup parsing.
static func clean(raw:String)->String:
	if raw.length()>MAX_TEXT: return ""
	for i in range(raw.length()):
		var c:=raw.unicode_at(i)
		if c<32 or (c>=127 and c<=159) or c in [0x00ad,0x061c,0x180e,0xfeff] or (c>=0x200b and c<=0x200f) or (c>=0x2028 and c<=0x202e) or (c>=0x2060 and c<=0x206f): return ""
	return raw.strip_edges()

static func zone_of(sim:RefCounted,id:int,realm:bool)->int:
	return sim.zone_of(id) if realm else Sim.TRIAL_ZONE

func reject()->Dictionary:
	rejected+=1
	return {}

func route_chat(sim:RefCounted,id:int,channel:int,raw:String,now:int,realm:bool)->Dictionary:
	if sim==null or not sim.players.has(id) or channel not in [ZONE,REALM] or (channel==REALM and not realm): return reject()
	var body:=clean(raw)
	if body.is_empty(): return reject()
	var history:Array=messages.get(id,[])
	while not history.is_empty() and now-int(history[0])>=CHAT_WINDOW: history.pop_front()
	if history.size()>=CHAT_BURST or (not history.is_empty() and now-int(history.back())<CHAT_INTERVAL): return reject()
	history.append(now)
	messages[id]=history
	var zone:=zone_of(sim,id,realm)
	var recipients:Array=sim.players.keys() if channel==REALM or not realm else sim.zones[zone].players.keys()
	chats_sent+=1
	return {"recipients":recipients,"event":{"kind":CHAT,"channel":channel,"zone":zone,"id":id,"name":sim.players[id].name,"text":body}}

func route_ping(sim:RefCounted,id:int,now:int,realm:bool)->Dictionary:
	if sim==null or not sim.players.has(id): return reject()
	var p:Dictionary=sim.players[id]
	if p.hp<=0 or p.travel_lock>.05 or (pings.has(id) and now-int(pings[id])<PING_INTERVAL): return reject()
	var pos:Vector3=p.p
	if not pos.is_finite(): return reject()
	pings[id]=now
	var zone:=zone_of(sim,id,realm)
	pings_sent+=1
	return {"recipients":sim.zones[zone].players.keys() if realm else sim.players.keys(),"event":{"kind":RALLY,"channel":ZONE,"zone":zone,"id":id,"name":p.name,"p":pos}}

# One fixed public destination, not a cross-zone location disclosure.
# An existing chat event lets unpatched clients understand the invitation.
func route_meet(sim:RefCounted,id:int,raw:String,now:int,realm:bool)->Dictionary:
	if not realm or not raw.is_empty() or sim==null or not sim.players.has(id): return reject()
	var p:Dictionary=sim.players[id]
	if p.hp<=0 or p.travel_lock>.05 or (pings.has(id) and now-int(pings[id])<PING_INTERVAL): return reject()
	pings[id]=now
	var base:={"channel":REALM,"zone":Sim.HUB_ZONE,"id":id,"name":p.name}
	var event:=base.duplicate()
	event.merge({"kind":MEET,"p":Meeting.HOME})
	var fallback:=base.duplicate()
	fallback.merge({"kind":CHAT,"text":MEET_TEXT})
	return {"recipients":sim.players.keys(),"event":event,"fallback":fallback}

func remove(id:int):
	messages.erase(id)
	pings.erase(id)

static func valid_event(event:Dictionary,realm:bool)->bool:
	if not event.get("kind") is int or not event.get("channel") is int or not event.get("zone") is int or not event.get("id") is int or not event.get("name") is String: return false
	if event.kind not in [CHAT,RALLY,MEET] or event.channel not in [ZONE,REALM] or event.zone<0 or event.zone>=ZONE_NAMES.size() or event.id<=0 or event.name!=Sim.clean_name(event.name): return false
	if not realm and (event.channel!=ZONE or event.zone!=Sim.TRIAL_ZONE): return false
	if event.kind==CHAT:
		return event.get("text") is String and not clean(event.text).is_empty() and clean(event.text)==event.text
	if event.kind==MEET:
		return realm and event.channel==REALM and event.zone==Sim.HUB_ZONE and event.get("p") is Vector3 and event.p==Meeting.HOME
	if event.channel!=ZONE or not event.get("p") is Vector3: return false
	var pos:Vector3=event.p
	var bounds:=Sim.Land.Wild.EXTENT if event.zone==Sim.HUB_ZONE else Vector2(32,36)
	return pos.is_finite() and absf(pos.x-(Sim.Land.Wild.CENTER.x if event.zone==Sim.HUB_ZONE else 0.0))<=bounds.x and absf(pos.z-(Sim.Land.Wild.CENTER.z if event.zone==Sim.HUB_ZONE else 0.0))<=bounds.y and absf(pos.y)<=.01

static func caption(event:Dictionary,realm:bool)->String:
	return "Realm" if event.channel==REALM else ZONE_NAMES[event.zone] if realm else "Party"
