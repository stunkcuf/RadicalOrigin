extends SceneTree
var g:Node
var t:Node
var role:int
func _initialize():run.call_deferred()
func fail(reason:String):
	push_error(reason);quit(2)
func wait_for(f:Callable,seconds:=35.)->bool:
	var stop:=Time.get_ticks_msec()+int(seconds*1000)
	while Time.get_ticks_msec()<stop:
		if f.call():return true
		await process_frame
	return false
func click(action:String)->bool:
	t.party_controls.draw(t.hud,t,false)
	for b in t.party_controls.buttons:
		if b.action!=action:continue
		var event:=InputEventMouseButton.new()
		event.button_index=MOUSE_BUTTON_LEFT;event.position=b.rect.get_center();event.pressed=true
		t.input_event(event)
		await create_timer(.35).timeout
		return true
	print("Action unavailable: ",action," available=",t.party_controls.buttons.map(func(b):return b.action))
	return false
func key(code:Key,down:bool):
	var event:=InputEventKey.new()
	event.physical_keycode=code;event.keycode=code;event.pressed=down
	Input.parse_input_event(event);Input.flush_buffered_events()
func stop_walk():
	for code in [KEY_A,KEY_D,KEY_W,KEY_S]:key(code,false)
func walk_rendezvous()->bool:
	var P=t.StoryPact
	var limit:=Time.get_ticks_msec()+180000
	var log_time:=0
	while Time.get_ticks_msec()<limit:
		if t.story_pact_view.status==P.CHECK:stop_walk();return true
		if t.story_pact_view.status!=P.RENDEZVOUS:break
		var own:Dictionary=t.frame.players[t.local_id()]
		if own.hp<=0:break
		var target:Variant=t.route().get("p")
		if not target is Vector3:break
		var d:Vector3=target-own.p
		var at_guide:bool=own.p.distance_to(P.Story.Land.SITES[t.story_pact_view.region]+P.Story.GUIDE)<=P.Story.REACH-.7
		if at_guide or d.length()<1.:stop_walk()
		else:
			# Aim camera towards the collision-checked turn, then press W.
			# Discrete axes at fixed yaw otherwise cut across tight corners.
			t.yaw=atan2(-d.x,-d.z)
			key(KEY_A,false);key(KEY_D,false);key(KEY_S,false);key(KEY_W,true)
		if Time.get_ticks_msec()>log_time:
			print("Rendezvous ",role," pos=",own.p," target=",target," distance ",d.length())
			log_time=Time.get_ticks_msec()+10000
		await create_timer(.10).timeout
	stop_walk();return false
func run():
	var args:=OS.get_cmdline_user_args()
	if args.size()!=4 or args[0]!="--isolated-local-qa" or not OS.get_environment("XDG_DATA_HOME").contains("journey-client-"):fail("isolated QA");return
	role=int(args[1])
	if not ProjectSettings.load_resource_pack(args[2],true) or not ProjectSettings.load_resource_pack(args[3],true):fail("compiled pack mount");return
	g=load("res://main.tscn").instantiate();root.add_child(g);t=g.trial
	t.hosted_origin="wss://localhost:24781"
	if not g.press_menu_button("Start Game") or not is_instance_valid(t.pass_field):fail("Start Game");return
	t.pass_field.text=str(role).repeat(32)
	if not g.press_menu_button("Sign in"):fail("Sign in");return
	if not await wait_for(func():return not t.running and not t.selected_hero.is_empty()):fail("resume selection");return
	if t.selected_hero.name!="Journey QA "+str(role):fail("wrong identity");return
	if not g.press_menu_button("Enter Eldryth"):fail("Enter");return
	if not await wait_for(func():return t.joined and t.realm_build==3153 and not t.party_view.is_empty() and t.frame.players.size()==2):fail("two-client native handshake");return
	print("Authenticated existing hero ",role,"; exact native 3153")
	var other:=0
	for id in t.frame.players:
		if id!=t.local_id():other=id
	if role==1:
		if not await wait_for(func():return t.party_view.candidates.has(other)):fail("nearby candidate");return
		await g.send_key_qa(KEY_F2)
		if not await click("invite:"+str(other)):fail("invite");return
	else:
		if not await wait_for(func():return t.party_view.mode==1):fail("incoming invitation");return
		await g.send_key_qa(KEY_F2)
		if not await click("accept:"+str(t.party_view.token)):fail("Accept");return
	if not await wait_for(func():return t.party_view.members.size()==2 and t.story_pact_view.gid==t.party_view.gid):fail("party and story service");return
	if not await click("pact_page"):fail("open Story pact");return
	if role==1:
		if not await wait_for(func():return t.story_pact_view.get("next_region",0)>0):fail("leader next chapter");return
		if not await click("pact_journey:%d:%d"%[t.party_view.gid,t.story_pact_view.next_region]):fail("Plan next chapter");return
	if not await wait_for(func():return t.story_pact_view.status==t.StoryPact.RENDEZVOUS):fail("travel plan");return
	if not await click("pact_track") or t.current_route()!="pact_rendezvous":fail("opt-in route");return
	print("PASS: ",role," actual client invitation, Story Pact plan, individual route tracking")
	if not await walk_rendezvous():fail("physical rendezvous");return
	print("PASS: ",role," physically reached regional guide; all members present")
	await g.send_key_qa(KEY_F2)
	if not t.story_pact_open and not await click("pact_page"):fail("reopen pact");return
	if not await click("pact_ready:%d:%d"%[t.party_view.gid,t.story_pact_view.token]):fail("individual confirm");return
	if not await wait_for(func():return t.story_pact_view.status==t.StoryPact.ACTIVE):fail("active pact");return
	print("PASS: ",role," independent confirmation, real active regional pact")
	await create_timer(1.5).timeout
	t.request_exit()
	await wait_for(func():return not t.running,10)
	quit(0)
