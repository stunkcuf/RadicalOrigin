extends SceneTree
const W=preload("res://realm_world.gd")
const S=preload("res://trial_sim.gd")
const D=S.Dispatch
const DB=preload("res://realm_store.gd")
const FILE="user://dispatch-return-qa.json"
func _initialize(): call_deferred("run")
func require(ok:bool,why:String)->bool:
	if not ok: push_error(why);quit(2)
	return ok
func interact(h:RefCounted,p:Dictionary,route_:int,step_:int):
	p.p=D.ROUTES[route_][step_];p.hub_cd=0.;h.perform(p,5)
func resume(w:RefCounted,db:RefCounted,id:int,entry:Dictionary)->Dictionary:
	if not w.add_player(id,entry.profile.name,int(entry.profile.people),int(entry.profile.style)):return {}
	var p:Dictionary=w.players[id]
	p.commission_owner=entry.hash;p.dispatch_view=true
	w.apply_profile(p,db.resume(entry.key).profile)
	w.resume_local_return(id)
	return p
func run():
	if not require("--isolated-local-qa" in OS.get_cmdline_user_args() and not FileAccess.file_exists(FILE),"Fresh QA only"):return
	var db:=DB.new()
	if not require(db.open(FILE),"Open"):return
	var a:=db.create("Aster",4,1);var b:=db.create("Rook",2,0)
	var w:=W.new()
	var owners:={2:a.hash,3:b.hash,7:a.hash,8:a.hash,9:a.hash,10:b.hash,11:a.hash,12:a.hash}
	w.realm_transact=func(id,op):return db.transact(owners[id],op)
	var hub:RefCounted=w.zones[W.HUB]
	var p:=resume(w,db,2,a);var q:=resume(w,db,3,b)
	if not require(not p.is_empty() and not q.is_empty(),"Two heroes"):return
	for hero in [p,q]:
		interact(hub,hero,0,D.START);interact(hub,hero,0,D.CHECKPOINT)
		if not require(hero.dispatch.stage==D.DELIVERY and hero.aether==0,"Independent real E stamps"):return
	var until:int=p.dispatch.until
	var pos:Vector3=p.p
	w.remove_player(2)
	w.tick+=80;hub.tick+=80
	p=resume(w,db,7,a)
	var view:Dictionary=D.read(D.packet(p,hub.tick,true))
	if not require(p.p==pos and view.stage==D.DELIVERY and p.dispatch.until==until and view.seconds==ceili(float(until-hub.tick)/D.TICKS) and D.objective(view).p==D.ROUTES[0][2] and q.dispatch.until==until,"Short return restores original private stage, position and deadline"):return
	if not require(not hub.snapshot().players[7].has("dispatch") and not hub.snapshot().players[7].has("dispatch_rest"),"No new base snapshot fields"):return
	var tx:Callable=w.realm_transact
	w.realm_transact=func(_id,_op):return {}
	interact(hub,p,0,D.DELIVERY)
	if not require(p.aether==0 and p.dispatch.stage==D.DELIVERY and hub.node_wait(p,hub.dispatch_return,0)==0,"Rejected write cannot consume claim"):return
	w.realm_transact=tx
	for hero in [p,q]:
		interact(hub,hero,0,D.DELIVERY)
		if not require(hero.aether==1 and hero.advancement[0]==25 and hero.dispatch.stage==D.COMPLETE,"Both separately earn reward"):return
	var rest:int=p.dispatch_rest[0]
	w.remove_player(7);w.tick+=D.RECEIPT+1;hub.tick+=D.RECEIPT+1
	p=resume(w,db,8,a)
	interact(hub,p,0,D.START)
	if not require(D.current(p,hub.tick).is_empty() and p.dispatch_rest[0]==rest and p.aether==1,"Cannot reset cooldown by reconnect after receipt expiry"):return
	# Downed / long absent player receives cooldown, but never an active route.
	interact(hub,p,1,D.START)
	p.hp=0.;w.remove_player(8);w.tick+=W.LOCAL_RETURN_TICKS;hub.tick+=W.LOCAL_RETURN_TICKS
	p=resume(w,db,9,a)
	if not require(D.current(p,hub.tick).is_empty() and D.cooling(p,0,hub.tick)>0 and p.aether==1,"Unsafe/expired return keeps claim, not task"):return
	w.remove_player(3);q=resume(w,db,10,b)
	if not require(D.cooling(q,0,hub.tick)==D.cooling(p,0,hub.tick),"Other identity unchanged"):return
	# Exact deadline on the hub clock, no timing extension.
	hub.tick=rest-1;w.tick=hub.tick
	interact(hub,p,0,D.START)
	if not require(D.current(p,hub.tick).is_empty(),"One tick early rejected"):return
	hub.tick+=1;w.tick=hub.tick;hub.trim_commissions()
	interact(hub,p,0,D.START)
	if not require(p.dispatch.stage==D.CHECKPOINT and hub.dispatch_return.is_empty(),"Exact expiry and pruning"):return
	w.remove_player(9);hub.tick+=D.WINDOW;w.tick+=D.WINDOW
	p=resume(w,db,11,a)
	if not require(D.current(p,hub.tick).is_empty(),"Expired ticket cannot return"):return
	# A cold authority has no transient routes or claims, but durable awards survive.
	w.close()
	w=W.new();hub=w.zones[W.HUB]
	if not require(db.open(FILE),"Cold reopen"):return
	p=resume(w,db,12,a)
	if not require(p.aether==1 and p.advancement[0]==25 and D.current(p,hub.tick).is_empty() and D.cooling(p,0,hub.tick)==0 and db.resume(b.key).profile.advancement[0]==25,"Cold exact independent rewards, no transient state"):return
	w.close()
	print("PASS: private courier stamp and deadline restored on authenticated field return, separate rewards, failed checkpoint retry, receipt/downed/long absence cooldown, exact expiry and pruning, no ticket on unsafe/cold return")
	quit()
