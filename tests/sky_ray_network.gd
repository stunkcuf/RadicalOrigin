extends "open_reach_qa.gd"
## Test-only script outside the game pack. Run under sky_ray_network.py.
## The authority stages travelers. Only ordinary client E input cuts a cord.
func run():
	var args:=OS.get_cmdline_user_args()
	if args.size()!=3 or args[0]!="--isolated-local-qa" or FileAccess.file_exists("user://radical_origin_realm_keys.json"):
		failed("Fresh isolated data required");return
	var role:=args[1]
	var port:=int(args[2])
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	t=g.trial
	var ray=t.Sim.RayEvent
	if role=="Authority":
		if FileAccess.file_exists(t.ledger_path("127.0.0.1",port)) or t.open_realm(port,"127.0.0.1")!="":
			failed("Fresh authority required");return
		print("Listening")
		var end:=Time.get_ticks_msec()+80000
		var staged:Dictionary={}
		while Time.get_ticks_msec()<end:
			for id in t.sim.players:
				var p:Dictionary=t.sim.players[id]
				if staged.has(id): continue
				staged[id]=true
				match p.name:
					"Aelia": p.p=ray.stake(0,0)
					"Flint": p.p=ray.stake(0,2)
					"Reed": p.p=ray.stake(0,1)+Vector3.RIGHT*1.5
			if t.sim.zones[0].ray.mask==7 and staged.size()==3 and t.sim.players.is_empty(): break
			await process_frame
		if not t.sim.players.is_empty() or staged.size()!=3: failed("Departures");return
		t.leave()
		var ledger=t.Store.new()
		if not ledger.open(t.ledger_path("127.0.0.1",port)) or ledger.profiles.size()!=3: failed("Ledger");return
		for p in ledger.profiles.values():
			if p.aether!=(0 if p.name=="Reed" else 2): failed("Credit");return
		print("PASS: all three departed and balances verified after reload")
	else:
		if not t.begin(false,"127.0.0.1",port,{"name":role,"people":0,"style":1 if role=="Aelia" else 0},false,true):
			failed("Connect");return
		if not await wait_for(func():return t.joined and t.frame.players.has(t.local_id()) and hero().p.z< -460): failed("Placement");return
		if role!="Reed": t.route_mode="rescue"
		if role=="Aelia":
			await g.send_key_qa(KEY_E)
			if not await wait_for(func():return t.frame.ray&7==1): failed("First tether");return
			print("Cut confirmed")
			if not await wait_for(func():return t.frame.ray&7==5): failed("Helping hand");return
			if t.route().get("p")!=ray.stake(0,1): failed("Partner cut did not redirect guidance");return
			if not await walk_to(ray.stake(0,1)): failed("Run along river");return
			await g.send_key_qa(KEY_E)
		elif role=="Flint":
			if t.frame.ray&7!=1: failed("Late snapshot");return
			await g.send_key_qa(KEY_E)
		if not await wait_for(func():return t.frame.ray&7==7): failed("Shared finish");return
		if role!="Reed" and t.route_mode!="river": failed("Missing river handoff");return
		if hero().aether!=(0 if role=="Reed" else 2): failed("Unexpected balance");return
		print("PASS: ",role," saw release and ",hero().aether," Aether")
		await create_timer(.65).timeout # Let the release chime finish before closing.
		await g.send_key_qa(KEY_ESCAPE)
		if not await wait_for(func():return not t.running): failed("Exit");return
	g.queue_free()
	await process_frame
	quit()
