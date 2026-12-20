extends SceneTree
const W=preload("res://realm_world.gd")
const S=preload("res://trial_sim.gd")
const P=preload("res://trial_protocol.gd")
const Store=preload("res://realm_store.gd")
const FILE="user://commission-coop-fixture.json"
func _initialize():call_deferred("run")
func check(ok:bool,msg:String)->bool:
	if not ok: push_error(msg);quit(2)
	return ok
func run():
	if not check("--isolated-local-qa" in OS.get_cmdline_user_args() and not FileAccess.file_exists(FILE),"Fresh QA only"):return
	var db:=Store.new()
	if not check(db.open(FILE),"Open isolated ledger"):return
	var a:=db.create("Rook",2,0);var b:=db.create("Aster",4,3)
	var w:=W.new()
	var owners:={2:a.hash,3:b.hash,9:a.hash}
	w.realm_transact=func(id,op):return db.transact(owners[id],op)
	if not check(w.add_player(2,"Rook",2,0) and w.add_player(3,"Aster",4,3),"Admit independent identities"):return
	var sim:RefCounted=w.zones[0]
	var p:Dictionary=w.players[2];var q:Dictionary=w.players[3]
	p.commission_owner=a.hash;q.commission_owner=b.hash
	for hero in [p,q]:
		hero.p=S.STEWARD;hero.hp=65.;hero.hunt_wound={"foe":1,"tick":0,"loss":20.}
		sim.hub_use(hero)
		if not check(hero.commission_active and hero.hp==65. and hero.has("hunt_wound"),"Commission acceptance cannot heal or erase wound"):return
		hero.hub_cd=0.;hero.p=S.LUMEN_NODES[0]
	sim.hub_use(p)
	var pf:=P.decode(P.encode(w.snapshot_for(2)));var qf:=P.decode(P.encode(w.snapshot_for(3)))
	if not check(p.ore==1 and q.ore==0 and pf.node_cd[0]>0 and qf.node_cd[0]==0 and not pf.players[2].has("commission_owner"),"Independent legacy wire timers and no digest leakage"):return
	sim.hub_use(q)
	if not check(q.ore==1 and p.hp==65. and q.hp==65.,"No competition or incidental healing"):return
	p.hub_cd=0.;sim.hub_use(p)
	if not check(p.ore==1,"Duplicate within cooldown denied"):return
	w.remove_player(2)
	if not check(w.add_player(9,"Rook",2,0),"Rejoin with different peer ID"):return
	p=w.players[9];p.commission_owner=a.hash;w.apply_profile(p,db.resume(a.key).profile)
	p.p=S.LUMEN_NODES[0];p.hub_cd=0.
	sim.hub_use(p)
	if not check(p.ore==1 and sim.node_timers(p)[0]>0,"Same hero reconnect cannot reset claim"):return
	sim.tick+=roundi(S.NODE_REGEN/S.TICK)
	p.hub_cd=0.;sim.hub_use(p)
	if not check(p.ore==2,"Claim expires at exact tick"):return
	p.hub_cd=0.;p.p=S.LUMEN_NODES[1]
	var old:=db.path;db.path=old+"/missing"
	sim.hub_use(p)
	if not check(p.ore==2 and sim.node_timers(p)[1]==0 and db.last_write_failed,"Failed write neither awards nor consumes share"):return
	db.path=old;p.hub_cd=0.;sim.hub_use(p)
	if not check(p.ore==3,"Successful retry"):return
	p.hp=65.;p.hub_cd=0.;p.p=S.WORKSHOP;sim.hub_use(p)
	if not check(p.seal==1 and p.hp==65.,"Forge no heal"):return
	p.hub_cd=0.;p.p=S.STEWARD;sim.hub_use(p)
	if not check(p.commissions==1 and p.aether==1 and p.hp==71. and q.ore==1 and q.aether==0,"Only earned +6 Ward capacity / separate reward"):return
	p.hub_cd=0.;sim.hub_use(p)
	if not check(p.commission_active and p.commissions==1 and p.aether==1,"Repeat E starts next commission without duplicate reward"):return
	sim.tick+=S.FieldJobs.COOLDOWN;sim.trim_commissions()
	if not check(sim.commission_return.is_empty(),"Expired identity cache pruned"):return
	w.close()
	if not check(db.open(FILE) and db.resume(a.key).profile.commissions==1 and db.resume(a.key).profile.commission_active and db.resume(b.key).profile.ore==1,"Exact durable independent progress"):return
	print("PASS: same starter node, personalized unchanged snapshot, no identity leakage, repeat/range-safe claim, same identity reconnect, expiry/prune, failed write retry, no free heal, durable separate rewards")
	quit()
