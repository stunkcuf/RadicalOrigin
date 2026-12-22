extends SceneTree
# Preload after mounting would resolve old source if called before pack; use actual bag constants at runtime.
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
func click(at:Vector2):
	var e:=InputEventMouseButton.new()
	e.button_index=MOUSE_BUTTON_LEFT;e.pressed=true;e.position=at
	t.input_event(e)
	await process_frame
func bag_click(at:Vector2):
	var h=t.hud
	var bag=h.bag
	await click((at-bag.SIZE*.5)*bag.zoom(h.size)+h.size*.5)
func trade_click(command:String)->bool:
	t.trade_controls.draw(t.hud,t,false)
	for b in t.trade_controls.buttons:
		if b.action==command:
			await click(b.rect.get_center())
			return true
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
	if not await wait_for(func():return t.joined and t.realm_build==3159 and t.frame.get("players",{}).size()==2 and t.can_use_armory() and t.can_swap_relics()):fail("native handshake/forge");return
	print("Authenticated hero ",role,"; exact authority 3159; safe Waystation forge")
	if role==1:
		if t.supplies!=[12,6,0]:fail("wrong preseed stock");return
		await g.send_key_qa(KEY_I)
		if not t.armory_open:fail("bag didn't open");return
		await bag_click(Vector2(957,476))
		await bag_click(Vector2(957,476))
		if t.hud.bag.brew_count!=3:fail("quantity controls");return
		await bag_click(Vector2(478,565))
		if not await wait_for(func():return t.supplies==[6,3,3],5.):fail("actual brew not committed");return
		print("PASS: inventory quantity + twice, Brew ×3, authoritative pouch [6,3,3].")
		await g.send_key_qa(KEY_I)
	await g.send_key_qa(KEY_O)
	if not t.trade_open:fail("trade UI");return
	if role==1:
		if not await wait_for(func():return not t.trade_view.get("candidates",[]).is_empty(),8.):fail("eligible partner");return
		var candidate:int=t.trade_view.candidates[0]
		if not await trade_click("invite:"+str(candidate)):fail("invite GUI");return
		if not await wait_for(func():return t.trade_view.get("status",0)==3,8.):fail("trade open");return
		await create_timer(.25).timeout
		if not await trade_click("plus:2") or not await trade_click("plus:2"):fail("edit offer GUI");return
		if not await trade_click("offer"):fail("update offer GUI");return
		if not await wait_for(func():return t.trade_view.get("own",[])==[0,0,2],5.):fail("revision receipt");return
		await create_timer(.25).timeout
		if not await trade_click("confirm"):fail("confirm GUI");return
		if not await wait_for(func():return t.trade_view.get("status",0)==4 and t.supplies==[6,3,1],8.):fail("trade receipt/stock");return
		print("PASS: gift 2 crafted tonics; exact sender balance [6,3,1].")
	else:
		if not await wait_for(func():return t.trade_view.get("status",0)==2,15.):fail("receive invite");return
		if not await trade_click("accept"):fail("accept GUI");return
		if not await wait_for(func():return t.trade_view.get("status",0)==3 and t.trade_view.get("their",[])==[0,0,2] and t.trade_view.get("other_confirmed",false),10.):fail("partner revision/consent");return
		if not await trade_click("confirm"):fail("recipient confirmation GUI");return
		if not await wait_for(func():return t.trade_view.get("status",0)==4 and t.supplies==[0,0,2],8.):fail("recipient balance");return
		print("PASS: recipient accepted exact revision and received 2 tonics.")
	await create_timer(.5).timeout
	t.request_exit();await wait_for(func():return not t.running,10)
	quit(0)
