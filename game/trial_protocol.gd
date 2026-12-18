extends RefCounted
## Fixed, compact snapshot wire format. Packed rows keep a full four-player
## three-enemy snapshot below the typical ENet unreliable-packet MTU.
const Sim=preload("res://trial_sim.gd")
const Combat=preload("res://enemy_combat.gd")
const PHASES=["lobby","wave","intermission","victory","defeat","alignment","shield","outpost"]
const SPECIES=["relay","astral","vault"]
const CASTS=["beam","shock","pulse","lance","vault_crush","vault_lance","vault_pulse"]

static func encode(frame:Dictionary)->Array:
	var header:=PackedInt32Array([int(frame.tick),PHASES.find(frame.phase),int(frame.wave),roundi(float(frame.countdown)*1000),frame.link_required,frame.link_mask,roundi(float(frame.link_progress)*1000),frame.alignments,frame.leader_id,int(frame.realm),frame.award_state,int(frame.hub_fault)])
	for timer in frame.node_cd: header.append(roundi(float(timer)*1000))
	var roster:Array=[]
	for p in frame.players.values():
		roster.append([PackedInt32Array([p.id,p.people,p.style,p.action,p.action_id,p.hits,p.revives,int(p.ready),p.clears,p.ore,p.seal,int(p.commission_active),p.commissions]),
			PackedFloat32Array([p.p.x,p.p.z,p.yaw,p.hp,p.max_hp,p.basic,p.power,p.heal,p.dodge,p.invuln,p.fx.x,p.fx.z]),p.name])
	var foes:Array=[]
	for e in frame.foes.values():
		var cast:Dictionary=e.cast
		var origin:Vector3=cast.get("origin",Vector3.ZERO)
		var target:Vector3=cast.get("target",Vector3.ZERO)
		foes.append([PackedInt32Array([e.id,SPECIES.find(e.profile.id),e.profile.variant,e.sequence,CASTS.find(cast.get("kind",""))]),
			PackedFloat32Array([e.p.x,e.p.z,e.yaw,e.hp,e.max_hp,e.wind,cast.get("duration",0),origin.x,origin.z,target.x,target.z])])
	return [header,roster,foes]

static func finite(values:PackedFloat32Array)->bool:
	for value in values:
		if not is_finite(value): return false
	return true

static func decode(packet:Array)->Dictionary:
	if packet.size()!=3 or not packet[0] is PackedInt32Array or not packet[1] is Array or not packet[2] is Array: return {}
	var header:PackedInt32Array=packet[0]
	if header.size()!=16 or header[0]<0 or header[1]<0 or header[1]>=PHASES.size() or header[2]<0 or header[2]>3 or header[3]<0: return {}
	if header[4]<0 or header[4]>Sim.RELAYS.size() or header[5]<0 or header[5]>((1<<header[4])-1) or header[6]<0 or header[6]>roundi(Sim.LINK_TIME*1000) or header[7]<0 or header[7]>2: return {}
	if PHASES[header[1]] not in Sim.RELAY_PHASES and (header[4]!=0 or header[5]!=0 or header[6]!=0): return {}
	if header[8]<0 or header[9]<0 or header[9]>1 or header[10]<0 or header[10]>2 or (header[9]==0 and header[10]!=0): return {}
	if header[11]<0 or header[11]>1 or (header[9]==0 and (header[11]!=0 or PHASES[header[1]]=="outpost")): return {}
	var node_cd:Array[float]=[]
	for j in range(12,16):
		if header[j]<0 or header[j]>roundi(Sim.NODE_REGEN*1000): return {}
		node_cd.append(float(header[j])*.001)
	if packet[1].size()>Sim.MAX_PLAYERS or packet[2].size()>3: return {}
	var roster:Dictionary={}
	for row in packet[1]:
		if not row is Array or row.size()!=3 or not row[0] is PackedInt32Array or not row[1] is PackedFloat32Array or not row[2] is String: return {}
		var i:PackedInt32Array=row[0]
		var f:PackedFloat32Array=row[1]
		var name_:String=row[2]
		if i.size()!=13 or f.size()!=12 or not finite(f) or name_!=Sim.clean_name(name_): return {}
		if i[0]<=0 or roster.has(i[0]) or i[1]<0 or i[1]>4 or i[2]<0 or i[2]>=Sim.STYLES.size() or i[3]<0 or i[3]>5 or i[4]<0 or i[5]<0 or i[6]<0 or i[7]<0 or i[7]>1 or i[8]<0 or i[8]>999999: return {}
		if i[9]<0 or i[9]>3 or i[10]<0 or i[10]>1 or i[11]<0 or i[11]>1 or i[12]<0 or i[12]>Sim.MAX_COMMISSIONS or (i[11]==0 and (i[9]!=0 or i[10]!=0)) or (i[10]==1 and i[9]!=0): return {}
		if f[3]<0 or f[4]<=0 or f[3]>f[4] or absf(f[0])>16.1 or absf(f[1])>19.1: return {}
		roster[i[0]]={"id":i[0],"people":i[1],"style":i[2],"action":i[3],"action_id":i[4],"hits":i[5],"revives":i[6],"ready":bool(i[7]),"clears":i[8],"ore":i[9],"seal":i[10],"commission_active":bool(i[11]),"commissions":i[12],"name":name_,
			"p":Vector3(f[0],0,f[1]),"yaw":f[2],"hp":f[3],"max_hp":f[4],"basic":f[5],"power":f[6],"heal":f[7],"dodge":f[8],"invuln":f[9],"fx":Vector3(f[10],0,f[11])}
	if (roster.is_empty() and header[8]!=0) or (not roster.is_empty() and (not roster.has(header[8]) or not roster[header[8]].ready)): return {}
	var foes:Dictionary={}
	for row in packet[2]:
		if not row is Array or row.size()!=2 or not row[0] is PackedInt32Array or not row[1] is PackedFloat32Array: return {}
		var i:PackedInt32Array=row[0]
		var f:PackedFloat32Array=row[1]
		if i.size()!=5 or f.size()!=11 or not finite(f): return {}
		if i[0]<=0 or foes.has(i[0]) or i[1]<0 or i[1]>=SPECIES.size() or i[2]<0 or i[2]>2 or i[3]<0 or i[4]< -1 or i[4]>=CASTS.size(): return {}
		if f[3]<0 or f[4]<=0 or f[3]>f[4] or absf(f[0])>16.1 or absf(f[1])>19.1: return {}
		var profile:Dictionary=Combat.profile(2,i[2]) if i[1]==0 else Combat.profile(4,i[2]) if i[1]==1 else {"id":"vault","role":"Convergence Sentinel","attack":"vault_pulse","speed":2.45,"plate":4.7,"ring":1.45,"variant":0}
		var cast:Dictionary={}
		if i[4]>=0:
			if f[6]<=0 or f[5]<0 or f[5]>f[6]+.001: return {}
			cast=Combat.cast(CASTS[i[4]],Vector3(f[7],0,f[8]),Vector3(f[9],0,f[10]))
			cast.duration=f[6]
		foes[i[0]]={"id":i[0],"profile":profile,"sequence":i[3],"p":Vector3(f[0],0,f[1]),"yaw":f[2],
			"hp":f[3],"max_hp":f[4],"wind":f[5],"cast":cast}
	return {"tick":header[0],"phase":PHASES[header[1]],"wave":header[2],"countdown":float(header[3])*.001,"link_required":header[4],"link_mask":header[5],"link_progress":float(header[6])*.001,"alignments":header[7],"leader_id":header[8],"realm":bool(header[9]),"award_state":header[10],"hub_fault":bool(header[11]),"node_cd":node_cd,"players":roster,"foes":foes}
