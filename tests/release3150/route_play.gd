extends SceneTree
var g
var t
var role:String
var dir:String
const PORT=24801
func _initialize():run.call_deferred()
func fail(message:String):
	push_error(role+" "+message);quit(2)
func flag(name_:String):
	var f:=FileAccess.open(dir.path_join(name_),FileAccess.WRITE);f.store_string("ok")
func seen(name_:String)->bool:return FileAccess.file_exists(dir.path_join(name_))
func wait_for(f:Callable,seconds:=40)->bool:
	var end:=Time.get_ticks_msec()+seconds*1000
	while Time.get_ticks_msec()<end:
		if f.call():return true
		await create_timer(.05).timeout
	return false
func hero()->Dictionary:return t.frame.get("players",{}).get(t.local_id(),{})
func run():
	var args:=OS.get_cmdline_user_args()
	if args.size()!=4 or not OS.get_environment("XDG_DATA_HOME").contains("route-play-isolated"):quit(3);return
	role=args[0];dir=args[1]
	if not ProjectSettings.load_resource_pack(args[2],true) or not ProjectSettings.load_resource_pack(args[3],true):fail("mount");return
	g=load("res://main.tscn").instantiate();root.add_child(g);t=g.trial
	Engine.max_fps=40
	var story=t.Sim.Story
	var site:Vector3=story.Land.SITES[0]
	var guide:Vector3=site+story.GUIDE
	if role=="server":
		t.start_dedicated(PORT,"127.0.0.1")
		if not t.running:fail("host");return
		flag("ready")
		if not await wait_for(func():return t.sim.players.size()==1):fail("join");return
		var id:int=t.sim.players.keys()[0]
		t.sim.players[id].p=site+Vector3(40,0,39)
		t.sim.players[id].travel_lock=0.
		flag("start")
		if not await wait_for(func():return bool(t.sim.players.get(id,{}).get("story",[0])[0]&story.TALK),65):fail("talk not registered");return
		print("PASS server: actual normal movement reached story guide and E recorded personal conversation; pos=",t.sim.players[id].p)
		flag("talked")
		if not await wait_for(func():return t.sim.players.is_empty(),15):fail("leave");return
		t.leave();quit();return
	if not t.begin(false,"127.0.0.1",PORT,{"name":"Route Aster","people":4,"style":1},false,true):fail("begin");return
	if not await wait_for(func():return t.joined and t.realm_build==3150 and seen("start") and hero().get("p",Vector3.ZERO).distance_to(site+Vector3(40,0,39))<2.):fail("join/position");return
	t.route_mode="story";t.story_chapter=0
	var deadline:=Time.get_ticks_msec()+60000
	var detours:=0
	var last:=Vector3.INF
	while Time.get_ticks_msec()<deadline:
		var me:=hero()
		if me.get("p",Vector3.ZERO).distance_to(guide)<=2.9:break
		var route:Dictionary=t.route()
		if not route.get("p") is Vector3:fail("no track "+str(route));return
		if route.get("detour",false) and route.p!=last:
			print("Client received detour ",route.p," destination=",route.get("destination")," current=",me.p)
			detours+=1;last=route.p
		var delta:Vector3=route.p-me.p
		t.send_move(Vector2(delta.x,delta.z).normalized())
		await create_timer(.025).timeout
	t.send_move(Vector2.ZERO)
	if detours==0 or hero().p.distance_to(guide)>3.5:fail("detours="+str(detours)+" pos="+str(hero().p));return
	print("PASS client: ",detours," distinct collision-aware turns, reached ",hero().p," guide ",guide)
	t.input_event(g.qa_key(KEY_E))
	if not await wait_for(func():return seen("talked"),10):fail("E");return
	t.leave();await create_timer(.5).timeout;quit()
