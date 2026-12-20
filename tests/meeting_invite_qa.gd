extends SceneTree
const W=preload("res://realm_world.gd")
const S=preload("res://realm_social.gd")
const M=preload("res://meeting_trail.gd")
func _initialize(): call_deferred("run")
func check(ok:bool,msg:String)->bool:
	if not ok: push_error(msg);quit(2)
	return ok
func run():
	if not check("--isolated-local-qa" in OS.get_cmdline_user_args(),"Isolated QA"):return
	var w:=W.new()
	for id in [2,3,4]:
		if not check(w.add_player(id,"Hero"+str(id),0,0),"Admit"):return
	var peer:Dictionary=w.players[3]
	w.zones[0].remove_player(3);w.zones[1].receive_player(peer);w.residents[3]=1
	peer.p=Vector3(10,0,18);peer.travel_lock=0.
	var social:=S.new()
	if not check(social.route_meet(w,5,"",1000,true).is_empty() and social.route_meet(w,3,"forged",1000,true).is_empty() and social.route_meet(w,3,"",1000,false).is_empty(),"Admitted managed realm, empty payload only"):return
	var invite:=social.route_meet(w,3,"",1000,true)
	if not check(invite.recipients.size()==3 and invite.recipients.has(2) and invite.recipients.has(4) and invite.event.name=="Hero3" and invite.event.p==M.HOME and invite.event.zone==0 and invite.fallback.kind==S.CHAT and S.valid_event(invite.fallback,true) and S.valid_event(invite.event,true),"Canonical fixed public meeting, all zones, legacy chat"):return
	for field in ["p","zone","channel","name","kind"]:
		var bad:Dictionary=invite.event.duplicate()
		bad.erase(field)
		if not check(not S.valid_event(bad,true),"Missing "+field):return
	var bad:Dictionary=invite.event.duplicate()
	bad.p=peer.p
	if not check(not S.valid_event(bad,true) and not S.valid_event(invite.event,false),"No position leak/private realm only"):return
	if not check(social.route_ping(w,3,1001,true).is_empty() and social.route_meet(w,3,"",3999,true).is_empty(),"Shared rally rate limit"):return
	peer.hp=0.
	if not check(social.route_meet(w,3,"",4000,true).is_empty(),"Downed denied"):return
	peer.hp=100.;peer.travel_lock=1.
	if not check(social.route_meet(w,3,"",4001,true).is_empty(),"Travel denied"):return
	peer.travel_lock=0.
	if not check(not social.route_meet(w,3,"",4002,true).is_empty(),"Cooldown cleared"):return
	var m:=M.new()
	m.scout(Vector3(9,0,9))
	m.offer_home(invite.event,3,1000)
	if not check(not m.available(1001),"No self offer"):return
	m.offer_home(invite.event,2,1000)
	if not check(m.target.get("scout",false),"Unsolicited invite cannot replace selected route"):return
	m.sync(false,{"p":Vector3.ZERO,"hp":100},1001)
	if not check(m.available(1002) and m.target.is_empty(),"No forced new route, invite survives zone"):return
	if not check(m.choose(false,1003) and m.target.p==M.HOME and m.target.name.is_empty(),"F accepts fixed destination"):return
	m.sync(false,{"p":Vector3.ZERO,"hp":100},2000)
	if not check(m.target.p==M.HOME,"Return route retained"):return
	m.sync(true,{"p":M.HOME,"hp":100},3000)
	m.sync(true,{"p":M.HOME,"hp":100},7000)
	if not check(m.target.is_empty(),"Resume prior route after arrival"):return
	m.offer_home(invite.event,2,8000)
	if not check(not m.choose(false,8000+M.OFFER_MS),"Expiry"):return
	w.close()
	print("PASS: fixed Waystation invite across 2 zones, legacy chat, strict validation, shared rally limiter, downed/travel denial, explicit opt-in, cross-zone return, arrival and expiry")
	quit()
