extends "open_reach_qa.gd"
const CENTER=Vector3(87,0,34)
const WEST=CENTER-Vector3(6,0,0)
const EAST=CENTER+Vector3(6,0,0)
func mark(name_:String):
	var f:=FileAccess.open(OS.get_environment("RO_RELAY_FLAGS").path_join(name_),FileAccess.WRITE)
	f.store_string("observed")
func marked(name_:String)->bool:return FileAccess.file_exists(OS.get_environment("RO_RELAY_FLAGS").path_join(name_))
func mask()->int:return int(t.near_relays.get(0,{}).get("mask",-1))
func board()->bool:
	await g.send_key_qa(KEY_J)
	return t.journal_open and t.journey_page and t.journey_cards().size()==4
func run():
	var args:=OS.get_cmdline_user_args()
	if args.size()!=4 or args[0]!="--isolated-local-qa" or not OS.get_environment("XDG_DATA_HOME").contains("shelter-route-tls-client-"):failed("Isolated TLS QA required");return
	var phase:=args[1];var name_:String=args[2];var build:=int(args[3]);var rook:=name_=="Rook"
	g=load("res://main.tscn").instantiate();root.add_child(g);t=g.trial
	t.entry_path="user://test.server";t.hosted_origin="wss://localhost:24781"
	if not g.press_menu_button("Start Game") or not is_instance_valid(t.pass_field):failed("TLS entry");return
	t.pass_field.text=FileAccess.get_file_as_string("user://test.pass").strip_edges()
	if not g.press_menu_button("Sign in"):failed("Admission");return
	if not await wait_for(func():return not t.running and not t.selected_hero.is_empty()) or t.selected_hero.name!=name_:failed("Select existing hero");return
	if not g.press_menu_button("Enter Eldryth"):failed("Enter");return
	if not await wait_for(func():return t.joined and t.realm_build==build and t.supplies.size()==3 and hero().has("armor") and hero().has("weapon_choice") and t.advancement.size()==4):failed("Profile");return
	var gear:Array=[3,1] if rook else [2,2]
	var xp:Array=[130,1,0,0] if rook else [65,0,0,0]
	if hero().armor!=gear or hero().weapon_choice!=gear or hero().commissions!=2 or t.advancement!=xp or hero().aether!=0:failed("Durable fields");return
	var earned:=phase not in ["prior","upgrade"]
	if t.supplies!=[0,int(rook and phase=="forward"),int(earned)]:failed("Initial durable supplies");return
	if phase=="upgrade":
		if not await walk_to(Vector3(42,0,20),1.5):failed("Approach");return
		if not await wait_for(func():return mask()==0):failed("Shelter advertised");return
		if rook:
			if not await walk_to(WEST,1.3):failed("West approach");return
			if not await wait_for(func():return marked("tracked")):failed("Partner tracked");return
			await g.send_key_qa(KEY_E)
			if not await wait_for(func():return mask()==1):failed("West shared signal");return
		else:
			if not await board() or t.journey_cards()[3].action!="signal_shelter":failed("Nearby J card");return
			var seq:int=t.action_seq
			await g.send_key_qa(KEY_4)
			if t.journal_open or t.current_route()!="signal_shelter" or t.action_seq!=seq or t.route().p!=WEST:failed("Track without input, west marker");return
			mark("tracked")
			if not await wait_for(func():return mask()==1 and t.route().p==EAST):failed("Partner lit west, follow east");return
			if not await walk_to(EAST,1.3):failed("Follow remaining post");return
			await g.send_key_qa(KEY_E)
		if not await wait_for(func():return mask()==3):failed("Both lit, personal claim ready");return
		if not rook and t.route().p!=CENTER:failed("Personal cache marker");return
		if not await walk_to(CENTER,1.3):failed("Cache approach");return
		await g.send_key_qa(KEY_E)
		if not await wait_for(func():return mask()==4 and t.supplies==[0,0,1]):failed("Personal claim");return
		if not rook:
			if t.route().p!=null:failed("Marker cleared on confirmed claim");return
			if not await board() or t.journey_cards()[3].action!="ashglass":failed("Expedition suggestion restored");return
			await g.send_key_qa(KEY_ESCAPE)
		mark(name_+"-claimed")
		if not await wait_for(func():return marked("Rook-claimed") and marked("Aster-claimed")):failed("Both personal claims");return
		await g.send_key_qa(KEY_E);await create_timer(.6).timeout
		if t.supplies!=[0,0,1]:failed("Duplicate reward");return
		print("PASS: ",name_," client ",t.Release.BUILD," shared shelter and separate tonic, repeat denied")
	elif phase=="recovery" and rook:
		if not await walk_to(t.Sim.Herbs.point(Vector2i(-1,0)),1.6):failed("Recovery gather");return
		await g.send_key_qa(KEY_E)
		if not await wait_for(func():return t.supplies==[0,1,1]):failed("New recovery reward");return
	print("PASS: ",phase," realm ",build,", same ",name_," counters and equipment")
	await g.send_key_qa(KEY_ESCAPE)
	if not await wait_for(func():return not t.running):failed("Exit");return
	g.queue_free();await process_frame;quit()
