extends SceneTree
var W
var S
var B
var checks:=0
var fails:=0
func _initialize():run.call_deferred()
func check(ok:bool,label:String)->bool:
	checks+=1
	if not ok:fails+=1;push_error(label)
	return ok
func wait_for(call:Callable,seconds:=10.)->bool:
	var end:=Time.get_ticks_msec()+int(seconds*1000.)
	while Time.get_ticks_msec()<end:
		if call.call():return true
		await process_frame
	return false
func click(t,rect:Rect2):
	var bag=t.hud.bag
	var e:=InputEventMouseButton.new()
	e.button_index=MOUSE_BUTTON_LEFT;e.position=t.hud.size*.5+(rect.get_center()-bag.SIZE*.5)*bag.zoom(t.hud.size);e.pressed=true
	t.input_event(e)
	await create_timer(.25).timeout
func unit():
	var sim=S.new();sim.realm=true;sim.managed=true;sim.add_player(1,"Fixture",4,2)
	var p:Dictionary=sim.players[1]
	p.gear_set=0;p.resonance=0;p.commissions=0;p.aether=0
	var s:Dictionary=sim.snapshot();s.realm=true;s.phase="outpost";s.story=S.Story.EMPTY;s.world_counts=[1,0,0,0,0]
	var stock:=[0,0,0]
	var advance:=[0,0,0,0]
	check(W.kit_rank("kit_recipe_0")==0 and W.kit_rank("kit_recipe_5")==0,"invalid route")
	for rank_ in range(1,5):
		p.armor=[0,0];p.weapon_choice=[0,0];p.relic=0;p.relics=0;p.commissions=0;p.gear_set=0;p.resonance=0;p.aether=0;p.expeditions=0;p.atlas=0
		var before:Dictionary=p.duplicate(true)
		var plan:Dictionary=W.kit_plan(rank_,p,stock,advance)
		var pair:Array=S.Loadouts.remaining(p,rank_)
		check(W.kit_rank(W.kit_key(rank_))==rank_,"route round trip")
		check(plan.total==[pair[0]+S.Gear.cost(S.Resonance.RELICS[rank_]),pair[1]] and plan.missing==plan.total and plan.count==0,"complete cost")
		check(W.full_kit_route(rank_,s,p,stock,advance,3142).detail.contains("0/2"),"actual commission route")
		check(p==before,"read only")
		p.commissions=2;p.aether=20;stock=[0,20,0]
		var goal:Dictionary=W.full_kit_route(rank_,s,p,stock,advance,3142)
		check(goal.p is Vector3 and goal.detail.contains("0 Aether"),"forge route")
		p.armor=[3,S.Loadouts.chest(rank_)];p.weapon_choice=[3,S.Loadouts.weapon(rank_)];p.gear_set=rank_
		plan=W.kit_plan(rank_,p,stock,advance)
		check(plan.pair==[0,0] and plan.relic_price==S.Gear.cost(S.Resonance.RELICS[rank_]),"remaining relic only")
		goal=W.full_kit_route(rank_,s,p,stock,advance,3142)
		if rank_>=3:check(goal.detail.contains("Prism unlock"),"prism gate")
		else:check(goal.p is Vector3,"relic forge")
		p.relic=S.Resonance.RELICS[rank_];p.relics=7
		advance=[300,0,0,0]
		check(W.full_kit_route(rank_,s,p,stock,advance,3142).line.begins_with("K • train"),"train earned ranks")
		var other:=posmod(S.Resonance.RANK_INDEX[rank_],3)+1
		var off:=[300,0,0,0];off[other]=2
		check(W.full_kit_route(rank_,s,p,stock,off,3142).p is Vector3,"respec forge")
		advance[S.Resonance.RANK_INDEX[rank_]]=2
		p.expeditions=1;p.atlas=S.Atlas.COMPLETE
		check(not W.kit_plan(rank_,p,stock,advance).done,"ack required")
		p.resonance=rank_
		check(W.kit_plan(rank_,p,stock,advance).done and W.kit_plan(rank_,p,stock,advance).count==5,"all five and ack")
		check(W.full_kit_route(rank_,s,p,stock,advance,3142).line.contains("Full kit ready"),"completion")
		p.relic=0
		check(not W.kit_plan(rank_,p,stock,advance).done,"stow invalidates old ack")
		p.hp=0.
		check(W.full_kit_route(rank_,s,p,stock,advance,3142).line.contains("Downed"),"downed guard")
		p.hp=p.max_hp
		advance=[0,0,0,0];stock=[0,0,0]
	check(W.kit_plan(1,p,[],advance).is_empty(),"missing stock")
	check(W.kit_plan(1,p,stock,[]).is_empty(),"missing advancement")
	check(W.kit_plan(0,p,stock,advance).is_empty(),"invalid rank")
func play():
	var g=load("res://main.tscn").instantiate();root.add_child(g)
	await process_frame
	check(root.find_children("*","Label",true,false).any(func(l):return String(l.text).contains("Build 3146")),"running title")
	g.legacy_saves=true;g.main_menu()
	var t=g.trial
	if not check(g.press_menu_button("Play local realm") and g.press_menu_button("Continue local hero"),"continue copied hero"):return
	if not check(await wait_for(func():return t.joined and t.frame.players.get(t.local_id(),{}).has("resonance") and t.advancement.size()==4,30.),"accepted snapshot"):return
	t.realm_build=3142
	var id:int=t.local_id()
	var server=t.local_server
	var p:Dictionary=server.sim.players[id]
	# Controlled route fixture at the real forge; test actions still use
	# the real Bag and K controls and local authoritative transaction.
	p.p=S.WORKSHOP
	if not check(await wait_for(func():return t.can_use_armory() and t.can_swap_relics()),"safe forge"):return
	var old:int=p.aether
	var old_resin:int=t.supplies[1]
	var bag=t.hud.bag
	await g.send_key_qa(KEY_I)
	await click(t,bag.SET_TAB);await click(t,bag.set_rect(2));await click(t,bag.TRACK)
	check(t.route_mode==W.kit_key(2) and not t.armory_open and not t.inventory_open,"real track click closes bag")
	check(t.route().line.contains("forge"),"tracked forge")
	check(p.aether==old and t.supplies[1]==old_resin,"tracking never spends")
	await g.send_key_qa(KEY_I);await click(t,bag.SET_TAB);await click(t,bag.set_rect(2));await click(t,bag.WORKSHOP_PAIR)
	if not check(await wait_for(func():return t.frame.players[id].gear_set==2),"accepted paired craft"):return
	check(await wait_for(func():return t.frame.players[id].aether==old-5 and t.supplies[1]==old_resin-4 and t.can_swap_relics()),"exact pair price")
	check(t.route().line.contains("relic"),"next step after accepted pair")
	await create_timer(1.).timeout
	print("Before relic ",t.armory_open," ",t.inventory_open," category ",bag.category," selected ",bag.set_choice," safe ",t.can_swap_relics()," forge ",t.can_use_armory()," Aether ",t.frame.players[id].aether," stock ",t.supplies)
	await click(t,bag.WORKSHOP_RELIC)
	if not check(await wait_for(func():return t.frame.players[id].relic==S.Gear.HEARTROOT),"accepted relic craft"):return
	check(await wait_for(func():return t.frame.players[id].aether==old-7),"exact relic price")
	await g.send_key_qa(KEY_ESCAPE)
	check(t.route().line.contains("train"),"next step is mastery")
	await g.send_key_qa(KEY_K);await g.send_key_qa(KEY_2)
	if not check(await wait_for(func():return t.advancement[2]==1),"accepted rank one"):return
	await g.send_key_qa(KEY_2)
	if not check(await wait_for(func():return t.advancement[2]==2 and t.frame.players[id].resonance==2),"accepted rank two and resonance"):return
	check(t.route().line.contains("Full kit ready"),"actual full kit completion")
	print("Actual Renewal kit: pair + relic + two ranks, Aether ",old," -> ",t.frame.players[id].aether,", resin ",old_resin," -> ",t.supplies[1],", resonance ",t.frame.players[id].resonance)
	await g.send_key_qa(KEY_ESCAPE)
	t.leave("QA complete");await create_timer(.5).timeout
	g.main_menu();t=g.trial
	if not check(g.press_menu_button("Play local realm") and g.press_menu_button("Continue local hero"),"cold continue"):return
	if not check(await wait_for(func():return t.joined and t.frame.players.get(t.local_id(),{}).get("resonance",0)==2 and t.advancement.size()==4,30.),"cold kit acknowledged"):return
	var after:Dictionary=t.frame.players[t.local_id()]
	check(after.aether==old-7 and t.supplies[1]==old_resin-4 and t.advancement==[300,0,2,0],"cold durable cost and ranks")
	check(W.kit_plan(2,after,t.supplies,t.advancement).done,"cold kit remains complete")
	t.leave("QA complete");await create_timer(.5).timeout
	g.queue_free();await process_frame
func run():
	var args:=OS.get_cmdline_user_args()
	if not OS.get_environment("XDG_DATA_HOME").contains("kit-path-isolated"):quit(3);return
	if "--mount-bridge" in args:
		var bridge=load("res://release_bridge.gd").new()
		DirAccess.make_dir_recursive_absolute(bridge.CACHE)
		var f:=FileAccess.open(bridge.CACHE.path_join("3146-%s.pck"%bridge.FLOW_HASH),FileAccess.WRITE);f.store_string("bad cache");f.close()
		var payload:String=bridge.install_flow()
		if not check(not payload.is_empty() and bridge.check(payload,bridge.FLOW_HASH,bridge.FLOW_BYTES),"exact payload installation"):quit(3);return
		check(bridge.install_flow()==payload,"warm cache")
		bridge.free()
		if not check(ProjectSettings.load_resource_pack(args[args.find("--mount-bridge")+1],true) and ProjectSettings.load_resource_pack(payload,true),"mounted base and cumulative script overlay"):quit(3);return
	W=load("res://realm_wayfinder.gd");S=load("res://trial_sim.gd");B=load("res://realm_inventory.gd")
	check(load("res://release_info.gd").BUILD==3146,"client build")
	unit()
	if "--play" in args:await play()
	print("Full kit QA ",checks-fails,"/",checks)
	quit(2 if fails else 0)
