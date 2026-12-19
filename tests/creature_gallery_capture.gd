extends "open_reach_qa.gd"
## Visual inspection of the six combat models inside the actual
## running world. The second capture test covers natural authority spawn/damage.

# Temporary inspection camera renders the real World and the same live enemy
# models and animation code used during encounters. No isolated model renderer.
func review(species:String,title:String,height:float,ring_size:float,file:String):
	var own:Vector3=hero().p
	var at:=own+(Vector3(3.0,0,-5.0) if height>4.0 else Vector3(-3.0,0,-4.0))
	at.y=t.realm_height(at)
	var n:Node3D=g.EnemyArt.create(g,at,{"id":species,"variant":1,"plate":height+.4,"ring":ring_size})
	n.rotation.y=PI
	var zoom:=maxf(1.0,height/2.7)
	var label:Label3D=g.floating(n,Vector3(0,height+.23,0),title,Color("#ffd1a0"))
	label.visibility_range_end=40
	var camera:=Camera3D.new()
	g.world.add_child(camera)
	camera.fov=48.
	camera.position=at+Vector3(1.5,2.55,5.6)*zoom
	camera.look_at(at+Vector3(0,height*.53,0))
	camera.make_current()
	g.EnemyArt.animate(n,0.0,"idle")
	await create_timer(.28).timeout
	await photo(file+"-Front")
	# Three-quarter stride samples visible front/back legs and shoulder roots.
	if height>4.0:
		# Rotate the model in front of the fixed unobstructed inspection camera.
		n.rotation.y=PI*.68
	else:
		camera.position=at+Vector3(4.9,2.65,2.4)*zoom
		camera.look_at(at+Vector3(0,height*.53,0))
	g.EnemyArt.animate(n,1.16,"move",0.,true)
	await create_timer(.28).timeout
	await photo(file+"-Stride")
	g.cam.make_current()
	camera.queue_free()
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
	if not await wait_for(func():return t.joined and t.realm_build==t.Release.BUILD and t.player_art.has(t.local_id())):failed("Admission");return
	# The four large rigs are reviewed in the clearing at Waystation so tall
	# crowns cannot get hidden in the meadow's tree canopy.
	for data in [
		["heartwood","HEARTWOOD COLOSSUS",4.5,1.60,"07-Heartwood-Colossus"],
		["warden","WARDEN",5.3,1.65,"08-Warden"],
		["vault","VAULT CUSTODIAN",4.1,1.45,"09-Vault-Custodian"],
		["tideglass","TIDEGLASS CUSTODIAN",4.6,1.45,"10-Tideglass-Custodian"]]:
		await review(data[0],data[1],data[2],data[3],data[4])
	if not await walk_to(Vector3(-26,0,-10),2.0):failed("Meadow inspection walk");return
	for data in [
		["forest","ROOTGUARD / THORNWEAVER",2.8,1.03,"01-Rootguard"],
		["dusk","HOWLER / DUSK REVENANT",2.5,1.04,"02-Howler"],
		["relay","RELAY STALKER",2.1,1.02,"03-Relay-Stalker"],
		["shore","SHORE WRAITH",2.6,.86,"04-Shore-Wraith"],
		["astral","ASTRAL PRISM",3.0,.92,"05-Astral-Prism"],
		["mitpal","ORDER SENTRY / RUNEKEEPER",3.0,1.15,"06-Order-Sentry"]]:
		await review(data[0],data[1],data[2],data[3],data[4])
	print("PASS: front and stride captures of all ten runtime creature rig IDs in Eldryth")
	await g.send_key_qa(KEY_ESCAPE)
	if not await wait_for(func():return not t.running):failed("Exit");return
	quit()
