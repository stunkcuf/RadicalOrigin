extends SceneTree
## Three independent real loopback clients; seeded already-viewed heroes.
## Server controls nearby and NPC/resource positioning only, not invitations or quest actions.
var g:Node
var t:Node
var role:String
var dir:String
const PORT=24795
const NAMES=["Support Aster","Support Briar","Support Rowan"]
func _initialize():run.call_deferred()
func fail(message:String):
	push_error(role+" "+message);quit(2)
func wait_for(check:Callable,seconds:=40)->bool:
	var deadline:=Time.get_ticks_msec()+seconds*1000
	while Time.get_ticks_msec()<deadline:
		if check.call():return true
		await create_timer(.05).timeout
	return false
func id_in(players:Dictionary,name_:String)->int:
	for id in players:
		if players[id].name==name_:return id
	return 0
func flag(name_:String):
	var f:=FileAccess.open(dir.path_join(name_),FileAccess.WRITE);f.store_string("ok");f.close()
func seen(name_:String)->bool:return FileAccess.file_exists(dir.path_join(name_))
func click(action:String)->bool:
	t.party_controls.draw(t.hud,t,false)
	for b in t.party_controls.buttons:
		if b.action!=action:continue
		var e:=InputEventMouseButton.new()
		e.button_index=MOUSE_BUTTON_LEFT;e.position=b.rect.get_center();e.pressed=true
		t.input_event(e)
		await create_timer(.3).timeout
		return true
	return false
func press(code:Key):
	t.input_event(g.qa_key(code))
	await create_timer(.2).timeout
func track(id:String)->bool:
	await press(KEY_J)
	if not t.adventure_log_page:return false
	t.adventure_log_switch(1)
	for page in range(20):
		if not await wait_for(func():return not t.adventure_log_boxes.is_empty()):return false
		var idx:int=t.adventure_log_drawn.find(id)
		if idx>=0:
			var e:=InputEventMouseButton.new()
			e.button_index=MOUSE_BUTTON_LEFT;e.pressed=true;e.position=t.adventure_log_boxes.buttons[idx].get_center()
			t.input_event(e)
			await process_frame
			return not t.journal_open
		if t.adventure_log_boxes.page+1>=t.adventure_log_boxes.pages:return false
		await press(KEY_PAGEDOWN)
	return false
func run():
	var args:=OS.get_cmdline_user_args()
	if not OS.get_environment("XDG_DATA_HOME").contains("party-quest-isolated") or args.size()<2:quit(3);return
	role=args[0];dir=args[1]
	if "--mount" in args:
		var bridge=load("res://release_bridge.gd").new()
		DirAccess.make_dir_recursive_absolute(bridge.CACHE)
		var flow:String=bridge.install_flow();bridge.free()
		if flow.is_empty() or not ProjectSettings.load_resource_pack(args[args.find("--mount")+1],true) or not ProjectSettings.load_resource_pack(flow,true):fail("mount");return
	g=load("res://main.tscn").instantiate();root.add_child(g);t=g.trial
	Engine.max_fps=30
	if role=="server":
		t.start_dedicated(PORT,"127.0.0.1")
		if not t.running:fail("cold server");return
		flag("cold-ready")
		if not await wait_for(func():return t.sim.players.size()==3):fail("cold joins");return
		for i in range(3):
			var id:=id_in(t.sim.players,NAMES[i])
			if id<=0:fail("cold identity");return
			var hero:Dictionary=t.sim.players[id]
			if hero.commission_active!=(i<2) or hero.ore!=(1 if i<2 else 0) or t.party_service.group(id)!=0:fail("cold state");return
		print("PASS: cold authority reloaded all three independent heroes, personal quest ore retained, group cleared")
		if not await wait_for(func():return seen("cold-0") and seen("cold-1") and seen("cold-2")):fail("client acknowledgment");return
		flag("cold-done");await create_timer(1.5).timeout
		t.leave();quit();return
	var i:=int(role)
	if not t.begin(false,"127.0.0.1",PORT,{"name":NAMES[i],"people":4,"style":i},false,true):fail("cold begin");return
	if not await wait_for(func():return t.joined and t.party_view.has("gid") and t.frame.players.has(t.local_id())):fail("cold join");return
	var me:Dictionary=t.frame.players[t.local_id()]
	if me.commission_active!=(i<2) or me.ore!=(1 if i<2 else 0) or t.party_view.gid!=0 or not t.party_quest_offer.is_empty():fail("cold client state");return
	print("PASS: same client hero cold resume, expected commission and ore; no old offer")
	flag("cold-"+role)
	if not await wait_for(func():return seen("cold-done")):fail("cold done");return
	await press(KEY_ESCAPE)
	if not await wait_for(func():return not t.running):fail("cold exit");return
	g.queue_free();await process_frame;quit()
