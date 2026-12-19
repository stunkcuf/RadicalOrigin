extends "open_reach_qa.gd"
## Visual inspection of the six exact imported combat models inside the actual
## running world. The second capture test covers natural authority spawn/damage.

func lineup(species:Array,names:Array,file:String):
	var own:Vector3=hero().p
	var nodes:Array=[]
	for i in range(species.size()):
		var at:=own+Vector3((i-1)*3.0,0,-7.2)
		at.y=t.realm_height(at)
		var profile:Dictionary={"id":species[i],"variant":i%2,"plate":3.0,"ring":1.0}
		var n:Node3D=g.EnemyArt.create(g,at,profile)
		n.rotation.y=PI
		var label:Label3D=g.floating(n,Vector3(0,3.25,0),names[i],Color("#ffd1a0"))
		label.visibility_range_end=30
		nodes.append(n)
	t.yaw=0
	t.pitch=4.2
	t.distance=13.0
	await create_timer(.55).timeout
	await photo(file)
	for n in nodes:n.queue_free()
	await process_frame

func portrait(species:String,title:String,file:String):
	var own:Vector3=hero().p
	var at:=own+Vector3(2.15,0,-3.6)
	at.y=t.realm_height(at)
	var profile:Dictionary={"id":species,"variant":1,"plate":3.0,"ring":1.0}
	var n:Node3D=g.EnemyArt.create(g,at,profile)
	n.rotation.y=PI
	var label:Label3D=g.floating(n,Vector3(0,3.25,0),title,Color("#ffd1a0"))
	label.visibility_range_end=30
	t.yaw=-.18
	t.pitch=3.4
	t.distance=7.8
	await create_timer(.45).timeout
	await photo(file)
	n.queue_free()
	await process_frame

func run():
	var args:=OS.get_cmdline_user_args()
	if not "--isolated-local-qa" in args or FileAccess.file_exists("user://radical_origin_realm_keys.json"):failed("Fresh isolated QA required");return
	if args.size()==2:shots=args[1]
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.legacy_saves=true
	g.main_menu()
	t=g.trial
	if not g.press_menu_button("Play local realm"):failed("Title");return
	t.name_entry.text="Mira"
	t.race_entry.select(1)
	t.style_entry.select(0)
	if not g.press_menu_button("Enter Waystation"):failed("Creation");return
	if not await wait_for(func():return t.joined and t.realm_build==3032 and t.player_art.has(t.local_id())):failed("Admission");return
	await lineup(["forest","dusk","relay"],["Rootguard","Howler","Relay Stalker"],"GroundCreatures")
	await lineup(["shore","astral","mitpal"],["Shore Wraith","Astral Prism","Order Sentry"],"OtherCreatures")
	for data in [["forest","ROOTGUARD","Rootguard"],["dusk","HOWLER","Howler"],["relay","RELAY STALKER","RelayStalker"],["shore","SHORE WRAITH","ShoreWraith"],["astral","ASTRAL PRISM","AstralPrism"],["mitpal","ORDER SENTRY","OrderSentry"]]:
		await portrait(data[0],data[1],data[2])
	print("PASS: visually captured all six imported combat models in the actual running Eldryth world")
	await g.send_key_qa(KEY_ESCAPE)
	if not await wait_for(func():return not t.running):failed("Exit");return
	quit()
