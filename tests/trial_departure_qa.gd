extends SceneTree
const W=preload("res://realm_world.gd")
const S=preload("res://trial_sim.gd")
const P=preload("res://trial_protocol.gd")
func _initialize(): call_deferred("run")
func check(ok:bool,msg:String)->bool:
	if not ok: push_error(msg);quit(2)
	return ok
func advance(w:RefCounted,n:int):
	for i in range(n): w.step()
func add(w:RefCounted,id:int):
	w.add_player(id,"Ready "+str(id),id%5,id%4)
	w.players[id].routes=15
	w.players[id].p=S.TRIAL_GATE
func run():
	if not check("--isolated-local-qa" in OS.get_cmdline_user_args(),"Isolated QA only"):return
	var w:=W.new()
	for id in range(2,10): add(w,id)
	w.players[8].p=Vector3.ZERO # not eligible
	w.players[9].routes=0 # locked portal
	w.request_travel(8,W.TRIAL);w.request_travel(9,W.TRIAL)
	if not check(w.ready_trial().is_empty() and w.trial_depart_at==-1,"Remote/undiscovered denied"): return
	w.request_travel(2,W.TRIAL)
	var first:int=w.trial_depart_at
	advance(w,25)
	w.request_travel(3,W.TRIAL)
	if not check(w.trial_depart_at==first and w.ready_trial().size()==2,"Second ready cannot extend deadline"):return
	w.request_travel(3,W.TRIAL)
	if not check(w.ready_trial().size()==1,"Cancel own ready"):return
	w.request_travel(2,W.TRIAL)
	if not check(w.trial_depart_at==-1 and w.ready_trial().is_empty(),"Last cancellation resets timer"):return
	advance(w,W.TRIAL_READY_TICKS)
	if not check(w.counts()==[8,0,0,0,0],"Cancelled run never departs"):return
	for id in range(2,7): w.request_travel(id,W.TRIAL)
	if not check(w.ready_trial().size()==4 and not w.players[6].trial_opted,"Bounded earliest four"):return
	var encoded:=P.decode(P.encode(w.snapshot_for(2)))
	if not check(encoded.players[2].trial_opted and not encoded.players[6].trial_opted,"Existing roster flag / packet shape"):return
	w.players[3].p=Vector3.ZERO
	w.players[4].hp=0
	w.remove_player(5)
	advance(w,1)
	if not check(w.ready_trial().size()==1 and not w.players[3].trial_opted and not w.players[4].trial_opted,"Leave, down, disconnect release ready slots"):return
	w.request_travel(6,W.TRIAL)
	advance(w,W.TRIAL_READY_TICKS-2)
	if not check(w.counts()==[7,0,0,0,0],"No early transfer"):return
	w.step()
	if not check(w.counts()==[5,0,2,0,0] and w.zone_of(2)==W.TRIAL and w.zone_of(6)==W.TRIAL and w.zone_of(7)==W.HUB,"Only consenting heroes depart, spectator at gate stays"):return
	var arena:RefCounted=w.zones[W.TRIAL]
	if not check(arena.run_number==1 and arena.wave==1 and arena.foes.size()==2 and w.trial_depart_at==-1,"One shared trial run"):return
	w.request_travel(7,W.TRIAL)
	if not check(not w.players[7].trial_opted,"Occupied trial not joinable"):return
	arena.finish("defeat");arena.countdown=0.
	for p in arena.players.values(): p.travel_lock=0.
	w.step()
	if not check(w.counts()==[7,0,0,0,0] and w.trial_depart_at==-1,"Both return, no stale queue"):return
	w.request_travel(7,W.TRIAL)
	advance(w,W.TRIAL_READY_TICKS)
	if not check(w.zone_of(7)==W.TRIAL and w.counts()==[6,0,1,0,0],"Solo departure not blocked by spectators"):return
	w.close()
	print("PASS: remote/locked guards, exact eight-second departure, cancel, leave/down/disconnect, four-seat cap, legacy packet, two ready heroes share run, spectators stay, occupied denial, return, solo")
	quit()
