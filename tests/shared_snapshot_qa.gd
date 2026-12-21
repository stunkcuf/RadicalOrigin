extends SceneTree
## The reference is the exact 3081 encoder, isolated from the new cache.
const W=preload("res://realm_world.gd")
const S=preload("res://trial_sim.gd")
const P=preload("res://trial_protocol.gd")
func _initialize():call_deferred("run")
func check(ok:bool,msg:String)->bool:
	if not ok:push_error(msg);quit(2)
	return ok
func reference_encode(frame:Dictionary,alternate:=false)->Array:
	var header:=PackedInt32Array([int(frame.tick),P.PHASES.find(frame.phase),int(frame.wave),roundi(float(frame.countdown)*1000),frame.link_required,frame.link_mask,roundi(float(frame.link_progress)*1000),frame.alignments,frame.leader_id,int(frame.realm),frame.award_state,int(frame.hub_fault)])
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
	var roster:Array=[]
	for p in frame.players.values():
		roster.append([PackedInt32Array([p.id,p.people,p.style,P.visual_action(p,alternate),p.action_id,p.hits,p.revives,int(p.ready),p.clears,p.ore,p.seal,int(p.commission_active),p.commissions,p.expeditions,int(p.trial_opted)|(p.routes<<1)|(p.glass<<5),int(p.field_contrib),p.atlas,p.heartwood,p.aether,p.relics,p.relic,p.tidal]),
			PackedFloat32Array([p.p.x,p.p.z,p.yaw,p.hp,p.max_hp,p.basic,p.power,p.heal,p.dodge,p.invuln,p.fx.x,p.fx.z,p.travel_lock]),p.name])
	var foes:Array=[]
	for e in frame.foes.values():
		var cast:Dictionary=e.cast
		var origin:Vector3=cast.get("origin",Vector3.ZERO)
		var target:Vector3=cast.get("target",Vector3.ZERO)
		foes.append([PackedInt32Array([e.id,10+e.chapter if e.has("chapter") else P.SPECIES.find(e.profile.id),e.profile.variant,e.sequence,P.CASTS.find(cast.get("kind",""))]),
			PackedFloat32Array([e.p.x,e.p.z,e.yaw,e.hp,e.max_hp,e.wind,cast.get("duration",0),origin.x,origin.z,target.x,target.z])])
	return [header,roster,foes]


func views(w:RefCounted)->Array:
	var data:Dictionary=w.snapshot()
	var result:Array=[]
	for id in w.players:
		var v:=data.duplicate(false)
		v.node_cd=w.zones[W.HUB].node_timers(w.players[id])
		var expanded:bool=id%3!=0
		v.foes=S.Story.visible(data.foes,w.players[id].p,expanded)
		result.append([v,bool(id%2),expanded])
	return result

func encode_batch(batch:Array,shared:bool)->int:
	var rosters:Dictionary={}
	var bytes:=0
	for entry in batch:
		var v:Dictionary=entry[0]
		var alternate:bool=entry[1]
		if shared and not rosters.has(alternate):rosters[alternate]=P.roster_rows(v,alternate)
		var p:Array=P.encode_shared(v,rosters[alternate]) if shared else reference_encode(v,alternate)
		bytes+=p[0].size()+p[1].size()+p[2].size()
	return bytes

func run():
	if not check("--isolated-local-qa" in OS.get_cmdline_user_args(),"Isolated only"):return
	var w:=W.new()
	for id in range(2,10):
		if not check(w.add_player(id,"Cache Hero "+str(id),id%5,id%4),"Eight player admission"):return
		var hero:Dictionary=w.players[id]
		hero.ready=true;hero.action=2;hero.alternate_pose=id%2==0
		hero.action_id=id
		hero.commission_owner="test-"+str(id)
		hero.p=S.HUNTS[0]+Vector3(id,0,0) if id<6 else S.HUNTS[1]+Vector3(id,0,0)
		w.zones[W.HUB].reserve_commission(hero,id%4,20+id)
	w.step()
	# Explicit acknowledged alternate visual in a single frame.
	w.players[2].action=2;w.players[2].alternate_action_id=w.players[2].action_id
	var batch:=views(w)
	var rosters:Dictionary={}
	var headers:Dictionary={}
	var foe_views:Dictionary={}
	for row in batch:
		var v:Dictionary=row[0]
		var alternate:bool=row[1]
		var expanded:bool=row[2]
		if not rosters.has(alternate):rosters[alternate]=P.roster_rows(v,alternate)
		var cached:=P.encode_shared(v,rosters[alternate])
		var legacy:=reference_encode(v,alternate)
		if not check(var_to_bytes(cached)==var_to_bytes(legacy),"Exact old snapshot bytes"):return
		if not check(var_to_bytes(P.hub_pages(cached,expanded))==var_to_bytes(P.hub_pages(legacy,expanded)),"Exact old page bytes"):return
		if not check(not P.decode(cached,expanded,alternate).is_empty(),"Real recipient decodes"):return
		headers[str(cached[0].slice(12,16))]=true
		foe_views[str(v.foes.keys())]=true
	if not check(headers.size()==8 and rosters.size()==2,"Distinct personal timers; exactly two capability rosters"):return
	if not check(foe_views.size()>1,"Different nearby foe selections intact"):return
	if not check(rosters[true].filter(func(r):return r[0][0]==2)[0][0][3]==6 and rosters[false].filter(func(r):return r[0][0]==2)[0][0][3]==2,"Legacy action projection stays distinct"):return
	# Rebuild each tick, so an acknowledged movement/action and leave never
	# leak stale roster rows into a subsequent frame.
	w.remove_player(9);w.players[2].p+=Vector3(1,0,0);w.players[2].action_id+=1
	w.step();var next:=views(w)
	if not check(next.size()==7 and P.roster_rows(next[0][0],true).size()==7,"Departed peer pruned and fresh rows rebuilt"):return
	if not check(var_to_bytes(P.roster_rows(next[0][0],true))!=var_to_bytes(rosters[true]),"New tick/action/position rebuild"):return
	# Same real eight-person snapshot workload; sample CPU only, not GPU or WAN.
	var samples:Array=[]
	for j in range(5):
		var pair:Array=[]
		for shared in [false,true]:
			var checksum:=0
			var begin:=Time.get_ticks_usec()
			for k in range(750):checksum+=encode_batch(batch,shared)
			pair.append(Time.get_ticks_usec()-begin)
			if not check(checksum>0,"Actual encoding workload"):return
		samples.append(pair)
	print("PASS: eight personalized headers, two capability rosters, exact legacy/modern bytes and pages, disconnect/fresh tick; encoding CPU microseconds (750 batches each) ",samples)
	w.close();quit()
