extends "open_reach_qa.gd"
## Normal player entry, invitations in isolated TLS, current returning client
## and an exact prior client holds the real expedition. No simulated rewards.
func flag(name_:String):
	var f:=FileAccess.open(OS.get_environment("RO_RELAY_FLAGS").path_join(name_),FileAccess.WRITE)
	f.store_string("ok")
func marked(name_:String)->bool:return FileAccess.file_exists(OS.get_environment("RO_RELAY_FLAGS").path_join(name_))
func wait_flag(name_:String,seconds:=40)->bool:
	for i in range(seconds*4):
		if marked(name_):return true
		await create_timer(.25).timeout
	return false
func enter(name_:String,build:int,first:bool)->bool:
	if not g.press_menu_button("Start Game"):return false
	if first:
		if not is_instance_valid(t.pass_field):return false
		t.pass_field.text=FileAccess.get_file_as_string("user://test.pass").strip_edges()
		if not g.press_menu_button("Sign in"):return false
	if not await wait_for(func():return not t.running and not t.selected_hero.is_empty()) or t.selected_hero.name!=name_:return false
	if not g.press_menu_button("Enter Eldryth"):return false
	return await wait_for(func():return t.joined and t.realm_build==build and t.supplies.size()==3 and hero().has("armor") and hero().has("weapon_choice") and t.advancement.size()==4)
func walk_field(target:Vector3,reach:=1.4)->bool:
	t.yaw=0
	var limit:=Time.get_ticks_msec()+25000
	while Time.get_ticks_msec()<limit and t.frame.phase=="wilds" and hero().hp>0:
		var d:Vector3=target-hero().p
		if d.length()<reach:break
		key(KEY_A,d.x<-.65);key(KEY_D,d.x>.65);key(KEY_W,d.z<-.65);key(KEY_S,d.z>.65)
		await create_timer(.08).timeout
	for code in [KEY_A,KEY_D,KEY_W,KEY_S]:key(code,false)
	await create_timer(.30).timeout
	return t.frame.phase=="wilds" and hero().p.distance_to(target)<reach+1.6
func run():
	var args:=OS.get_cmdline_user_args()
	if args.size()!=4 or args[0]!="--isolated-local-qa" or not OS.get_environment("XDG_DATA_HOME").contains("ashglass-return-tls-client-"):failed("Isolated TLS QA required");return
	var phase:=args[1];var name_:String=args[2];var build:=int(args[3]);var rook:=name_=="Rook"
	g=load("res://main.tscn").instantiate();root.add_child(g);t=g.trial
	t.entry_path="user://test.server";t.hosted_origin="wss://localhost:24781"
	if not await enter(name_,build,true):failed("Admission");return
	var earned:=phase not in ["prior","upgrade"]
	if hero().expeditions!=int(earned) or hero().aether!=2*int(earned) or t.advancement!=[220 if earned else 130,0,1,0] or hero().armor!=[3,2] or hero().weapon_choice!=[1,1] or hero().commissions!=2 or t.supplies!=[0,int(rook and phase=="forward"),0]:failed("Durable fields");return
	if t.frame.phase!="outpost":failed("Cold entry must remain in hub");return
	if phase=="upgrade":
		if not await walk_to(Vector3(0,0,-14),1.8) or not await walk_to(t.Sim.WILDS_GATE,1.7):failed("Gate approach");return
		flag(name_+"gate")
		if not await wait_flag(("Aster" if rook else "Rook")+"gate"):failed("Gate partner");return
		await g.send_key_qa(KEY_E)
		if not await wait_for(func():return t.frame.phase=="wilds" and t.frame.world_counts==[0,2,0,0,0] and t.frame.players.size()==2):failed("Shared Ashglass");return
		if rook:
			# Actual directional and attack intents, before any result.
			var deadline:=Time.get_ticks_msec()+35000
			while Time.get_ticks_msec()<deadline and not hero().field_contrib and hero().hp>0:
				t.bot_input()
				await create_timer(.06).timeout
			t.send_move(Vector2.ZERO)
			if not hero().field_contrib or hero().hp<=0 or t.frame.phase!="wilds":failed("No actual contribution");return
			if not await walk_field(Vector3(3,0,12.5)):failed("Regroup at camp");return
			var prev:Vector3=hero().p
			var old_hp:float=hero().hp
			var foe_ids:Array=t.frame.foes.keys()
			flag("contributed")
			await g.send_key_qa(KEY_ESCAPE)
			if not await wait_for(func():return not t.running) or not await wait_flag("observed_exit"):failed("Departure witness");return
			await create_timer(.65).timeout
			if not await enter(name_,build,false):failed("Return same hero");return
			if not await wait_for(func():return t.frame.phase=="wilds" and t.frame.world_counts==[0,2,0,0,0] and hero().field_contrib):failed("Did not rejoin same expedition");return
			if hero().p.distance_to(prev)>.6 or hero().hp>old_hp+.2 or hero().expeditions!=0 or hero().aether!=0:failed("Position/HP/offline award");return
			for id in t.frame.foes:
				if not id in foe_ids:failed("Encounter reset");return
			flag("returned")
			if not await wait_flag("observed_return"):failed("No companion return witness");return
			print("PASS: Rook returned to same live Ashglass run; distance ",hero().p.distance_to(prev),", HP ",old_hp," -> ",hero().hp,", original contribution retained, no offline award")
		else:
			if not await wait_flag("contributed"):failed("Rook did not contribute");return
			if not await wait_for(func():return t.frame.phase=="wilds" and t.frame.world_counts==[0,1,0,0,0] and t.frame.players.size()==1):failed("Offline hero not absent");return
			flag("observed_exit")
			if not await wait_flag("returned") or not await wait_for(func():return t.frame.phase=="wilds" and t.frame.world_counts==[0,2,0,0,0] and t.frame.players.values().any(func(p):return p.name=="Rook" and p.field_contrib)):failed("Prior client never observed returning hero");return
			flag("observed_return")
		var end:=Time.get_ticks_msec()+140000
		while Time.get_ticks_msec()<end and t.frame.phase=="wilds":
			t.bot_input()
			await create_timer(.05).timeout
		if t.frame.phase!="wilds_victory":failed("Expedition not cleared: "+t.frame.phase);return
		if not await wait_for(func():return hero().expeditions==1 and hero().aether==2 and t.advancement==[220,0,1,0]):failed("Personal expedition reward");return
		flag(name_+"won")
		if not await wait_flag(("Aster" if rook else "Rook")+"won"):failed("Partner did not earn reward");return
		print("PASS: ",name_," client ",t.Release.BUILD," actual Ashglass victory, 2 Aether and 90 XP")
		await g.send_key_qa(KEY_E)
		if not await wait_for(func():return t.frame.phase=="outpost" and hero().expeditions==1):failed("Return to Waystation");return
	elif phase=="recovery" and rook:
		if not await walk_to(t.Sim.Herbs.point(Vector2i(-1,0)),1.6):failed("Recovery gather");return
		await g.send_key_qa(KEY_E)
		if not await wait_for(func():return t.supplies==[0,1,0]):failed("Recovery resin");return
	print("PASS: ",phase," realm ",build,", same ",name_," counters and gear")
	await g.send_key_qa(KEY_ESCAPE)
	if not await wait_for(func():return not t.running):failed("Exit");return
	g.queue_free();await process_frame;quit()
