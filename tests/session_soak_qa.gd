extends "open_reach_qa.gd"
## Up to eight independent clients exercise real native TLS and repeat sign-in,
## active movement/chat, personal gathering, clean exit and cold re-entry.
func all_chat(message:String,count:int,timeout_ms:=90000)->bool:
	# All independently authenticated senders must be seen; identical messages
	# from one peer cannot satisfy a roster-wide barrier.
	var limit:=Time.get_ticks_msec()+timeout_ms
	while Time.get_ticks_msec()<limit:
		var senders:Dictionary={}
		for e in t.chat_records:
			if e.channel==t.Social.REALM and e.text==message:senders[e.name]=true
		if senders.size()==count:return true
		await process_frame
	return false

func run():
	var args:=OS.get_cmdline_user_args()
	if args.size()!=6 or args[0]!="--isolated-local-qa" or not OS.get_environment("XDG_DATA_HOME").contains("session-soak-"):
		failed("Isolated soak only");return
	var name_:String=args[1]
	var round_:int=int(args[2])
	var seconds:int=int(args[3])
	var count:int=int(args[4])
	var build:int=int(args[5])
	var index:int=int(name_.get_slice(" ",2))
	if count<1 or count>8 or index<0 or index>=count: failed("Bounded test count");return
	var cell:Vector2i=[Vector2i(-1,0),Vector2i(0,0)][int(index%4>=2)]
	var kind:int=posmod(cell.x+cell.y,2)
	var prior:Array=[0,0,0];prior[kind]=round_
	var next:Array=prior.duplicate();next[kind]+=1
	g=load("res://main.tscn").instantiate();root.add_child(g);t=g.trial
	t.entry_path="user://test.server";t.hosted_origin="wss://localhost:24781"
	if not g.press_menu_button("Start Game") or not is_instance_valid(t.pass_field):failed("TLS entry");return
	t.pass_field.text=FileAccess.get_file_as_string("user://test.pass").strip_edges()
	if not g.press_menu_button("Sign in"):failed("Admission");return
	if not await wait_for(func():return not t.running and not t.selected_hero.is_empty()) or t.selected_hero.name!=name_:failed("Same hero");return
	if not g.press_menu_button("Enter Eldryth"):failed("Enter");return
	if not await wait_for(func():return t.joined and t.realm_build==build and t.supplies.size()==3 and t.player_art.size()==count):failed("Full shared roster");return
	if t.supplies!=prior or t.advancement!=[130,0,1,0] or hero().commissions!=2 or hero().armor!=[3,2] or hero().weapon_choice!=[1,1]:
		failed("Prior progression differs");return
	print("PASS: joined full roster ",name_," round ",round_)
	var spot:Vector3=t.Sim.Herbs.point(cell)
	if not await walk_to(Vector3(hero().p.x,0,23),1.6) or not await walk_to(spot,1.6):failed("Gather travel");return
	await g.send_key_qa(KEY_E)
	if not await wait_for(func():return t.supplies==next):failed("Personal reward");return
	# Back to the hub from gathering via actual movement; stay close to other
	# players and keep requesting valid actions rather than simply sleeping.
	var anchor:Vector3=hero().p
	for n in range(seconds/5):
		var msg:="Soak %d %d"%[round_,n]
		t.send_chat(t.Social.REALM,msg)
		if not await all_chat(msg,count):failed("Missing realm chat "+msg);return
		if not await walk_to(anchor+Vector3(3 if n%2==0 else -3,0,0),1.6):failed("Movement under load");return
		await create_timer(5.).timeout
		if not t.joined or t.link_stalled or t.frame.players.size()!=count or hero().hp<=0 or t.supplies!=next:
			failed("Stale or inconsistent session");return
		print("PASS: active tick ",n," ",name_)
	# All clients finished before departure. A separate final barrier prevents
	# a faster client's clean departure from being mistaken for lost peers.
	var done:="Soak done %d"%round_
	t.send_chat(t.Social.REALM,done)
	if not await all_chat(done,count):failed("Completion barrier");return
	await create_timer(.7).timeout
	await g.send_key_qa(KEY_ESCAPE)
	if not await wait_for(func():return not t.running):failed("Clean exit");return
	print("PASS: exit ",name_," round ",round_," reward ",round_+1)
	g.queue_free();await process_frame;quit()
