extends "open_reach_qa.gd"

func run():
	var args:=OS.get_cmdline_user_args()
	if args.is_empty() or args[0]!="--isolated-local-qa" or FileAccess.file_exists("user://balance.json"):
		failed("Fresh isolated home required");return
	if args.size()==2: shots=args[1]
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.legacy_saves=true
	g.main_menu()
	g.save_path="user://balance.json"
	if not g.press_menu_button("New reincarnation"): failed("Create");return
	g.build="Mage"
	g.stats=g.L.PRESETS.Mage.duplicate()
	g.create_name.text="Aelia"
	g.faction=3
	g.start_new()
	var e:Dictionary=g.enemies[0]
	g.place_outdoors(g.Land.SITES[0]+e.n.position+Vector3(0,0,5.),0.)
	g.camera_dist=6.6
	g.camera_pitch=2.7
	g.message_time=0
	g.locked_target=e.n
	g.begin_enemy_cast(e,e.profile.attack)
	g.attack(true)
	if not e.cast.is_empty() or not is_equal_approx(e.hp,97.84): failed("Mage counter");return
	if not shots.is_empty():
		await photo("Resonance")
	for style in ["Mage","Rogue","Warrior","Cleric"]:
		g.build=style
		g.stats=g.L.PRESETS[style].duplicate()
		g.state.build=style
		g.state.stats=g.stats.duplicate()
		g.state.level=1
		g.state.weapon=0
		g.state.equipped={}
		var hits:=[]
		for geared in [false,true]:
			g.state.level=4 if geared else 1
			g.state.weapon=2 if geared else 0
			g.state.equipped={"Weapon":{"power":5}} if geared else {}
			e.hp=e.max
			g.hero.position=e.n.position+Vector3(0,0,1.5)
			g.locked_target=e.n
			g.energy=100
			g.power_cd=0
			g.cooldown=0
			g.attack(true)
			if e.hp<=0 or e.hp==e.max: failed("Opening hit "+style);return
			var hp:float=e.hp
			g.attack(false)
			if e.hp!=hp: failed("Bypassed cooldown");return
			g.cooldown=0
			e.hp=e.max
			g.attack(false)
			var damage:float=e.max-e.hp
			if damage<=0 or damage>=e.max: failed("Basic "+style);return
			hits.append(ceili(e.max/damage))
		if hits[0]<5 or hits[1]>=hits[0]: failed("Progression "+str(hits));return
		print("PASS: ",style," basic hits at full health, fresh and level 4 geared ",hits)
	# Real realm ability damage is checked at both extremes of the relic bonus.
	for style in range(4):
		for equipped in [false,true]:
			var realm=g.trial.World.new()
			if not realm.add_player(2,"Balance",0,style): failed("Realm join");return
			var sim=realm.zones[0]
			var p:Dictionary=realm.players[2]
			p.expeditions=3 if equipped else 0
			p.relic=2 if equipped else 0
			for home in sim.HUNTS:
				p.p=home+Vector3.RIGHT*2
				sim.update_hunts()
				var target:Dictionary=sim.nearest_foe(p.p,3)
				if target.is_empty(): failed("Missing guardian");return
				p.power=0
				p.basic=0
				sim.perform(p,2)
				sim.perform(p,1)
				if target.hp<=0 or target.hp>=target.max_hp: failed("Realm opener");return
			realm.close()
	print("PASS: all four realm classes, three hunts each, signature plus basic survived with and without Prism and three sigils")
	g.queue_free()
	# Let the audio mixer release the last swing after the scene is freed.
	# Three uncapped headless frames can finish before a single audio mix.
	await create_timer(.35).timeout
	quit()
