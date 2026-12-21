extends RefCounted
## Fixed, compact snapshot wire format. Packed rows keep a full four-player
## three-enemy snapshot below the typical ENet unreliable-packet MTU.
const Survey=preload("res://realm_survey.gd")
const HUB_HEADER=28
const EXPANDED_VIEW_BUILD=3024
const EXPANDED_VIEW_ACTION=370183
const EXPANDED_FOES=6
# Optional negotiated snapshot presentation, no new row fields or state.
const ALTERNATE_POSE_BUILD=3053
const ALTERNATE_POSE_ACTION=370273
const ALTERNATE_VISUAL=6
const EXPANDED_PAGE_BASE=100
const Sim=preload("res://trial_sim.gd")
const Combat=preload("res://enemy_combat.gd")
const PHASES=["lobby","wave","intermission","victory","defeat","alignment","shield","outpost","wilds","wilds_victory","wilds_defeat","frontier","reservoir"]
const SPECIES=["relay","astral","vault","forest","dusk","mitpal","heartwood","shore","tideglass","warden"]
const CASTS=["beam","shock","pulse","lance","vault_crush","vault_lance","vault_pulse","root","spores","charge","howl","hammer","quake","swipe","mire","warden_slam","warden_ray","warden_nova"]

static func visual_action(p:Dictionary,alternate:=false)->int:
	if int(p.action)==ALTERNATE_VISUAL: return ALTERNATE_VISUAL if alternate else 2
	return ALTERNATE_VISUAL if alternate and int(p.action)==2 and p.get("alternate_pose",false) else int(p.action)

# Player rows are identical for recipients in the same simulation frame and
# presentation capability. Only the hub header timers and visible foes differ.
# Never retain these across simulation ticks or share the personal header.
static func roster_rows(frame:Dictionary,alternate:=false)->Array:
	var roster:Array=[]
	for p in frame.players.values():
		roster.append([PackedInt32Array([p.id,p.people,p.style,visual_action(p,alternate),p.action_id,p.hits,p.revives,int(p.ready),p.clears,p.ore,p.seal,int(p.commission_active),p.commissions,p.expeditions,int(p.trial_opted)|(p.routes<<1)|(p.glass<<5),int(p.field_contrib),p.atlas,p.heartwood,p.aether,p.relics,p.relic,p.tidal]),
			PackedFloat32Array([p.p.x,p.p.z,p.yaw,p.hp,p.max_hp,p.basic,p.power,p.heal,p.dodge,p.invuln,p.fx.x,p.fx.z,p.travel_lock]),p.name])
	return roster

static func encode(frame:Dictionary,alternate:=false)->Array:
	return encode_shared(frame,roster_rows(frame,alternate))

static func encode_shared(frame:Dictionary,roster:Array)->Array:
	var header:=PackedInt32Array([int(frame.tick),PHASES.find(frame.phase),int(frame.wave),roundi(float(frame.countdown)*1000),frame.link_required,frame.link_mask,roundi(float(frame.link_progress)*1000),frame.alignments,frame.leader_id,int(frame.realm),frame.award_state,int(frame.hub_fault)])
	# The open world never uses the arena countdown. Keep both hub pages
	# within the datagram budget by using its slot for the current rescue.
	if frame.phase=="outpost": header[3]=frame.get("ray",0)
	for timer in frame.node_cd: header.append(roundi(float(timer)*1000))
	header.append(frame.wild_defeated)
	header.append(frame.wild_attuned)
	for j in range(4): header.append(frame.world_counts[j])
	header.append(int(frame.field_open))
	header.append(int(frame.frontier_state))
	header.append(int(frame.world_counts[4]))
	header.append(int(frame.reservoir_state))
	header.append(int(frame.valve_mask)|(int(frame.guard_mask)<<2))
	header.append(roundi(float(frame.valve_time)*1000))
	var foes:Array=[]
	for e in frame.foes.values():
		var cast:Dictionary=e.cast
		var origin:Vector3=cast.get("origin",Vector3.ZERO)
		var target:Vector3=cast.get("target",Vector3.ZERO)
		foes.append([PackedInt32Array([e.id,10+e.chapter if e.has("chapter") else SPECIES.find(e.profile.id),e.profile.variant,e.sequence,CASTS.find(cast.get("kind",""))]),
			PackedFloat32Array([e.p.x,e.p.z,e.yaw,e.hp,e.max_hp,e.wind,cast.get("duration",0),origin.x,origin.z,target.x,target.z])])
	return [header,roster,foes]

static func hub_pages(packet:Array,expanded:=false)->Array:
	# A packed eight-player hub may exceed the datagram budget. Split hunt
	# guardians across the pages so two independently bounded pages share the exact header.
	# Combat frames, including four active heroes and three casts, remain
	# byte-for-byte in the original one-datagram format.
	if expanded:
		# Two player rows and two foe rows per page; no larger datagrams.
		var count:=maxi(ceili(packet[1].size()/2.),ceili(packet[2].size()/2.))
		var pages:Array=[]
		for i in range(count):
			pages.append([packet[0],packet[1].slice(i*2,i*2+2),EXPANDED_PAGE_BASE+count*10+i,packet[2].slice(i*2,i*2+2)])
		return pages
	if packet[1].size()<=Sim.MAX_PLAYERS: return []
	return [[packet[0],packet[1].slice(0,Sim.MAX_PLAYERS),0,packet[2].slice(0,2)],[packet[0],packet[1].slice(Sim.MAX_PLAYERS),1,packet[2].slice(2)]]

static func finite(values:PackedFloat32Array)->bool:
	for value in values:
		if not is_finite(value): return false
	return true

static func decode(packet:Array,expanded:=false,alternate:=false)->Dictionary:
	if packet.size()!=3 or not packet[0] is PackedInt32Array or not packet[1] is Array or not packet[2] is Array: return {}
	var header:PackedInt32Array=packet[0]
	if header.size()!=HUB_HEADER or header[0]<0 or header[1]<0 or header[1]>=PHASES.size() or header[2]<0 or header[2]>3 or header[3]<0: return {}
	if header[4]<0 or header[4]>Sim.RELAYS.size() or header[5]<0 or header[5]>((1<<header[4])-1) or header[6]<0 or header[6]>roundi(Sim.LINK_TIME*1000) or header[7]<0 or header[7]>2: return {}
	if PHASES[header[1]] not in Sim.RELAY_PHASES and (header[4]!=0 or header[5]!=0 or header[6]!=0): return {}
	if header[8]<0 or header[9]<0 or header[9]>1 or header[10]<0 or header[10]>2 or (header[9]==0 and header[10]!=0): return {}
	if header[11]<0 or header[11]>1 or (header[9]==0 and (header[11]!=0 or PHASES[header[1]] in ["outpost","wilds","wilds_victory","wilds_defeat","frontier","reservoir"])): return {}
	var node_cd:Array[float]=[]
	for j in range(12,16):
		if header[j]<0 or header[j]>roundi(Sim.NODE_REGEN*1000): return {}
		node_cd.append(float(header[j])*.001)
	var phase:String=PHASES[header[1]]
	var ray:=header[3] if phase=="outpost" else 0
	if not Sim.RayEvent.valid(ray): return {}
	if header[16]<0 or header[16]>7 or header[17]<0 or header[17]>7 or (header[17]&header[16])!=header[17]: return {}
	if phase not in Sim.WILD_PHASES and (header[16]!=0 or header[17]!=0): return {}
	if phase=="wilds_victory" and header[17]!=7: return {}
	if phase=="wilds" and header[17]==7: return {}
	if phase in Sim.WILD_PHASES and header[2]!=0: return {}
	var world_counts:Array[int]=[header[18],header[19],header[20],header[21],header[24]]
	for z in range(world_counts.size()):
		if world_counts[z]<0 or world_counts[z]>(Sim.REALM_CAPACITY if z==Sim.HUB_ZONE else Sim.MAX_PLAYERS): return {}
	if header[22] not in [0,1] or (header[9]==0 and header[22]!=0): return {}
	var frontier_state:int=header[23]
	if frontier_state<0 or frontier_state>Sim.Frontier.FAILED or (phase!="frontier" and frontier_state!=0): return {}
	if phase=="frontier":
		if header[2]!=0 or header[7]!=0: return {}
		var time_limit:float=Sim.Frontier.EVENT_TIME if Sim.Frontier.active(frontier_state) else Sim.Frontier.REFORM if frontier_state in [Sim.Frontier.VICTORY,Sim.Frontier.FAILED] else 0.0
		if header[3]>roundi(time_limit*1000) or (frontier_state!=Sim.Frontier.VICTORY and header[10]!=0): return {}
		if not Sim.Frontier.active(frontier_state) and not packet[2].is_empty(): return {}
		if frontier_state==Sim.Frontier.BOSS and packet[2].size()!=1: return {}
	var reservoir_state:int=header[25]
	var valve_mask:int=header[26]&3
	var guard_mask:int=(header[26]>>2)&3
	var valve_time:float=float(header[27])*.001
	if reservoir_state<0 or reservoir_state>Sim.Reservoir.FAILED or (world_counts[4]==0 and reservoir_state!=0) or (header[9]==0 and reservoir_state!=0): return {}
	if header[26]<0 or header[26]>15 or header[27]<0 or valve_time>Sim.Reservoir.VALVE_TIME: return {}
	if phase!="reservoir" and (header[26]!=0 or header[27]!=0): return {}
	if phase=="reservoir":
		if header[2]!=0 or header[7]!=0 or (reservoir_state!=Sim.Reservoir.VICTORY and header[10]!=0): return {}
		var time_limit:float=Sim.Reservoir.EVENT_TIME if Sim.Reservoir.active(reservoir_state) else Sim.Reservoir.RESULT_TIME if Sim.Reservoir.result(reservoir_state) else 0.0
		if header[3]>roundi(time_limit*1000) or (not Sim.Reservoir.active(reservoir_state) and not packet[2].is_empty()): return {}
		if reservoir_state==Sim.Reservoir.READY and header[26]!=0: return {}
		if reservoir_state==Sim.Reservoir.PUMPS:
			if valve_mask==3 or (valve_mask!=0 and guard_mask!=3) or (valve_mask==0)!=(header[27]==0): return {}
		elif header[27]!=0: return {}
		if reservoir_state in [Sim.Reservoir.BOSS,Sim.Reservoir.VICTORY] and (valve_mask!=3 or guard_mask!=3): return {}
		if reservoir_state==Sim.Reservoir.BOSS and packet[2].size()!=1: return {}
	var limit_x:float=Sim.Frontier.EXTENT.x+.1 if phase=="frontier" else Sim.Reservoir.EXTENT.x+.1 if phase=="reservoir" else Sim.Land.Wild.EXTENT.x+.1 if phase=="outpost" else 16.1
	var center_z:=Sim.Land.Wild.CENTER.z if phase=="outpost" else 0.0
	var center_x:=Sim.Land.Wild.CENTER.x if phase=="outpost" else 0.0
	var limit_z:float=Sim.Frontier.EXTENT.y+.1 if phase=="frontier" else Sim.Reservoir.EXTENT.y+.1 if phase=="reservoir" else Sim.Land.Wild.EXTENT.y+.1 if phase=="outpost" else 19.1
	var total:int=world_counts[0]+world_counts[1]+world_counts[2]+world_counts[3]+world_counts[4]
	if total>Sim.REALM_CAPACITY or (header[9]==0 and total!=0) or (header[9]==1 and world_counts[Sim.zone_for_phase(phase)]!=packet[1].size()): return {}
	if packet[1].size()>(Sim.REALM_CAPACITY if phase=="outpost" and header[9]==1 else Sim.MAX_PLAYERS) or packet[2].size()>(EXPANDED_FOES if expanded and phase=="outpost" and header[9]==1 else 3): return {}
	var roster:Dictionary={}
	for row in packet[1]:
		if not row is Array or row.size()!=3 or not row[0] is PackedInt32Array or not row[1] is PackedFloat32Array or not row[2] is String: return {}
		var i:PackedInt32Array=row[0]
		var f:PackedFloat32Array=row[1]
		var name_:String=row[2]
		if i.size()!=22 or f.size()!=13 or not finite(f) or name_!=Sim.clean_name(name_): return {}
		if i[0]<=0 or roster.has(i[0]) or i[1]<0 or i[1]>4 or i[2]<0 or i[2]>=Sim.STYLES.size() or i[3]<0 or i[3]>(ALTERNATE_VISUAL if alternate else 5) or i[4]<0 or i[5]<0 or i[6]<0 or i[7]<0 or i[7]>1 or i[8]<0 or i[8]>999999: return {}
		if i[9]<0 or i[9]>3 or i[10]<0 or i[10]>1 or i[11]<0 or i[11]>1 or i[12]<0 or i[12]>Sim.MAX_COMMISSIONS or (i[11]==0 and (i[9]!=0 or i[10]!=0)) or (i[10]==1 and i[9]!=0): return {}
		if i[13]<0 or i[13]>Sim.MAX_EXPEDITIONS or (header[9]==0 and i[13]!=0): return {}
		if i[17]<0 or i[17]>Sim.Frontier.MAX_CLEARS or (header[9]==0 and i[17]!=0): return {}
		if i[18]<0 or i[18]>Sim.Gear.MAX_AETHER or not Sim.Gear.valid(i[19],i[20]) or (header[9]==0 and (i[18]!=0 or i[19]!=0 or i[20]!=0)): return {}
		# Slot 14 packs trial readiness, four route bits and personal Sundial progress.
		if i[14]<0 or not Sim.Dial.valid(i[14]>>5) or (header[9]==0 and i[14]>1): return {}
		if i[21]<0 or i[21]>Sim.Reservoir.MAX_CLEARS or (header[9]==0 and i[21]!=0): return {}
		if i[16]<0 or i[16]>Sim.Atlas.COMPLETE or (header[9]==0 and i[16]!=0): return {}
		if i[15] not in [0,1] or ((i[14]&1)==1 and phase!="outpost") or (i[15]==1 and phase not in Sim.WILD_PHASES and phase!="frontier" and phase!="reservoir"): return {}
		if f[3]<0 or f[4]<=0 or f[3]>f[4] or absf(f[0]-center_x)>limit_x or absf(f[1]-center_z)>limit_z or f[12]<0 or f[12]>1.01: return {}
		roster[i[0]]={"id":i[0],"people":i[1],"style":i[2],"action":i[3],"action_id":i[4],"hits":i[5],"revives":i[6],"ready":bool(i[7]),"clears":i[8],"ore":i[9],"seal":i[10],"commission_active":bool(i[11]),"commissions":i[12],"expeditions":i[13],"trial_opted":bool(i[14]&1),"field_contrib":bool(i[15]),"atlas":i[16],"heartwood":i[17],"aether":i[18],"relics":i[19],"relic":i[20],"tidal":i[21],"routes":(i[14]>>1)&15,"glass":i[14]>>5,"name":name_,
			"p":Vector3(f[0],0,f[1]),"yaw":f[2],"hp":f[3],"max_hp":f[4],"basic":f[5],"power":f[6],"heal":f[7],"dodge":f[8],"invuln":f[9],"fx":Vector3(f[10],0,f[11]),"travel_lock":f[12]}
	if (roster.is_empty() and header[8]!=0) or (not roster.is_empty() and (not roster.has(header[8]) or not roster[header[8]].ready)): return {}
	var foes:Dictionary={}
	var wild_seen:=0
	var guard_seen:=0
	for row in packet[2]:
		if not row is Array or row.size()!=2 or not row[0] is PackedInt32Array or not row[1] is PackedFloat32Array: return {}
		var i:PackedInt32Array=row[0]
		var f:PackedFloat32Array=row[1]
		if i.size()!=5 or f.size()!=11 or not finite(f): return {}
		if i[0]<=0 or foes.has(i[0]) or i[1]<0 or i[1]>=17 or i[2]<0 or i[2]>2 or i[3]<0 or i[4]< -1 or i[4]>=CASTS.size(): return {}
		if f[3]<0 or f[4]<=0 or f[3]>f[4] or absf(f[0]-center_x)>limit_x or absf(f[1]-center_z)>limit_z: return {}
		if i[1]>=10:
			if phase!="outpost" or (i[1]==16 and i[2]!=0): return {}
		elif phase in ["wilds","outpost"]:
			if i[1]<3 or i[1]>5 or (not (expanded and phase=="outpost" and header[9]==1) and (wild_seen&(1<<(i[1]-3)))!=0) or (header[16]&(1<<(i[1]-3)))!=0: return {}
			if i[2]!=(0 if i[1]==3 else 1): return {}
			wild_seen|=1<<(i[1]-3)
		elif phase=="frontier":
			if frontier_state==Sim.Frontier.SURGE and i[1]!=3: return {}
			if frontier_state==Sim.Frontier.BOSS and (i[1]!=6 or i[2]!=0): return {}
		elif phase=="reservoir":
			if reservoir_state==Sim.Reservoir.PUMPS:
				if i[1]!=7 or i[2]>1 or (guard_seen&(1<<i[2]))!=0 or (guard_mask&(1<<i[2]))!=0: return {}
				guard_seen|=1<<i[2]
			elif reservoir_state==Sim.Reservoir.BOSS and (i[1]!=8 or i[2]!=0): return {}
		elif i[1]>=3 or phase in ["wilds_victory","wilds_defeat"]: return {}
		var profile:Dictionary
		match i[1]:
			0: profile=Combat.profile(2,i[2])
			1: profile=Combat.profile(4,i[2])
			2: profile={"id":"vault","role":"Convergence Sentinel","attack":"vault_pulse","speed":2.45,"plate":4.7,"ring":1.45,"variant":0}
			3: profile=Combat.profile(1,i[2])
			4: profile=Combat.profile(3,i[2])
			5: profile=Combat.profile(5,i[2])
			6: profile=Sim.Frontier.champion_profile()
			7: profile=Combat.profile(0,i[2])
			8: profile=Sim.Reservoir.champion_profile()
			_: profile=Combat.profile(i[1]-10,i[2])
		var cast:Dictionary={}
		if i[4]>=0:
			if f[6]<=0 or f[5]<0 or f[5]>f[6]+.001: return {}
			cast=Combat.cast(CASTS[i[4]],Vector3(f[7],0,f[8]),Vector3(f[9],0,f[10]))
			cast.duration=f[6]
		foes[i[0]]={"id":i[0],"profile":profile,"sequence":i[3],"p":Vector3(f[0],0,f[1]),"yaw":f[2],
			"hp":f[3],"max_hp":f[4],"wind":f[5],"cast":cast}
		if i[1]>=10: foes[i[0]].chapter=i[1]-10
	if phase=="wilds" and (wild_seen|header[16])!=7: return {}
	if phase=="reservoir" and reservoir_state==Sim.Reservoir.PUMPS and (guard_seen|guard_mask)!=3: return {}
	return {"reservoir_state":reservoir_state,"valve_mask":valve_mask,"guard_mask":guard_mask,"valve_time":valve_time,"frontier_state":frontier_state,"world_counts":world_counts,"field_open":bool(header[22]),"tick":header[0],"phase":PHASES[header[1]],"wave":header[2],"ray":ray,"countdown":0. if phase=="outpost" else float(header[3])*.001,"link_required":header[4],"link_mask":header[5],"link_progress":float(header[6])*.001,"alignments":header[7],"leader_id":header[8],"realm":bool(header[9]),"award_state":header[10],"hub_fault":bool(header[11]),"node_cd":node_cd,"wild_defeated":header[16],"wild_attuned":header[17],"players":roster,"foes":foes}

# Reliable, personal exploration deltas are sent only when visibility changes.
# Keeping this out of movement frames preserves the eight-player MTU budget.
static func encode_map(map:RefCounted,story:Array=Sim.Story.EMPTY)->PackedInt32Array:
	var output:PackedInt32Array=map.rows.duplicate()
	output.append_array(map.broad)
	output.append(map.provinces)
	output.append(map.towns)
	output.append_array(PackedInt32Array(story))
	return output

static func decode_map(packet:PackedInt32Array)->Dictionary:
	if packet.size()!=Survey.HEIGHT*2+10 or packet[-10]<0 or packet[-10]>2047 or packet[-9]<0 or packet[-9]>127: return {}
	for i in range(Survey.HEIGHT*2):
		if packet[i]<0 or packet[i]>=Survey.LIMIT: return {}
	var story:=Array(packet.slice(packet.size()-8))
	if not Sim.Story.valid(story): return {}
	return {"story":story,"chart":packet.slice(0,Survey.HEIGHT),"broad":packet.slice(Survey.HEIGHT,Survey.HEIGHT*2),"provinces":packet[-10],"towns":packet[-9]}
