extends "open_reach_qa.gd"

func run():
	var args:=OS.get_cmdline_user_args()
	if args.size()!=5 or args[0]!="--isolated-local-qa" or not OS.get_environment("XDG_DATA_HOME").contains("beacon-tls-"):
		failed("Isolated TLS QA required");return
	var phase:=args[1]
	var name_:String=args[2]
	var build:=int(args[3])
	var previous:=int(args[4])
	g=load("res://main.tscn").instantiate();root.add_child(g);t=g.trial
	t.entry_path="user://test.server";t.hosted_origin="wss://localhost:24781"
	if not g.press_menu_button("Start Game") or not is_instance_valid(t.pass_field):failed("TLS entry");return
	t.pass_field.text=FileAccess.get_file_as_string("user://test.pass").strip_edges()
	if not g.press_menu_button("Sign in"):failed("Admission");return
	if phase=="deny":
		if not await wait_for(func():return not t.running and not t.starting and g.find_children("*","Label",true,false).any(func(n):return n.text.contains("reopen your launcher to patch"))):
			failed("Legacy client not clearly denied");return
		if not t.selected_hero.is_empty() or t.joined:failed("Legacy admission mutated client session");return
		print("PASS: exact prior client denied with launcher patch guidance")
		g.queue_free();await process_frame;quit();return
	if not await wait_for(func():return not t.running and not t.selected_hero.is_empty()) or t.selected_hero.name!=name_:failed("Select same hero");return
	if not g.press_menu_button("Enter Eldryth"):failed("Enter");return
	if not await wait_for(func():return t.joined and t.realm_build==build and t.supplies.size()==3 and t.player_art.has(t.local_id()) and hero().has("weapon_choice")):
		failed("Same hero admitted");return
	if t.advancement!=[130,0,1,0] or hero().armor!=[3,2] or hero().weapon_choice!=[1,1] or hero().commissions!=2:failed("Durable gear/progress");return
	var mounted:=g.world.find_child("CapitalBeaconApprovedV1",true,false)!=null
	if mounted!=(build==3067):failed("Wrong geometry for authority build "+str(build));return
	if name_=="Rook" and t.supplies!=[0,previous,0] or name_=="Aster" and t.supplies!=[0,0,0]:failed("Durable herb count");return
	if phase=="upgrade":
		if not await wait_for(func():return t.frame.players.size()==2):failed("Both heroes in same realm");return
		var msg:="Beacon QA ready"
		t.send_chat(t.Social.REALM,msg)
		if not await wait_for(func():return t.chat_records.filter(func(e):return e.text==msg).size()==2):failed("Shared chat");return
	if phase=="recovery" and name_=="Rook":
		if not await walk_to(t.Sim.Herbs.point(Vector2i(-1,0)),1.6):failed("Recovery gathering");return
		await g.send_key_qa(KEY_E)
		if not await wait_for(func():return t.supplies==[0,previous+1,0]):failed("Recovery reward");return
	print("PASS: ",phase," ",name_," build ",build," matching geometry=",mounted," durable progression")
	await create_timer(.7).timeout
	await g.send_key_qa(KEY_ESCAPE)
	if not await wait_for(func():return not t.running):failed("Exit");return
	g.queue_free();await process_frame;quit()
