extends SceneTree
var g:Node
var t:Node
func _initialize():run.call_deferred()
func fail(reason:String):push_error(reason);quit(2)
func wait_for(f:Callable,seconds:=35.)->bool:
	var stop:=Time.get_ticks_msec()+int(seconds*1000)
	while Time.get_ticks_msec()<stop:
		if f.call():return true
		await process_frame
	return false
func run():
	var args:=OS.get_cmdline_user_args()
	if args.size()!=4 or args[0]!="--isolated-local-qa" or not OS.get_environment("XDG_DATA_HOME").contains("interrupt-client-"):fail("isolated QA");return
	var role:=int(args[1])
	if not ProjectSettings.load_resource_pack(args[2],true) or not ProjectSettings.load_resource_pack(args[3],true):fail("compiled packs");return
	g=load("res://main.tscn").instantiate();root.add_child(g);t=g.trial
	t.hosted_origin="wss://localhost:24781"
	if not g.press_menu_button("Start Game") or not is_instance_valid(t.pass_field):fail("Start Game");return
	t.pass_field.text=("a" if role==1 else "b").repeat(32)
	if not g.press_menu_button("Sign in"):fail("Sign in");return
	if not await wait_for(func():return not t.running and not t.selected_hero.is_empty()):fail("resume");return
	if t.selected_hero.name!="Interrupt QA "+str(role):fail("wrong identity");return
	if not g.press_menu_button("Enter Eldryth"):fail("Enter");return
	if not await wait_for(func():return t.joined and t.realm_build==3157 and t.frame.get("players",{}).size()==2 and t.frame.get("foes",{}).has(990001)):fail("native handshake/fixture");return
	var own:int=t.local_id()
	print("Authenticated hero ",role,"; exact native 3157")
	if role==1:
		# Use real selection and keyboard event; no RPC injection.
		await g.send_key_qa(KEY_TAB)
		if t.target_id!=990001:fail("Tab did not select fixture enemy");return
		if not await wait_for(func():return t.selected_interrupt().get("id",0)==990001,10.):fail("open cast not available");return
		var serial:int=t.frame.foes[990001].sequence
		await g.send_key_qa(KEY_F7)
		if not await wait_for(func():return t.frame.players[own].power>0. and t.frame.foes.has(990001) and t.frame.foes[990001].sequence==serial and t.frame.foes[990001].cast.is_empty(),3.):fail("F7 not acknowledged by real authority");return
		print("PASS client Mage selected cast ",serial," with Tab and interrupted through F7; shared cooldown acknowledged")
	else:
		var initial:float=t.frame.players[own].hp
		if not await wait_for(func():return t.frame.foes.has(990001) and t.frame.foes[990001].sequence==1 and not t.frame.foes[990001].cast.is_empty(),10.):fail("Warrior did not observe warning");return
		if not await wait_for(func():return t.frame.foes.has(990001) and t.frame.foes[990001].cast.is_empty(),4.):fail("Warning did not clear");return
		await create_timer(.7).timeout
		if t.frame.players[own].hp!=initial:fail("Warrior damaged by canceled cast");return
		print("PASS client Warrior observed actual warning cancel; HP unchanged ",initial)
	await create_timer(1.).timeout
	t.request_exit();await wait_for(func():return not t.running,10)
	quit(0)
