extends SceneTree
var P:Script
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
func run():
	var args:=OS.get_cmdline_user_args()
	if args.size()!=4 or args[0]!="--isolated-local-qa" or not OS.get_environment("XDG_DATA_HOME").contains("focus-client-"):fail("isolated QA");return
	role=int(args[1])
	if not ProjectSettings.load_resource_pack(args[2],true) or not ProjectSettings.load_resource_pack(args[3],true):fail("compiled pack mount");return
	P=load("res://realm_story_pact.gd")
	g=load("res://main.tscn").instantiate();root.add_child(g);t=g.trial
	t.hosted_origin="wss://localhost:24781"
	if not g.press_menu_button("Start Game") or not is_instance_valid(t.pass_field):fail("Start Game");return
	t.pass_field.text=("a" if role==1 else "b").repeat(32)
	if not g.press_menu_button("Sign in"):fail("Sign in");return
	if not await wait_for(func():return not t.running and not t.selected_hero.is_empty()):fail("resume selection");return
	if t.selected_hero.name!= "Focus QA "+str(role):fail("wrong identity");return
	if not g.press_menu_button("Enter Eldryth"):fail("Enter");return
	if not await wait_for(func():return t.joined and t.realm_build==3156 and not t.party_view.is_empty() and t.frame.players.size()==2 and t.frame.players[t.local_id()].p.distance_to(P.Story.Land.SITES[0]+P.Story.GUIDE)<3.5):fail("two-client native handshake");return
	print("Authenticated existing hero ",role,"; exact native 3156")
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
	if not await click("pact_page"):fail("story pact page");return
	if role==1:
		if not await wait_for(func():return t.story_pact_view.next_region==1 and t.story_pact_view.trail):fail("trail capability");return
		if not await click("pact_journey:%d:1"%t.party_view.gid):fail("chapter trail");return
	if not await wait_for(func():return t.story_pact_view.get("journey",false) and t.story_pact_view.status==P.CHECK):fail("trail proposal");return
	var own:int=t.local_id()
	var gid:int=t.party_view.gid
	var token:int=t.story_pact_view.token
	if not await click("pact_goal:%d:%d:%d"%[gid,token,role]):fail("kit goal control");return
	if not await wait_for(func():return t.story_pact_view.goals.get(own,0)==role):fail("goal ack");return
	if not await click("pact_ready:%d:%d"%[gid,token]):fail("confirm");return
	if not await wait_for(func():return t.story_pact_view.status==P.ACTIVE):fail("both confirmations");return
	await g.send_key_qa(KEY_F2)
	await g.send_key_qa(KEY_E)
	if not await wait_for(func():return t.journal_open and t.regional_reward_site()>=0):fail("story reward selection");return
	await g.send_key_qa(KEY_3)
	await g.send_key_qa(KEY_ENTER)
	if not await wait_for(func():return (int(t.frame.get("story",P.Story.EMPTY)[0])&P.Story.CLAIM)!=0 and t.supplies.size()==3 and t.supplies[1]==1):fail("actual saved chapter resin");return
	if not await wait_for(func():return t.story_pact_view.status==P.COMPLETE and t.story_pact_view.resin.get(own,false)):fail("complete receipt");return
	print("PASS actual client ",role," selected kit ",t.story_pact_view.goals[own]," and received 1 resin through personal chapter claim")
	await g.send_key_qa(KEY_F2)
	if not t.story_pact_open:
		if not await click("pact_page"):fail("reopen pact");return
	if not await click("pact_kit"):fail("track kit");return
	if t.current_route()!=P.Kits.route_key(role):fail("recipe route");return
	print("PASS recipe route ",t.current_route()," • ",t.raw_route())
	await create_timer(1.0).timeout
	t.request_exit()
	await wait_for(func():return not t.running,10)
	quit(0)
