extends "open_reach_qa.gd"
const CENTER=Vector3(87,0,34)
const WEST=CENTER-Vector3(6,0,0)
const EAST=CENTER+Vector3(6,0,0)
func mark(name_:String):
	var path:=OS.get_environment("RO_RELAY_FLAGS").path_join(name_)
	var f:=FileAccess.open(path,FileAccess.WRITE)
	f.store_string("observed");f.close()
func marked(name_:String)->bool:return FileAccess.file_exists(OS.get_environment("RO_RELAY_FLAGS").path_join(name_))
func mask()->int:return int(t.near_relays.get(0,{}).get("mask",-1))
func run():
	var args:=OS.get_cmdline_user_args()
	if args.size()!=4 or args[0]!="--isolated-local-qa" or not OS.get_environment("XDG_DATA_HOME").contains("relay-tls-client-"):failed("Isolated TLS QA required");return
	var phase:=args[1];var name_:String=args[2];var build:=int(args[3])
	g=load("res://main.tscn").instantiate();root.add_child(g);t=g.trial
	t.entry_path="user://test.server";t.hosted_origin="wss://localhost:24781"
	if not g.press_menu_button("Start Game") or not is_instance_valid(t.pass_field):failed("TLS entry");return
	t.pass_field.text=FileAccess.get_file_as_string("user://test.pass").strip_edges()
	if not g.press_menu_button("Sign in"):failed("Admission");return
	if not await wait_for(func():return not t.running and not t.selected_hero.is_empty()) or t.selected_hero.name!=name_:failed("Select existing hero");return
	if not g.press_menu_button("Enter Eldryth"):failed("Enter");return
	if not await wait_for(func():return t.joined and t.realm_build==build and t.supplies.size()==3 and hero().has("armor") and hero().has("weapon_choice") and not t.outpost_art.is_empty()):failed("Profile");return
	await create_timer(1.1).timeout
	var newer:bool=t.Release.BUILD>=3057
	var gear:Array=[3,1] if name_=="Rook" else [2,2]
	if hero().armor!=gear or hero().weapon_choice!=gear or hero().commissions!=2:failed("Same gear or progression");return
	var expected:Array=[0,1 if name_=="Rook" and phase=="forward" else 0,1 if name_=="Aster" and phase in ["restart","recovery","forward"] else 0]
	if t.supplies!=expected or hero().aether!=0:failed("Initial durable stock "+str(t.supplies));return
	if phase=="upgrade":
		var target:=CENTER if name_=="Rook" else WEST if name_=="Aster" else EAST
		if not await walk_to(target,1.35):failed("Walk to shelter");return
		if newer and not await wait_for(func():return mask()==0 and t.outpost_art.relays[0].root.visible):failed("Local capability and art");return
		mark(name_+"-ready")
		if not await wait_for(func():return marked("Rook-ready") and marked("Aster-ready") and marked("Briar-ready")):failed("Meet at shelter");return
		if name_=="Aster":
			if not t.prompt().contains("Light west"):failed("West prompt");return
			await g.send_key_qa(KEY_E)
			if not await wait_for(func():return mask()==1):failed("West shared state");return
			if not await wait_for(func():return mask()==3 and marked("Rook-checked")):failed("Both signals/legacy check");return
			if not await walk_to(CENTER,1.35) or not t.prompt().contains("Recover Wayfarer tonic"):failed("Cache prompt");return
			await g.send_key_qa(KEY_E)
			if not await wait_for(func():return mask()==4 and t.supplies==[0,0,1]):failed("Committed tonic");return
		elif name_=="Briar":
			if not await wait_for(func():return mask()==1):failed("Observed shared west");return
			if not t.prompt().contains("Light east"):failed("East prompt");return
			await g.send_key_qa(KEY_E)
			if not await wait_for(func():return mask()==3 and t.outpost_art.relays[0].unlocked.visible):failed("Observed shared open art");return
			mark("open")
			if not await wait_for(func():return mask()==4):failed("Observed shared depletion");return
			if t.supplies!=[0,0,0]:failed("Second player received extra reward");return
		else:
			if newer or not await wait_for(func():return marked("open")):failed("Legacy capability fixture");return
			await g.send_key_qa(KEY_E)
			await create_timer(.6).timeout
			if t.supplies!=[0,0,0]:failed("Legacy invisible reward");return
			mark("Rook-checked")
		print("PASS: ",name_," used real movement and input, client ",t.Release.BUILD,", stock ",t.supplies)
	elif phase in ["prior","recovery"] and newer:
		# New client on exact older authority must have no false shelter art,
		# phantom prompts or rewards at the normal-world coordinates.
		if not await walk_to(CENTER,1.35):failed("Previous server approach");return
		if not t.near_relays.is_empty() or t.outpost_art.relays[0].root.visible or t.prompt().contains("Signal shelter"):failed("Old server advertised new content");return
		await g.send_key_qa(KEY_E);await create_timer(.6).timeout
		if t.supplies!=expected:failed("Old server phantom reward");return
	elif phase=="recovery" and name_=="Rook":
		if not await walk_to(t.Sim.Herbs.point(Vector2i(-1,0)),1.6):failed("Recovery gathering");return
		await g.send_key_qa(KEY_E)
		if not await wait_for(func():return t.supplies==[0,1,0]):failed("Recovery material");return
	print("PASS: ",phase," realm ",build,", same ",name_," and progression")
	await g.send_key_qa(KEY_ESCAPE)
	if not await wait_for(func():return not t.running):failed("Exit");return
	g.queue_free();await process_frame;quit()
