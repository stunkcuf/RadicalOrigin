extends SceneTree
# Isolated real LAN server/client; fixtures position the hero at actual
# chapter sites. Evidence, combat, claims, item fitting, and drinking must
# traverse the same player inputs and real authority as ordinary play.
var g:Node
var t:Node
var role:String
var dir:String
const PORT=24796
const NAME="Charm Aster"
func _initialize():run.call_deferred()
func fail(message:String):
	push_error(role+" "+message);quit(2)
func wait_for(check:Callable,seconds:=45)->bool:
	var deadline:=Time.get_ticks_msec()+seconds*1000
	while Time.get_ticks_msec()<deadline:
		if check.call():return true
		await create_timer(.05).timeout
	return false
func flag(n:String):
	var f:=FileAccess.open(dir.path_join(n),FileAccess.WRITE);f.store_string("ok");f.close()
func seen(n:String)->bool:return FileAccess.file_exists(dir.path_join(n))
func press(code:Key):
	t.input_event(g.qa_key(code));await create_timer(.25).timeout
func click(box:Rect2):
	var bag=t.hud.bag
	var e:=InputEventMouseButton.new()
	e.button_index=MOUSE_BUTTON_LEFT;e.position=t.hud.size*.5+(box.get_center()-bag.SIZE*.5)*bag.zoom(t.hud.size)
	e.pressed=true;t.input_event(e);await create_timer(.35).timeout
func hero()->Dictionary:return t.frame.get("players",{}).get(t.local_id(),{})
func run():
	var args:=OS.get_cmdline_user_args()
	if not OS.get_environment("XDG_DATA_HOME").contains("charm-attunement-play") or args.size()!=4:quit(3);return
	role=args[0];dir=args[1]
	if not ProjectSettings.load_resource_pack(args[2],true) or (args[3]!="none" and not ProjectSettings.load_resource_pack(args[3],true)):fail("mount exact pack");return
	g=load("res://main.tscn").instantiate();root.add_child(g);t=g.trial
	Engine.max_fps=30
	var S=t.Sim
	var story=S.Story
	var C=S.Charms
	if role=="server":
		t.start_dedicated(PORT,"127.0.0.1")
		if not t.running:fail("server not ready");return
		flag("server-ready")
		if not await wait_for(func():return t.sim.players.size()==1):fail("client");return
		var p:Dictionary=t.sim.players.values()[0]
		p.p=Vector3.ZERO;p.travel_lock=0.;p.hub_cd=0.
		flag("fit-ready")
		if not await wait_for(func():return C.current(p)==1 and seen("track-0")):fail("equip and track");return
		for region in [0,1]:
			var site:Vector3=story.Land.SITES[region]
			p.p=site+story.SHARDS[2];p.hub_cd=0.;flag("evidence-"+str(region))
			if not await wait_for(func():return p.story[region]&4):fail("actual E evidence");return
			var last:int=story.Lore.REGIONS[region].count-1
			p.p=story.home(region,last)+Vector3(0,0,5);p.travel_lock=0.;flag("guardian-"+str(region))
			if not await wait_for(func():return p.story[region]&(8<<last),100):fail("actual guardian credited");return
			p.p=site+story.GUIDE;p.hub_cd=0.;flag("return-"+str(region))
			if not await wait_for(func():return p.story[region]&story.CLAIM):fail("actual chapter claim");return
			if C.rank(p,1)!=region+2:fail("authority rank "+str(C.rank(p,1)));return
			if not await wait_for(func():return seen("rank-"+str(region))):fail("client updated rank");return
		# Actual tonic use, after the two ordinary claims.
		p.p=Vector3.ZERO;p.hp=10.;p.heal=0.;p.hub_cd=0.;p.recall_combat=0.;var n:int=p.supplies[2]
		flag("tonic-ready")
		if not await wait_for(func():return p.supplies[2]==n-1):fail("ordinary tonic input");return
		if absf(p.hp-95.)>.05:fail("expected exactly 85 HP from mastered charm, actual "+str(p.hp));return
		print("PASS: personal seals raised charm to III; actual tonic 10 → ",p.hp," HP; one tonic consumed")
		flag("done")
		if not await wait_for(func():return t.sim.players.is_empty()):fail("normal exit");return
		t.leave();quit();return
	if not t.begin(false,"127.0.0.1",PORT,{"name":NAME,"people":4,"style":1},false,true):fail("begin");return
	if not await wait_for(func():return t.joined and t.realm_build==3148 and hero().has("charm") and seen("fit-ready")):fail("join");return
	if C.rank(hero(),1,t.frame.story,t.realm_build)!=1:fail("starting rank");return
	await press(KEY_I);var bag=t.hud.bag
	await click(bag.CHARM_TAB);await click(bag.charm_rect(1))
	if bag.category!=5 or not bag.charm_offer(hero(),1,t.can_swap_relics()):fail("rank I earned charm button");return
	await click(bag.PRIMARY)
	if not await wait_for(func():return hero().charm==1):fail("fit via bag");return
	await click(bag.TRACK)
	if t.route_mode!="story" or t.story_chapter!=0 or t.inventory_open or t.armory_open:fail("track exact first chapter");return
	flag("track-0")
	for region in [0,1]:
		var site:Vector3=story.Land.SITES[region]
		if not await wait_for(func():return seen("evidence-"+str(region)) and hero().p.distance_to(site+story.SHARDS[2])<2.):fail("evidence fixture");return
		await press(KEY_E)
		if not await wait_for(func():return t.frame.story[region]&4):fail("personal E credit");return
		if t.journal_open:await press(KEY_ESCAPE)
		var last:int=story.Lore.REGIONS[region].count-1
		if not await wait_for(func():return seen("guardian-"+str(region)) and hero().p.distance_to(story.home(region,last))<8.):fail("guardian fixture");return
		for k in range(300):
			if t.frame.story[region]&(8<<last):break
			if hero().hp<=0:fail("downed");return
			var e:Dictionary=t.selected_target()
			if e.is_empty() or e.get("chapter",-1)!=region:t.input_event(g.qa_key(KEY_TAB))
			t.input_event(g.qa_key(KEY_1))
			if k>=3:t.input_event(g.qa_key(KEY_2))
			if hero().hp<70:t.input_event(g.qa_key(KEY_3))
			await create_timer(.25).timeout
		if not t.frame.story[region]&(8<<last):fail("guardian credit");return
		if not await wait_for(func():return seen("return-"+str(region)) and hero().p.distance_to(site+story.GUIDE)<2.):fail("return fixture");return
		await press(KEY_E)
		if not t.journal_open or not t.story_page:fail("normal reward panel");return
		await press(KEY_2);await press(KEY_ENTER)
		if not await wait_for(func():return t.frame.story[region]&story.CLAIM and C.rank(hero(),1,t.frame.story,t.realm_build)==region+2):fail("rank after claim");return
		await press(KEY_ESCAPE);await press(KEY_I);await click(bag.CHARM_TAB);await click(bag.charm_rect(1))
		var next:int=C.next_region(hero(),1,t.frame.story,t.realm_build)
		if region==0:
			await click(bag.TRACK)
			if next!=1 or t.route_mode!="story" or t.story_chapter!=1 or t.inventory_open or t.armory_open:fail("track exact second chapter");return
		else:
			if next!=-1 or not C.goal(hero(),1,t.frame.story,t.realm_build).contains("Rank III"):fail("mastery detail");return
			await click(bag.TRACK)
			if not t.inventory_open:fail("mastered tracking must not reroute");return
			await press(KEY_ESCAPE)
		print("PASS: actual rank ",region+2," after personal chapter, next=",next)
		flag("rank-"+str(region))
	if not await wait_for(func():return seen("tonic-ready") and hero().hp<11.):fail("tonic fixture");return
	await press(KEY_5)
	if not await wait_for(func():return seen("done") and hero().hp>94.):fail("client healed");return
	await press(KEY_ESCAPE)
	if not await wait_for(func():return not t.running):fail("normal exit");return
	g.queue_free();await process_frame;quit()
