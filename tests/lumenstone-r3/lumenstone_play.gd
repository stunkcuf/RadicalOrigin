extends SceneTree
var g:Node
var t:Node
var role:String
var dir:String
const PORT=24796
const NAMES=["Lumen Aster","Lumen Briar"]
func _initialize():run.call_deferred()
func fail(message:String):
	push_error(role+" "+message);quit(2)
func wait_for(check:Callable,seconds:=50)->bool:
	var deadline:=Time.get_ticks_msec()+seconds*1000
	while Time.get_ticks_msec()<deadline:
		if check.call():return true
		await create_timer(.05).timeout
	return false
func find_id(players:Dictionary,name_:String)->int:
	for id in players:
		if players[id].name==name_:return id
	return 0
func flag(name_:String):
	var f:=FileAccess.open(dir.path_join(name_),FileAccess.WRITE);f.store_string("ok");f.close()
func seen(name_:String)->bool:return FileAccess.file_exists(dir.path_join(name_))
func press(code:Key):
	t.input_event(g.qa_key(code))
	await create_timer(.2).timeout
func run():
	var args:=OS.get_cmdline_user_args()
	if not OS.get_environment("XDG_DATA_HOME").contains("lumenstone-isolated-play") or args.size()!=2:quit(3);return
	role=args[0];dir=args[1]
	var F=load("res://trail_commissions.gd")
	g=load("res://main.tscn").instantiate();root.add_child(g);t=g.trial
	Engine.max_fps=30
	if role=="server":
		t.start_dedicated(PORT,"127.0.0.1")
		if not t.running:fail("server not ready");return
		flag("server-ready")
		if not await wait_for(func():return t.sim.players.size()==2):fail("join");return
		var a:=find_id(t.sim.players,NAMES[0]);var b:=find_id(t.sim.players,NAMES[1])
		if a*b==0:fail("identity");return
		var pa:Dictionary=t.sim.players[a];var pb:Dictionary=t.sim.players[b]
		for p in [pa,pb]:p.p=F.point(0);p.travel_lock=0.;p.hub_cd=0.
		flag("positioned")
		if not await wait_for(func():return pa.ore==1 and seen("a-receipt") and seen("b-available")):fail("first personal harvest");return
		if pb.ore!=0:fail("shared reward");return
		print("PASS: Aster harvest acknowledged; Briar independently available")
		flag("b-harvest")
		if not await wait_for(func():return pb.ore==1 and seen("b-receipt")):fail("second personal harvest");return
		print("PASS: both distinct E requests harvested same vein independently")
		flag("done");await create_timer(1.0).timeout
		t.leave();quit();return
	var i:=int(role)
	if not t.begin(false,"127.0.0.1",PORT,{"name":NAMES[i],"people":4,"style":i},false,true):fail("begin");return
	if not await wait_for(func():return t.joined and t.frame.get("players",{}).size()==2 and seen("positioned") and t.field_mask==0 and t.outpost_art.get("field_deposits",[]).size()==21):fail("join/mask");return
	var id:=find_id(t.frame.players,NAMES[i])
	if not await wait_for(func():return t.frame.players[id].p.distance_to(F.point(0))<.1):fail("positioned receipt");return
	var d:Dictionary=t.outpost_art.field_deposits[0]
	var v:Node3D=d.vein_r3
	v.evaluate(v.global_position+Vector3.RIGHT*5.)
	if not d.root.visible or not v.growth.visible:fail("active render");return
	var h:int=v.host.get_instance_id()
	if i==1:
		if not await wait_for(func():return seen("a-receipt")):fail("A receipt");return
		v.evaluate(v.global_position+Vector3.RIGHT*5.)
		if t.field_mask!=0 or not v.growth.visible or t.frame.players[id].ore!=0:fail("B mask isolation");return
		flag("b-available")
		if not await wait_for(func():return seen("b-harvest")):fail("B signal");return
	await press(KEY_E)
	if not await wait_for(func():return t.frame.players[id].ore==1 and (t.field_mask&1)!=0):fail("harvest receipt");return
	v.evaluate(v.global_position+Vector3.RIGHT*5.)
	if v.growth.visible or not v.host.visible or v.host.get_instance_id()!=h:fail("spent state");return
	print("PASS: ",NAMES[i]," actual E, private accepted mask, unchanged host, hidden growth")
	flag("a-receipt" if i==0 else "b-receipt")
	if not await wait_for(func():return seen("done")):fail("done");return
	await press(KEY_ESCAPE)
	if not await wait_for(func():return not t.running):fail("exit");return
	g.queue_free();await process_frame;quit()
