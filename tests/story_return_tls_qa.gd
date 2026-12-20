extends "open_reach_qa.gd"
## Real half-open TLS fault on the candidate Cleric, previous
## Windows-format data on a healthy Warrior. No live access or saved data.
func marker(name_:String)->bool:
	return FileAccess.file_exists(OS.get_environment("RO_QA_SYNC").path_join(name_))
func mark(name_:String):
	var f:=FileAccess.open(OS.get_environment("RO_QA_SYNC").path_join(name_),FileAccess.WRITE)
	f.store_string("ok")
func roster(name_:String)->int:
	for id in t.frame.get("players",{}):
		if t.frame.players[id].name==name_:return id
	return 0
func run():
	var args:=OS.get_cmdline_user_args()
	if args.size()!=4 or args[0]!="--isolated-local-qa" or not OS.get_environment("XDG_DATA_HOME").contains("story-return-tls-client-"): failed("Isolated TLS QA required");return
	var mode:=args[1];var name_:String=args[2];var build:=int(args[3]);var tank:=name_=="Rook"
	g=load("res://main.tscn").instantiate();root.add_child(g);t=g.trial
	t.entry_path="user://test.server";t.hosted_origin="wss://localhost:24782" if mode=="story" and not tank else "wss://localhost:24781"
	if not g.press_menu_button("Start Game") or not is_instance_valid(t.pass_field): failed("TLS sign in");return
	t.pass_field.text=FileAccess.get_file_as_string("user://test.pass").strip_edges()
	if not g.press_menu_button("Sign in"): failed("Admission");return
	if not await wait_for(func():return not t.running and not t.selected_hero.is_empty()) or t.selected_hero.name!=name_: failed("Select existing hero");return
	if not g.press_menu_button("Enter Eldryth"): failed("Enter");return
	if not await wait_for(func():return t.joined and t.realm_build==build and t.supplies.size()==3 and hero().has("armor") and hero().has("weapon_choice")): failed("Progression");return
	await create_timer(1.3).timeout
	if hero().armor!=([3,1] if tank else [2,2]) or hero().weapon_choice!=([3,1] if tank else [2,2]) or hero().commissions!=2: failed("Identity gear");return
	var story=t.Sim.Story
	var home:Vector3=story.home(0,0)
	var initial:int=(story.complete(0)|story.TALK)&~8
	if not await wait_for(func():return t.frame.has("story")): failed("Personal story packet");return
	if mode=="story":
		if hero().aether!=0 or t.supplies!=[0,0,0] or t.frame.story[0]!=initial: failed("Initial prerequisite rewards");return
		var staging:=home+Vector3(0,0,6)
		if not await walk_to(Vector3(25,0,20),1.6): failed("Leave camp");return
		if not await walk_to(staging,1.6): failed("Meet at hunt");return
		mark("arrived-"+name_)
		if not await wait_for(func():return marker("arrived-"+("Aster" if tank else "Rook")) and t.frame.players.values().any(func(p):return p.name!=name_ and p.p.distance_to(staging)<9.)): failed("Friend not at same hunt");return
		if tank:
			if not await walk_to(home,2.0): failed("Melee approach");return
			await g.send_key_qa(KEY_TAB)
			var struck:=false
			for i in range(25):
				t.input_event(g.qa_key(KEY_1))
				await create_timer(.1).timeout
				if t.last_combat_report.get("result",-1)==t.Sim.Report.DAMAGE: struck=true;break
			if not struck: failed("Tank basic strike");return
			# Do not deliberately fail mechanics in actual play; this QA waits
			# for one real incoming attack so that healing has work to do.
			if not await wait_for(func():return t.frame.players.values().any(func(p):return p.name=="Aster" and p.action==6 and p.action_id>0)): failed("Friend's acknowledged pulse not observed");return
			print("PASS: warrior observed remote pure heal, health ",hero().hp)
			var old_id:=roster("Aster")
			# Remain in combat, only sustain self if needed. Do not finish
			# the guardian until the old socket is released and hero returns.
			var vanished:=false
			var observed_hp:float=-1.
			for i in range(220):
				if hero().hp<=0:failed("Tank downed during outage");return
				if roster("Aster")==0:vanished=true
				else:
					var ally:Dictionary=t.frame.players[roster("Aster")]
					if ally.hp!=observed_hp:
						observed_hp=ally.hp
						print("Observer: Cleric HP ",observed_hp," at ",ally.p)
				if vanished and roster("Aster")!=0 and roster("Aster")!=old_id and marker("returned"):break
				if hero().hp<75:t.input_event(g.qa_key(KEY_3))
				await create_timer(.22).timeout
			if not vanished or roster("Aster")==0 or roster("Aster")==old_id or not marker("returned"):failed("Healthy tank did not witness peer return");return
			if t.frame.story[0]!=initial:failed("Guardian completed while healer offline");return
			print("PASS: healthy old client stayed in fight and saw same healer return")
			for i in range(100):
				if t.frame.story[0]&8: break
				if hero().hp<=0: failed("Tank downed");return
				t.input_event(g.qa_key(KEY_1))
				t.input_event(g.qa_key(KEY_2))
				await create_timer(.21).timeout
		else:
			# The only combat action this healer ever sends is key 6.
			if not await wait_for(func():return t.frame.players.values().any(func(p):return p.name=="Rook" and p.hp>0 and p.hp<p.max_hp-5.) and t.frame.foes.values().any(func(e):return e.profile.id=="shore" and e.hp<e.max_hp)): failed("No wounded active attacker");return
			print("PASS: healer sees ally wounded and story guardian damaged")
			await g.send_key_qa(KEY_6)
			if not await wait_for(func():return t.last_combat_report.get("skill",0)==t.Sim.Kit.ALTERNATE and t.last_combat_report.get("result",-1)==t.Sim.Report.CAST): failed("Acknowledged pure healing");return
			# Immediately after the acknowledged pure heal, drop encrypted
			# TCP forwarding without closing the old backend socket.
			if not await walk_to(home+Vector3(0,0,10),1.2):failed("Healer retreat to edge of engagement");return
			if hero().hp<=0:failed("Healer was downed before fault");return
			var old_id:int=t.local_id()
			var position:Vector3=hero().p
			t.route_mode="story";t.yaw=.53
			mark("cut")
			if not await wait_for(func():return t.link_stalled):failed("Stale view never froze");return
			var seq:int=t.action_seq;var movement:int=t.input_seq
			t.send_action(1);t.send_move(Vector2.RIGHT)
			if t.action_seq!=seq or t.input_seq!=movement:failed("Stalled input escaped");return
			if not await wait_for(func():return t.reconnect_index>0 and not t.reconnect_hero.is_empty()):failed("Reconnect retry never started");return
			if not await wait_for(func():return t.joined and t.local_id()!=old_id and t.realm_build==build and t.frame.has("story") and t.advancement.size()==4 and hero().has("armor")):failed("Automatic return failed");return
			print("RETURN: ",hero().name," ",position," -> ",hero().p," yaw ",t.yaw," route ",t.route_mode," flags ",t.frame.story[0]," expected ",initial," backend ",marker("backend-released"))
			if hero().name!=name_ or hero().p.distance_to(position)>.6 or absf(t.yaw-.53)>.01 or t.route_mode!="story" or t.frame.story[0]!=initial or not marker("backend-released"):failed("Position/identity/route not restored");return
			mark("returned")
			print("PASS: same Cleric returned automatically at guardian, position delta ",hero().p.distance_to(position)," m; no new attack or heal input")
		if not await wait_for(func():return t.frame.story[0]==(initial|8)): failed("Personal story flag "+name_+" "+str(t.frame.story));return
		if hero().aether!=0 or not t.near_loot.is_empty(): failed("No generic hunt loot");return
		var guide:Vector3=story.Land.SITES[0]+story.GUIDE
		if not await walk_to(guide,1.6): failed("Walk to guide");return
		await g.send_key_qa(KEY_E)
		if not await wait_for(func():return hero().aether==2 and t.frame.story[0]==(initial|8|story.CLAIM)): failed("Personal guide claim");return
		await g.send_key_qa(KEY_E)
		await create_timer(.5).timeout
		if hero().aether!=2 or t.advancement[0]!=(205 if tank else 140): failed("Exactly one claim");return
		print("PASS: ",name_," real story guardian flag and personal guide reward, 2 Aether, XP ",t.advancement[0],", client ",preload("res://release_info.gd").BUILD)
	elif build==3078 and mode=="verify":
		if hero().aether!=0 or t.supplies!=[0,0,0] or t.frame.story[0]!=initial: failed("Prior state");return
	else:
		if hero().aether!=2 or t.frame.story[0]!=(initial|8|story.CLAIM) or t.supplies[1]!=(1 if mode=="forward" else 0) or not t.near_loot.is_empty(): failed("Recovered acknowledged story reward");return
		if mode=="recover":
			if not await walk_to(t.Sim.Herbs.point(Vector2i(-1,0) if tank else Vector2i(0,-1)),1.8): failed("Recovery gather");return
			await g.send_key_qa(KEY_E)
			if not await wait_for(func():return t.supplies[1]==1): failed("Recovery reward");return
	print("PASS: ",mode," realm ",build,", same ",name_," and progression")
	await g.send_key_qa(KEY_ESCAPE)
	if not await wait_for(func():return not t.running): failed("Exit");return
	await create_timer(.5).timeout
	g.queue_free();await process_frame;quit()
