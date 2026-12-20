extends "open_reach_qa.gd"
const Read=preload("res://enemy_cast_readout.gd")
const HOME=Vector3(160,0,-130)
func mark(label:String):
	var f:=FileAccess.open(OS.get_environment("RO_RELAY_FLAGS").path_join(label),FileAccess.WRITE)
	f.store_string("observed");f.close()
func marked(label:String)->bool:return FileAccess.file_exists(OS.get_environment("RO_RELAY_FLAGS").path_join(label))
func champion()->Dictionary:
	for e in t.frame.get("foes",{}).values():
		if e.max_hp==336. and e.p.distance_to(HOME)<34.:return e
	return {}
func run():
	var args:=OS.get_cmdline_user_args()
	if args.size()!=4 or args[0]!="--isolated-local-qa" or not OS.get_environment("XDG_DATA_HOME").contains("champion-link-tls-client-"):failed("Isolated TLS QA required");return
	var phase:=args[1];var name_:String=args[2];var build:=int(args[3]);var old:=name_=="Rook"
	g=load("res://main.tscn").instantiate();root.add_child(g);t=g.trial
	t.entry_path="user://test.server";t.hosted_origin="wss://localhost:24781"
	if not g.press_menu_button("Start Game") or not is_instance_valid(t.pass_field):failed("TLS entry");return
	t.pass_field.text=FileAccess.get_file_as_string("user://test.pass").strip_edges()
	if not g.press_menu_button("Sign in"):failed("Admission");return
	if not await wait_for(func():return not t.running and not t.selected_hero.is_empty()) or t.selected_hero.name!=name_:failed("Select hero");return
	if not g.press_menu_button("Enter Eldryth"):failed("Enter");return
	if not await wait_for(func():return t.joined and t.realm_build==build and t.supplies.size()==3 and hero().has("armor") and hero().has("weapon_choice") and t.player_art.has(t.local_id())):failed("Profile");return
	await create_timer(.8).timeout
	var baseline:int=130 if old else 65
	var won:=phase not in ["prior","upgrade"]
	var expected_stock:=[0,int(won)+int(old and phase=="forward"),0]
	if hero().aether!=(3 if won else 0) or t.advancement[0]!=baseline+(75 if won else 0) or hero().armor!=[3,1] or hero().weapon_choice!=[1,1] or hero().commissions!=2 or t.supplies!=expected_stock:failed("Gear/XP/balance/stock "+str([hero().aether,t.advancement,t.supplies]));return
	if t.Release.BUILD>=3065:
		var rings:Array=t.outpost_art.get("champions",[])
		if rings.size()!=2 or rings.any(func(n):return n.visible!=(build>=3063)):failed("No phantom rings on recovery or missing current art");return
	if phase=="upgrade":
		if not await wait_for(func():return t.frame.get("players",{}).size()==2):failed("Both peers share hub");return
		if not await walk_to(Vector3(25,0,-30),1.7):failed("Plaza exit");return
		if not await walk_to(Vector3(40,0,-90),1.6):failed("Southroad");return
		if not await walk_to(HOME+Vector3(-13,0,1),1.6):failed("Approach champion");return
		mark(name_+"-ready")
		if not await wait_for(func():return marked("Rook-ready") and marked("Aster-ready") and not champion().is_empty()):failed("Two peers near champion");return
		if not await walk_to(HOME+Vector3(-3,0,0),1.3):failed("Same combat position");return
		var id:int=champion().get("id",0)
		if id<=0:failed("Champion lost");return
		for j in range(10):
			await g.send_key_qa(KEY_TAB)
			if t.target_id==id:break
		if t.target_id!=id:failed("Actual player target");return
		if not await wait_for(func():return t.champion_link_view.get("stage",0)>0):failed("Co-op status packet");return
		mark(name_+"-position")
		if not await wait_for(func():return marked("Rook-position") and marked("Aster-position")):failed("Two peers positioned");return
		var deadline:=Time.get_ticks_msec()+35000
		while t.champion_link_view.get("stage",0)!=3 and Time.get_ticks_msec()<deadline:
			var foe:=champion()
			if foe.is_empty() or hero().hp<=0:failed("Champion or player lost");return
			if t.counter_status().get("state",0)==1 and hero().basic<=.05:
				await g.send_key_qa(KEY_1)
			elif not foe.cast.is_empty() and Read.describe(foe,hero().p).get("inside",false) and foe.wind<.62 and foe.wind>.20 and hero().dodge<=.05:
				t.yaw=atan2(hero().p.x-foe.p.x,hero().p.z-foe.p.z)
				await g.send_key_qa(KEY_SHIFT)
			elif hero().p.distance_to(foe.p)>4.:
				await walk_to(foe.p+Vector3(-2,0,0),1.3)
			if hero().hp<70. and hero().heal<=.05: await g.send_key_qa(KEY_3)
			await create_timer(.10).timeout
		if t.champion_link_view.get("stage",0)!=3:failed("No linked counter receipt "+str(t.champion_link_view));return
		if not t.prompt().contains("Linked"):failed("Linked gameplay prompt");return
		mark(name_+"-linked")
		if not await wait_for(func():return marked("Rook-linked") and marked("Aster-linked")):failed("Both accepted link");return
		print("PASS: ",name_," actual linked champion counters and private replicated status")
		var saw_fury:=false
		var saw_tell:=false
		var finish_at:=Time.get_ticks_msec()+35000
		while hero().aether!=3 and Time.get_ticks_msec()<finish_at:
			if hero().hp<=0:failed("Hero fell before reward");return
			var e:=champion()
			if e.is_empty():await create_timer(.10).timeout;continue
			if e.hp<=168.:
				saw_fury=true
				if t.foe_art.has(id):
					var plate:Label3D=t.foe_art[id].get_node("ChampionPlate")
					if plate.text.contains("Enraged"): mark("fury-visible")
			if not e.cast.is_empty():
				saw_tell=true
				if Read.describe(e,hero().p).get("inside",false) and e.wind<.64 and hero().dodge<=.05: await g.send_key_qa(KEY_SHIFT)
			elif hero().basic<=.05:
				await g.send_key_qa(KEY_1)
			if hero().hp<65. and hero().heal<=.05: await g.send_key_qa(KEY_3)
			await create_timer(.13).timeout
		if hero().aether!=3 or t.advancement[0]!=baseline+75:failed("Actual champion reward "+str([hero().aether,t.advancement,hero().hp]));return
		if not saw_fury or not saw_tell:failed("Never observed phase and warning");return
		if not marked("fury-visible"):failed("No enraged nameplate");return
		if not await wait_for(func():return t.near_loot.has(id)):failed("Personal salvage packet");return
		var drop:Dictionary=t.near_loot[id]
		if drop.kind!=1 or not await walk_to(drop.p,1.6):failed("Typed salvage approach");return
		await g.send_key_qa(KEY_E)
		if not await wait_for(func():return t.supplies==[0,1,0] and not t.near_loot.has(id)):failed("Actual personal E collection");return
		print("PASS: ",name_," actual coordinated champion victory, enrage and warned attack, reward 3 Aether / 75 XP, personal Sunresin, client ",t.Release.BUILD)
	elif phase=="recovery" and old:
		if not await walk_to(t.Sim.Herbs.point(Vector2i(-1,0)),1.6):failed("Recovery gathering");return
		await g.send_key_qa(KEY_E)
		if not await wait_for(func():return t.supplies==[0,2,0]):failed("Recovery material");return
	print("PASS: ",phase," realm ",build,", same ",name_," counters and gear")
	await g.send_key_qa(KEY_ESCAPE)
	if not await wait_for(func():return not t.running):failed("Exit");return
	g.queue_free();await process_frame;quit()
