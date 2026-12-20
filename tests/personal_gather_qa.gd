extends SceneTree
const W=preload("res://realm_world.gd")
const S=preload("res://trial_sim.gd")
const Store=preload("res://realm_store.gd")
const FILE="user://personal-gather.json"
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
	var herb:=Vector2i(0,0)
	var veins:Array=S.Veins.nearby(Vector3(-1042.83,0,-1665.92))
	if not check(not veins.is_empty(),"Outer route vein"):return
	var vein:Vector2i=veins[0]
	for hero in [p,q]:
		sim.apply_profile(hero,db.transact(owners[hero.id],"accept"))
		hero.p=S.Herbs.point(herb);hero.hp=65.
		sim.herb_use(hero)
		hero.hub_cd=0.;hero.p=S.Veins.point(vein)
		sim.field_use(hero)
		if not check(hero.supplies==[1,0,0] and hero.ore==1 and hero.hp==65.,"Both players independently gather same two resources without healing"):return
	w.remove_player(2)
	if not check(w.add_player(9,"Rook",2,0),"Reconnect with new peer"):return
	p=w.players[9];p.commission_owner=a.hash;w.apply_profile(p,db.resume(a.key).profile)
	p.p=S.Herbs.point(herb);p.hub_cd=0.;sim.herb_use(p)
	p.p=S.Veins.point(vein);p.hub_cd=0.;sim.field_use(p)
	if not check(p.supplies==[1,0,0] and p.ore==1 and sim.node_wait(p,sim.herb_return,herb)==S.Herbs.REST and sim.node_wait(p,sim.vein_return,vein)==S.Veins.REST,"Same identity reconnect cannot reset either timer"):return
	for hero in [p,q]:
		hero.p=S.Herbs.point(Vector2i(-1,0));hero.hub_cd=0.
		var before:Array=hero.supplies.duplicate()
		var old:=db.path;db.path=old+"/missing"
		sim.herb_use(hero)
		if not check(hero.supplies==before and sim.node_wait(hero,sim.herb_return,Vector2i(-1,0))==0,"Failed transaction keeps node available"):return
		db.path=old
		hero.travel_lock=1.;sim.herb_use(hero)
		if not check(hero.supplies==before,"Travel lock prevents gathering"):return
		hero.travel_lock=0.;sim.herb_use(hero)
		hero.p=S.Herbs.point(Vector2i(-1,-1));hero.hub_cd=0.;sim.herb_use(hero)
		if not check(hero.supplies==[2,1,0],"Each has independent recipe"):return
		hero.p=S.WORKSHOP;hero.hub_cd=0.;hero.hp=65.;sim.perform(hero,S.Supplies.BREW)
		if not check(hero.supplies==[0,0,1] and hero.hp==65.,"Independent tonic crafting, no free heal"):return
	sim.tick+=S.Herbs.REST-1
	p.p=S.Herbs.point(herb);p.hub_cd=0.;sim.herb_use(p)
	if not check(p.supplies==[0,0,1],"One tick before expiry denied"):return
	sim.tick+=1;sim.herb_use(p)
	if not check(p.supplies==[1,0,1],"Exact expiry permits harvest"):return
	# A full pouch does not consume a personal node; a rejected outer
	# commission transaction also leaves the claim available for retry.
	var saved_stock:Array=p.supplies.duplicate()
	p.supplies=[99,99,20];p.p=S.Herbs.point(Vector2i(-1,-1));p.hub_cd=0.
	sim.herb_use(p)
	if not check(p.supplies==[99,99,20] and sim.node_wait(p,sim.herb_return,Vector2i(-1,-1))==0,"Full pouch does not consume claim"):return
	p.supplies=saved_stock
	sim.tick+=S.Veins.REST;sim.trim_commissions()
	if not check(sim.herb_return.is_empty() and sim.vein_return.is_empty(),"Expired identities pruned"):return
	var old_path:=db.path;db.path=old_path+"/missing"
	p.p=S.Veins.point(vein);p.hub_cd=0.;sim.field_use(p)
	if not check(p.ore==1 and sim.node_wait(p,sim.vein_return,vein)==0,"Failed outer vein transaction does not consume claim"):return
	db.path=old_path
	sim.field_use(p)
	if not check(p.ore==2 and q.ore==1,"Successful outer vein retry independent"):return
	w.close()
	if not check(db.open(FILE) and db.resume(a.key).profile.supplies==[1,0,1] and db.resume(b.key).profile.supplies==[0,0,1] and db.resume(a.key).profile.ore==2 and db.resume(b.key).profile.ore==1,"Independent durable progress"):return
	print("PASS: independent herbs and outer veins, peer-change reconnect, durable failure retry, travel lock, exact expiry, pruning, potion crafting and independent saved identities")
	quit()
