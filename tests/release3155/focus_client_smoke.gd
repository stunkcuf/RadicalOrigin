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
func run():
	var args:=OS.get_cmdline_user_args()
	if args.size()!=4 or args[0]!="--isolated-local-qa" or not OS.get_environment("XDG_DATA_HOME").contains("focus-client-"):fail("isolated QA");return
	role=int(args[1])
	if not ProjectSettings.load_resource_pack(args[2],true) or not ProjectSettings.load_resource_pack(args[3],true):fail("compiled pack mount");return
	g=load("res://main.tscn").instantiate();root.add_child(g);t=g.trial
	t.hosted_origin="wss://localhost:24781"
	if not g.press_menu_button("Start Game") or not is_instance_valid(t.pass_field):fail("Start Game");return
	t.pass_field.text=("a" if role==1 else "b").repeat(32)
	if not g.press_menu_button("Sign in"):fail("Sign in");return
	if not await wait_for(func():return not t.running and not t.selected_hero.is_empty()):fail("resume selection");return
	if t.selected_hero.name!= "Focus QA "+str(role):fail("wrong identity");return
	if not g.press_menu_button("Enter Eldryth"):fail("Enter");return
	if not await wait_for(func():return t.joined and t.realm_build==3155 and not t.party_view.is_empty() and t.frame.players.size()==2 and t.frame.players[t.local_id()].p.x>35.):fail("two-client native handshake");return
	print("Authenticated existing hero ",role,"; exact native 3155")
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
	if not await click("focus:"+str(other)):fail("F2 focus");return
	if not await wait_for(func():return t.party_focus_id==other and t.current_route()=="party_support"):fail("focused selection not active");return
	var own:int=t.local_id()
	if role==1:
		if not await wait_for(func():return not t.selected_party_aid().is_empty()):fail("Interpose ready");return
		await g.send_key_qa(KEY_F7)
		if not await wait_for(func():return t.frame.players[own].power>0. and t.frame.players[other].invuln>0.,4.):fail("guard did not reach exact ally");return
		print("PASS: real Warrior F2 Focus + F7 granted ally protection; signature cooldown acknowledged")
		if not await wait_for(func():return t.frame.players[own].hp>10.,12.):fail("Warrior did not receive targeted mend");return
		print("PASS: real Warrior received focused mend HP ",t.frame.players[own].hp)
	else:
		if not await wait_for(func():return t.frame.players[own].invuln>0.,8.):fail("Cleric did not receive guard");return
		var prior:float=t.frame.players[other].hp
		if prior!=10. or not await wait_for(func():return not t.selected_party_aid().is_empty()):fail("mend ready");return
		await g.send_key_qa(KEY_F7)
		if not await wait_for(func():return t.frame.players[other].hp>prior and t.frame.players[own].power>0.,4.):fail("mend not acknowledged");return
		print("PASS: real Cleric F2 Focus + F7 restored ally HP ",prior," -> ",t.frame.players[other].hp)
	await create_timer(1.0).timeout
	t.request_exit()
	await wait_for(func():return not t.running,10)
	quit(0)
