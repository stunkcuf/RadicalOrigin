extends "open_reach_qa.gd"
## A private ephemeral pass comes from the test home. Never print it.
func wait_for(check:Callable)->bool:
	var limit:=Time.get_ticks_msec()+220000
	while Time.get_ticks_msec()<limit:
		if check.call(): return true
		await process_frame
	return false

# Use only player input and observable snapshots. Both clients have to earn
# damage credit on the same spawn. Only Aelia has the fragment and guide.
func shared_hunt(role:String)->bool:
	var home:Vector3=t.Sim.Story.home(0,0)
	var other:int=t.partner.peer
	if role=="Flint":
		var guide:Vector3=t.Sim.Land.SITES[0]+t.Sim.Story.GUIDE
		if not await wait_for(func():return t.frame.players.has(other) and t.frame.players[other].p.distance_to(guide)<=4.): return false
		if not await walk_to(home+Vector3(-15,0,0),1.8): return false
		if not await wait_for(func():return t.frame.players.has(other) and t.frame.players[other].p.distance_to(home)<10): return false
	elif not await wait_for(func():return t.frame.players.has(other) and t.frame.players[other].p.distance_to(home)<18): return false
	if not await walk_to(home,1.6): return false
	var start:=Time.get_ticks_msec()
	var saw:=false
	var struck:=false
	while Time.get_ticks_msec()-start<26000:
		if hero().hp<=0: return false
		if t.frame.story[0]&8:
			print("PASS: shared guardian credit ",role)
			return struck and (role=="Flint" or saw)
		var target:Dictionary={}
		for foe in t.frame.foes.values():
			if foe.p.distance_to(home)<12: target=foe
		if target.is_empty():
			await process_frame
			continue
		# On a slow renderer the last movement frame can overshoot the
		# patrol by several metres. Close on the moving foe, not its spawn.
		var d:Vector3=target.p-hero().p
		if d.length()>2.65:
			t.yaw=atan2(-d.x,-d.z)
			key(KEY_W,true)
			await create_timer(.12).timeout
			key(KEY_W,false)
			await create_timer(.28).timeout
			continue
		if role=="Aelia":
			if d.length()>.5: t.yaw=atan2(-d.x,-d.z)-.25
			t.distance=7.
			t.pitch=4.6
			if not saw and not t.danger.is_empty() and is_instance_valid(t.vane) and t.vane.visible:
				saw=true
				await photo("StandTogether")
			if saw and target.hp<target.max_hp:
				t.input_event(g.qa_key(KEY_2))
				t.input_event(g.qa_key(KEY_1))
				struck=true
		elif target.hp==target.max_hp or target.hp<target.max_hp-30:
			t.input_event(g.qa_key(KEY_1))
			struck=true
		if hero().hp<65: t.input_event(g.qa_key(KEY_3))
		await create_timer(.1).timeout
	print("Hunt timeout ",role," saw=",saw," struck=",struck," hp=",hero().hp," at ",hero().p)
	return false

# Two real TLS clients travel from the starter plaza to the same optional
# roaming encounter. Neither client can edit the authority's position,
# damage, rewards or cooldowns. The warrior lands the first hit, the rogue
# joins, and the server's observable hit counters prove both participated.
func roaming_foe()->Dictionary:
	for e in t.frame.foes.values():
		if t.Sim.WildEncounters.foe_name(e)=="Dustwake Rootling": return e
	return {}

func shared_patrol(role:String)->bool:
	var home:Vector3=t.Sim.WildEncounters.PATROL_HOMES[0]
	var stage:=home+Vector3(0,0,38)
	var other:int=t.partner.peer
	if other==0 or hero().aether!=0 or hero().hits!=0: return false
	if not await walk_to(Vector3(260,0,-130),3.) or not await walk_to(stage,3.): return false
	if not await wait_for(func():return t.frame.players.has(other) and t.frame.players[other].p.distance_to(stage)<5. and not roaming_foe().is_empty()): return false
	var initial:Vector3=roaming_foe().p
	if not await wait_for(func():return not roaming_foe().is_empty() and roaming_foe().p.distance_to(initial)>1.5): return false
	var end:=Time.get_ticks_msec()+50000
	var captured:=false
	while Time.get_ticks_msec()<end:
		if hero().hp<=0 or not t.frame.players.has(other): return false
		var ally:Dictionary=t.frame.players[other]
		if hero().aether==1 and ally.aether==1:
			if hero().hits==0 or ally.hits==0 or not roaming_foe().is_empty(): return false
			await g.send_key_qa(KEY_I)
			if not t.inventory_open or not t.hud.bag.stacks(hero(),t.frame.story).any(func(item):return item.id=="aether" and item.n==1): return false
			await photo("PatrolReward")
			await g.send_key_qa(KEY_ESCAPE)
			print("PASS: shared patrol, real damage and one Aether each ",role)
			return true
		var foe:=roaming_foe()
		if foe.is_empty():
			await create_timer(.15).timeout
			continue
		if hero().hp<65: t.input_event(g.qa_key(KEY_3))
		var diff:Vector3=foe.p-hero().p
		if diff.length()>2.7:
			t.yaw=atan2(-diff.x,-diff.z)
			key(KEY_W,true)
			await create_timer(.14).timeout
			key(KEY_W,false)
			await create_timer(.18).timeout
			continue
		if role=="Aelia":
			# Wait for Flint's authoritative first hit; do not kill alone.
			if ally.hits>0:
				if not captured and not shots.is_empty():
					t.yaw=atan2(-diff.x,-diff.z)-.12
					t.pitch=3.5
					t.distance=8.
					await photo("PairPatrol")
					captured=true
				t.input_event(g.qa_key(KEY_2))
				t.input_event(g.qa_key(KEY_1))
		elif hero().hits==0 or ally.hits>0:
			t.input_event(g.qa_key(KEY_1))
		await create_timer(.19).timeout
	print("Patrol timeout ",role," hits=",hero().hits," hp=",hero().hp," reward=",hero().aether)
	return false

func run():
	var args:=OS.get_cmdline_user_args()
	if args.size()<3 or args[0]!="--isolated-local-qa": failed("Isolated home required");return
	var role:=args[1]
	var mode:=args[2]
	if args.size()==4: shots=args[3]
	var duo:=OS.get_environment("ELDRYTH_DUO_QA")=="1" and mode in ["new","resume"]
	var patrol:=OS.get_environment("ELDRYTH_PATROL_QA")=="1" and mode in ["new","resume"]
	var auto_login:=OS.get_environment("ELDRYTH_INSTALL_QA")=="1" and mode in ["new","resume"]
	if patrol and (not auto_login or duo): failed("Patrol QA requires isolated automatic installations, without story-duo mode");return
	if auto_login: Engine.set_meta("eldryth_invite","c".repeat(64))
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	t=g.trial
	t.entry_path="user://test.server"
	if not FileAccess.file_exists(t.entry_path):
		t.hosted_origin="wss://localhost:24782" if OS.get_environment("ELDRYTH_QA_GATE")=="1" else "wss://localhost:24781"
	for target in ["ws://localhost:24781","wss://host.example:0","wss://host.example/path","wss://a@b.example","wss://test.example:65536","wss://bad..example"]:
		if not t.Secure.parse(target).is_empty(): failed("Bad address accepted");return
	if t.Secure.parse("wss://realm.example").get("port")!=443: failed("TLS default");return
	if auto_login:
		if FileAccess.file_exists("user://test.pass"): failed("Unexpected pass");return
		if not g.press_menu_button("Start Game") or is_instance_valid(t.pass_field): failed("Launcher login");return
		if not await wait_for(func():return not is_instance_valid(t.login_request)): failed("Login timeout");return
		if t.signed_in.is_empty(): failed("Install rejected");return
	else:
		if not g.press_menu_button("Start Game") or not is_instance_valid(t.pass_field): failed("Pass prompt missing");return
		for i in range(4): await process_frame
		await photo("SignIn")
		t.pass_field.text=FileAccess.get_file_as_string("user://test.pass").strip_edges()
		if not t.pass_field.secret or not g.press_menu_button("Sign in"): failed("Submit");return
	if mode in ["deny","untrusted","duplicate"]:
		if not await wait_for(func():return not t.running and not t.starting): failed("Admission timeout");return
		if t.joined or not t.signed_in.is_empty() or not g.press_menu_button("Back"): failed("Denied sign-in leaked into play");return
		print("PASS: refused ",mode)
	else:
		if mode in ["new","crash"]:
			if not await wait_for(func():return not t.running and is_instance_valid(t.name_entry)): failed("Creation");return
			t.name_entry.text=role
			t.race_entry.select(2 if role=="Flint" else 4)
			t.race_entry.item_selected.emit(t.race_entry.selected)
			t.style_entry.select(0 if role=="Flint" else 2)
			t.style_entry.item_selected.emit(t.style_entry.selected)
			for i in range(3): await process_frame
			await photo("FirstVisit")
			if not g.press_menu_button("Enter Eldryth"): failed("Enter");return
		if mode=="resume":
			if not await wait_for(func():return not t.running and not t.selected_hero.is_empty()): failed("Selection missing");return
			var card:Dictionary=t.selected_hero
			if card.name!=role or card.people!=(2 if role=="Flint" else 4) or card.style!=(0 if role=="Flint" else 2) or t.joined or t.starting or is_instance_valid(t.name_entry): failed("Selection identity");return
			await create_timer(.5).timeout
			await photo("Select"+role)
			print("PASS: authenticated preview before admission ",role)
			if not g.press_menu_button("Enter Eldryth"): failed("Select Enter");return
		if not await wait_for(func():return t.joined and t.player_art.has(t.local_id())): failed("No admission");return
		if not t.peer is WebSocketMultiplayerPeer or hero().name!=role or t.hosting or is_instance_valid(t.local_root):
			failed("Identity or transport");return
		print("PASS: TLS admission ",role)
		var expected:=OS.get_environment("ELDRYTH_EXPECT_BUILD")
		if not expected.is_empty():
			if not await wait_for(func():return t.frame.has("story") and (t.realm_build==int(expected) or int(expected)<0)): failed("Realm announcement missing");return
			await create_timer(.35).timeout
			if t.realm_build!=int(expected): failed("Incorrect realm advertisement");return
			if role=="Aelia":
				await g.send_key_qa(KEY_I)
				await photo("RealmBuild")
				await g.send_key_qa(KEY_ESCAPE)
			print("PASS: observed realm build ",t.realm_build," ",role)

		if patrol and mode=="new":
			if not await wait_for(func():return t.frame.players.size()==2 and t.partner.peer!=0 and t.frame.has("story")): failed("Patrol pair missing");return
			if not await shared_patrol(role): failed("Shared patrol "+role);return
			if role=="Flint" and not await wait_for(func():return t.frame.players.size()==1): failed("Patrol partner did not exit");return
		elif patrol and mode=="resume":
			if not await wait_for(func():return t.frame.has("story") and hero().aether==1 and t.Regional.known(t.frame,hero().p)): failed("Patrol reward or private survey lost");return
			if hero().p.distance_to(t.Sim.WildEncounters.PATROL_HOMES[0])>t.Sim.WildEncounters.PATROL_LEASH+3. or t.frame.story!=t.Sim.Story.EMPTY: failed("Patrol location or story changed");return
			await g.send_key_qa(KEY_I)
			await photo("PatrolResumed")
			await g.send_key_qa(KEY_ESCAPE)
			print("PASS: patrol reward, wilderness position and personal fog recovered ",role)
		elif mode in ["new","crash"]:
			if not await wait_for(func():return t.frame.players.size()==2): failed("Peer missing");return
			if role=="Flint":
				if mode=="crash":
					if not await walk_to(t.Sim.STEWARD): failed("Flint walk");return
					await g.send_key_qa(KEY_E)
					if not await wait_for(func():return hero().commission_active): failed("Flint commission");return
					if not await walk_to(t.Sim.LUMEN_NODES[0]): failed("Ore walk");return
					await g.send_key_qa(KEY_E)
					if not await wait_for(func():return hero().ore==1): failed("Ore");return
					# Wait until Aelia is safely out of the plaza before sending the server ping.
					if not await wait_for(func():return t.frame.players.size()==2 and t.frame.players.values().any(func(p):return p.p.length()>160.)): failed("Separated");return
					await g.send_key_qa(KEY_P)
					if not await wait_for(func():return t.rally_markers.has(t.local_id())): failed("No echo");return
					if not t.meeting.pending.is_empty(): failed("Self rally");return
				else:
					if duo and not await shared_hunt(role): failed("Flint hunt");return
					if not await wait_for(func():return t.frame.players.size()==1): failed("Departure missing");return
			else:
				t.pitch=3.6
				t.distance=8.
				t.yaw=-.14
				for i in range(9): await process_frame
				var other:int=t.partner.peer
				if other==0 or t.frame.players[other].name!="Flint": failed("Unexpected partner");return
				var before:int=t.action_seq
				var mode_before:String=t.route_mode
				if mode=="crash" and not await wait_for(func():return t.frame.players.get(other,{}).get("ore",0)==1): failed("Flint gathering");return
				await g.send_key_qa(KEY_V)
				await create_timer(.7).timeout
				if not is_instance_valid(t.partner.beacon) or not t.partner.beacon.visible: failed("Beacon");return
				if Vector3.FORWARD.rotated(Vector3.UP,t.yaw).dot(hero().p.direction_to(t.frame.players[other].p))<.98: failed("Face ally");return
				await photo("TwinStar")
				await g.send_key_qa(KEY_G)
				if t.partner.peer: failed("Unpin");return
				if shots.is_empty(): await g.send_key_qa(KEY_G)
				else:
					await RenderingServer.frame_post_draw
					if not t.hud.partner_rows.has(other): failed("Roster");return
					var click:InputEventMouseButton=g.qa_mouse(MOUSE_BUTTON_LEFT,true)
					click.position=t.hud.partner_rows[other].get_center()
					t.input_event(click)
					t.input_event(g.qa_mouse(MOUSE_BUTTON_LEFT,false))
				if t.partner.peer!=other or t.action_seq!=before or t.route_mode!=mode_before: failed("Pin changed gameplay");return
				print("PASS: partner compass, camera, unpin, reselect and preserve story")
				await photo("SharedRealm")
				if mode=="crash":
					t.pitch=4.3
					t.distance=8.
					await g.send_key_qa(KEY_H)
					if not await wait_for(func():return is_instance_valid(t.meeting.lantern)): failed("Lantern");return
					t.yaw=t.partner.facing(hero().p,t.route().p,t.yaw)-.25
					await create_timer(.65).timeout
					await photo("Plaza")
					await g.send_key_qa(KEY_H)
					if t.route_mode!=mode_before or t.action_seq!=before or not t.meeting.target.is_empty(): failed("Home detour");return
				if duo:
					t.yaw=-1.46
					await create_timer(.8).timeout
					if t.outpost_art.covers[0].visible or not t.outpost_art.covers[1].visible: failed("Occluded arrival");return
					await photo("ClearView")
					t.yaw=0.
					await create_timer(.8).timeout
					if not t.outpost_art.covers[0].visible: failed("Missing roof");return
					print("PASS: camera clearance and restoration")
				# A slow software frame can carry a full-speed keypress past the
				# steward. Stop earlier for the capture and check actual E range.
				for attempt in range(3):
					await walk_to(t.Sim.STEWARD,1.7 if shots.is_empty() else 2.55)
					if hero().p.distance_to(t.Sim.STEWARD)<=t.Sim.USE_REACH: break
				if hero().p.distance_to(t.Sim.STEWARD)>t.Sim.USE_REACH: failed("Walk to Ilyra");return
				await g.send_key_qa(KEY_E)
				if not await wait_for(func():return hero().commission_active): failed("Commission");return
				await g.send_key_qa(KEY_J)
				await photo("Commission")
				await g.send_key_qa(KEY_ESCAPE)
				var town:Vector3=t.Sim.Land.SITES[0]
				var guide:Vector3=town+t.Sim.Story.GUIDE
				for target in [Vector3(38,0,20),guide+Vector3(0,0,6)]:
					if not await walk_to(target,3.): failed("Approach");return
				if t.partner.peer!=other or t.frame.players[other].p.distance_to(hero().p)<150: failed("Distant partner");return
				await g.send_key_qa(KEY_V)
				await create_timer(.65).timeout
				await photo("Bearings")
				if mode=="crash":
					if not await wait_for(func():return t.meeting.available(Time.get_ticks_msec())): failed("Offer");return
					if t.current_route()=="meeting": failed("Unsolicited switch");return
					await photo("Offer")
					await g.send_key_qa(KEY_F)
					if t.current_route()!="meeting" or t.route().p.distance_to(t.frame.players[other].p)>.3: failed("Wrong rally");return
					await photo("Pinned")
				t.pitch=2.65
				t.distance=7.
				t.yaw=-.69
				await create_timer(.55).timeout
				await photo("Wayfarer")
				if not await walk_to(guide,2.6): failed("Guide");return
				if not "Speak" in t.prompt(): failed("Guide hint "+t.prompt());return
				await g.send_key_qa(KEY_E)
				if not await wait_for(func():return t.journal_open and t.story_page): failed("Story page");return
				await photo("Awakening")
				await g.send_key_qa(KEY_L)
				if t.journal_open: failed("L close");return
				var shard:Vector3=town+t.Sim.Story.SHARDS[0]
				if not await walk_to(shard+Vector3(-4,0,5),2.5): failed("Find memory");return
				await look_at_site(shard,"Memory")
				if not await walk_to(shard,2.6): failed("Fragment");return
				await g.send_key_qa(KEY_E)
				if not await wait_for(func():return t.frame.story[0]==1025): failed("Fragment credit");return
				await g.send_key_qa(KEY_I)
				await create_timer(.4).timeout
				if not t.armory_open or not t.inventory_open or t.hud.bag.stacks(hero(),t.frame.story)[0].id!="memory": failed("Fragment bag");return
				await photo("Character")
				await g.send_key_qa(KEY_ESCAPE)
				print("PASS: TLS walk, story dialogue and memory")
				if duo and not await shared_hunt(role): failed("Aelia hunt");return
			if mode=="crash":
				t.yaw=-.77
				t.pitch=3.3
				t.distance=8.6
				t.route_mode="commission"
				print("READY: cut ",role)
				if OS.get_environment("ELDRYTH_QA_GATE")=="1":
					if not await wait_for(func():return t.link_stalled): failed("No stall warning");return
					var inputs:int=t.input_seq
					var actions:int=t.action_seq
					var socket=t.peer
					t.send_move(Vector2.RIGHT)
					t.send_action(1)
					t.send_action(5)
					t.receive_local(t.frame.duplicate())
					await photo("Waiting")
					if not t.link_stalled or t.input_seq!=inputs or t.action_seq!=actions: failed("Stale input");return
					print("PASS: stale inputs blocked ",role)
					if not await wait_for(func():return not t.link_stalled): failed("Stayed stale");return
					if not t.joined or t.peer!=socket or t.link_restored_until<=Time.get_ticks_msec(): failed("Unexpected reconnect");return
					await photo("BackInSync")
					if not await wait_for(func():return t.input_seq>inputs): failed("Controls locked");return
					print("PASS: same socket recovered ",role)
					if shots.is_empty() and OS.get_environment("ELDRYTH_STALE_SOCKET_QA")=="1":
						if not await wait_for(func():return t.reconnect_index>=2): failed("No retry on busy hero");return
						if not await wait_for(func():return t.joined and t.frame.has("story") and t.frame.players.size()==2): failed("Busy hero recovery");return
						if hero().name!=role or t.route_mode!="commission" or t.reconnect_index!=0: failed("Busy hero identity");return
						print("PASS: stale socket retry ",role)
				if not await wait_for(func():return t.reconnect_at>0): failed("No retry");return
				print("RETRY: ",role)
				await photo("Rejoin")
				if not await wait_for(func():return t.joined and t.player_art.has(t.local_id()) and t.frame.has("story") and t.frame.players.size()==2): failed("Rejoin");return
				if not t.partner.peer or not t.frame.players.has(t.partner.peer) or t.frame.players[t.partner.peer].name==role: failed("Partner after restart");return
				if not t.reconnect_hero.is_empty() or t.reconnect_at!=0 or t.hosting or not hero().commission_active or hero().name!=role or absf(t.yaw+.77)>.01 or t.route_mode!="commission": failed("Changed hero or camera");return
				if role=="Aelia":
					if t.frame.story[0]!=1025 or not (t.frame.towns&1) or hero().p.distance_to(t.Sim.Land.SITES[0]+t.Sim.Land.Sites.REST)>.05: failed("Checkpoint");return
					await create_timer(.6).timeout
					await g.send_key_qa(KEY_V)
					await create_timer(.65).timeout
					var posts:Array=t.outpost_art.hearth_posts
					if posts.size()!=70 or posts[1].visible or posts.slice(14,22).all(func(post):return post.visible) or not posts[0].visible: failed("Hearth camera obstruction");return
					await photo("TogetherAgain")
					t.yaw=0.
					await create_timer(.65).timeout
					if not posts[1].visible or not posts[0].visible: failed("Hearth did not restore");return
					if t.current_route()!="meeting" or t.route().p.distance_to(t.Sim.LUMEN_NODES[0])>3. or not t.meeting.pending.is_empty(): failed("Rally lost or stale offer");return
					print("PASS: fixed meeting point survived server restart")
					await g.send_key_qa(KEY_L)
					await photo("RecoveredMemory")
					await g.send_key_qa(KEY_ESCAPE)
					var pin:Vector3=t.route().p
					if not await walk_to(Vector3(38,0,20),3.) or not await walk_to(pin,2.6): failed("Return walk");return
					if not await wait_for(func():return t.meeting.arrived_at>=0 and is_instance_valid(t.meeting.lantern)): failed("Arrival");return
					t.yaw=t.partner.facing(hero().p,t.frame.players[t.partner.peer].p,t.yaw)-.36
					t.pitch=4.
					await create_timer(.5).timeout
					await photo("Reunited")
					if not await wait_for(func():return t.current_route()=="commission"): failed("Task did not return");return
					print("PASS: walked back to the accepted rally and resumed commission")
				elif hero().ore!=1 or t.frame.story!=t.Sim.Story.EMPTY or (t.frame.towns&1): failed("Lost ore or shared personal state");return
				print("PASS: rejoined ",role)
				if role=="Flint":
					if not await wait_for(func():return t.frame.players.size()==1): failed("Departure after recovery");return
		else:
			if not await wait_for(func():return t.frame.has("story")): failed("Missing story");return
			if role=="Aelia":
				if not hero().commission_active or t.frame.story[0]!=(1033 if duo else 1025) or not (t.frame.towns&1): failed("Lost commission, map or chapter");return
				await g.send_key_qa(KEY_L)
				if not t.journal_open or not t.story_page: failed("Story resume");return
				await photo("ResumedStory")
				await g.send_key_qa(KEY_ESCAPE)
			elif t.frame.story!=([8,0,0,0,0,0,0,0] if duo else t.Sim.Story.EMPTY): failed("Story leaked between players");return
		await g.send_key_qa(KEY_ESCAPE)
		if not await wait_for(func():return not t.running): failed("Exit");return
		if auto_login:
			if g.press_menu_button("Sign out") or not t.Store.is_key(t.Secure.installation()): failed("Installation lost");return
		else:
			if not g.press_menu_button("Sign out") or not t.signed_in.is_empty() or not t.signed_origin.is_empty(): failed("Sign out");return
			if not g.press_menu_button("Start Game") or not is_instance_valid(t.pass_field) or not t.pass_field.text.is_empty(): failed("Reused sign-in");return
		print("PASS: ",mode," ",role)
	if FileAccess.file_exists(t.Store.CLIENT_KEYS): failed("Secure pass saved on disk");return
	for i in range(3): await process_frame
	g.queue_free()
	for i in range(3): await process_frame
	quit()
