extends "open_reach_qa.gd"
## Fresh local-realm presentation of collision-matched cover. The encounter is
## staged only to make the new state deterministic; authority snapshots, target
## selection and line validation remain the running game's real paths.

func run():
	var args:=OS.get_cmdline_user_args()
	if not "--isolated-local-qa" in args or FileAccess.file_exists("user://radical_origin_realm_keys.json"):
		failed("Fresh isolated QA required");return
	if args.size()==2: shots=args[1]
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.legacy_saves=true
	g.main_menu()
	t=g.trial
	if not g.press_menu_button("Play local realm"): failed("Local realm");return
	t.name_entry.text="Veyra"
	t.race_entry.select(1)
	t.style_entry.select(1)
	if not g.press_menu_button("Enter Waystation"): failed("Creation");return
	if not await wait_for(func():return t.joined and t.realm_build>=3038 and t.frame.has("story")): failed("Admission");return
	var sim=t.local_server.sim.zones[0]
	var who:int=t.local_id()
	var enemy:int=sim.next_enemy
	sim.next_enemy+=1
	var profile:Dictionary=t.Sim.Combat.profile(1,0).duplicate(true)
	profile.speed=0.0
	sim.foes.clear()
	sim.players[who].p=Vector3(12,0,-11)
	sim.players[who].fx=sim.players[who].p
	sim.foes[enemy]={"id":enemy,"profile":profile,"p":Vector3(12,0,-5),"home":Vector3(12,0,-5),"site":0,"alert":true,"contributors":{},"hp":126.,"max_hp":126.,"yaw":PI,"cast":{},"wind":0.,"cd":99.,"sequence":0}
	await create_timer(1.0).timeout
	if not await wait_for(func():return t.frame.has("foes") and t.frame.foes.has(enemy) and t.foe_art.has(enemy) and hero().p.distance_to(Vector3(12,0,-11))<.5): failed("Cover scene");return
	t.target_id=enemy
	if t.target_line_clear(hero(),t.frame.foes[enemy]): failed("Pillar must block line");return
	var diff:Vector3=t.frame.foes[enemy].p-hero().p
	t.yaw=atan2(-diff.x,-diff.z)
	t.pitch=4.0
	t.distance=9.0
	await create_timer(.6).timeout
	await photo("TwoWayCover")
	print("PASS: Veyra targets a Rootguard through a collision-matched Waystation pillar; line blocked")
	await g.send_key_qa(KEY_ESCAPE)
	if not await wait_for(func():return not t.running): failed("Exit");return
	quit()
