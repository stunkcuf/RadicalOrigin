extends "open_reach_qa.gd"
const Release=preload("res://release_info.gd")
# Use actual movement and E interactions on the remote authority, not direct
# profile writes. A negative XP indicates the recovery host advertises no XP.
func commission(count:int, xp:int)->bool:
	await create_timer(.65).timeout
	if not await walk_to(t.Sim.STEWARD): failed("Steward");return false
	await g.send_key_qa(KEY_E)
	if not await wait_for(func():return hero().commission_active): failed("Accept");return false
	for j in range(3):
		if not await walk_to(t.Sim.LUMEN_NODES[j]): failed("Ore walk");return false
		await g.send_key_qa(KEY_E)
		if not await wait_for(func():return hero().ore==j+1): failed("Gather");return false
	if not await walk_to(t.Sim.WORKSHOP): failed("Forge");return false
	await g.send_key_qa(KEY_E)
	if not await wait_for(func():return hero().seal==1 and (t.advancement.is_empty() if xp<0 else t.advancement.size()==4 and int(t.advancement[0])==xp-50)): failed("Craft XP");return false
	if t.armory_open: await g.send_key_qa(KEY_ESCAPE)
	if not await walk_to(t.Sim.STEWARD): failed("Return");return false
	await g.send_key_qa(KEY_E)
	if not await wait_for(func():return hero().commissions==count and (t.advancement.is_empty() if xp<0 else t.advancement.size()==4 and int(t.advancement[0])==xp)): failed("Delivery XP");return false
	return true

func run():
	var args:=OS.get_cmdline_user_args()
	if args.size() not in [3,4] or args[0]!="--isolated-local-qa" or not OS.get_environment("XDG_DATA_HOME").contains("progression-client-"): failed("Isolated TLS QA required");return
	var mode:=args[1]
	var name_:String=args[2]
	var creating:=mode=="old"
	var prior:=int(OS.get_environment("REALM_QA_PRIOR_BUILD")) if OS.has_environment("REALM_QA_PRIOR_BUILD") else 3019
	var candidate:=int(OS.get_environment("REALM_QA_CANDIDATE_BUILD")) if OS.has_environment("REALM_QA_CANDIDATE_BUILD") else Release.BUILD
	var paused:=(creating and prior==3019) or mode=="rollback" or mode=="rollback-view"
	var expected_build:=prior if creating else 3019 if paused else candidate
	if args.size()==4: shots=args[3]
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	t=g.trial
	t.entry_path="user://test.server"
	t.hosted_origin="wss://localhost:24781"
	# Allow the graphical title model/shaders to settle before starting the
	# server's short admission handshake. Headless runs do not need this.
	if not shots.is_empty():
		await RenderingServer.frame_post_draw
		await create_timer(2.0).timeout
	if not g.press_menu_button("Start Game") or not is_instance_valid(t.pass_field): failed("TLS sign in");return
	if not shots.is_empty():
		await RenderingServer.frame_post_draw
		await create_timer(1.0).timeout
	t.pass_field.text=FileAccess.get_file_as_string("user://test.pass").strip_edges()
	if not g.press_menu_button("Sign in"): failed("Admission");return
	if creating:
		if not await wait_for(func():return not t.running and is_instance_valid(t.name_entry)): failed("Create");return
		t.name_entry.text=name_
		t.race_entry.select(4 if name_=="Aster" else 2)
		t.style_entry.select(1 if name_=="Aster" else 0)
	else:
		if not await wait_for(func():return not t.running and not t.selected_hero.is_empty()):
			print("Select state: running=",t.running," starting=",t.starting," selected=",not t.selected_hero.is_empty())
			for label in g.overlay.find_children("*","Label",true,false): print("Title label: ",label.text)
			await photo("QA-Selection-Failed")
			failed("Select");return
		if t.selected_hero.name!=name_: failed("Identity");return
	if not g.press_menu_button("Enter Eldryth"): failed("Enter");return
	if not await wait_for(func():return t.joined and t.realm_build==expected_build and t.supplies.size()==3 and (paused or t.advancement.size()==4)): failed("Realm feature");return
	await create_timer(.65).timeout
	if creating:
		var baseline:Array=[] if paused else [0,0,0,0]
		if t.advancement!=baseline: failed("Old host fabricated progression");return
		await g.send_key_qa(KEY_K)
		if not t.skill_view or not t.armory_open: failed("Capability screen");return
		await g.send_key_qa(KEY_1)
		if t.advancement!=baseline: failed("Old host trained without points");return
		await g.send_key_qa(KEY_ESCAPE)
		# Gather a supply with actual movement before migration.
		var c:=Vector2i(0,0) if name_=="Aster" else Vector2i(-1,-1)
		if not await walk_to(t.Sim.Herbs.point(c),1.8): failed("Legacy supply walk");return
		var k:int=t.Sim.Herbs.kind(c)
		await g.send_key_qa(KEY_E)
		if not await wait_for(func():return t.supplies[k]==1): failed("Legacy supply");return
		print("PASS: ",candidate," client on actual ",prior," TLS host, no fabricated XP, existing supply gameplay for ",name_)
	elif mode=="earn":
		if t.advancement!=[0,0,0,0] or t.supplies[0]!=1: failed("Migration baseline");return
		for i in range(2):
			if not await commission(i+1,(i+1)*65): return
		await g.send_key_qa(KEY_K)
		await g.send_key_qa(KEY_1)
		if not await wait_for(func():return t.advancement==[130,1,0,0]): failed("Train");return
		await g.send_key_qa(KEY_ESCAPE)
		print("PASS: actual TLS commission, harvest, craft, level 2 and durable weapon rank")
	elif mode=="rollback" or mode=="rollback-view":
		if not t.advancement.is_empty() or t.supplies[0]!=1: failed("Recovery capability/stock");return
		var initial:=2 if name_=="Aster" else 0
		if mode=="rollback-view": initial+=1
		if hero().commissions!=initial: failed("Recovery commission restore");return
		await g.send_key_qa(KEY_K)
		if not t.skill_view or not t.armory_open: failed("Recovery skill view");return
		await g.send_key_qa(KEY_1)
		if not t.advancement.is_empty(): failed("Recovery exposed training");return
		await photo("Recovery-Paused-"+name_)
		await g.send_key_qa(KEY_ESCAPE)
		if mode=="rollback":
			if not await commission(initial+1,-1): return
		print("PASS: recovery host preserved ",name_," and commission gameplay with XP intentionally paused")
	elif mode=="forward" or mode=="final":
		var expected:Array=[130,1,0,0] if name_=="Aster" else [0,0,0,0]
		var count:=3 if name_=="Aster" else 1
		if mode=="final" and name_=="Briar":
			expected=[65,0,0,0]
			count=2
		if t.advancement!=expected or hero().commissions!=count or t.supplies[0]!=1: failed("Forward restoration/isolation");return
		if mode=="forward" and name_=="Briar":
			if not await commission(2,65): return
		if mode=="final":
			await g.send_key_qa(KEY_K)
			if not t.skill_view or not t.armory_open: failed("Restored mastery view");return
			await photo("Recovery-Restored-"+name_)
			await g.send_key_qa(KEY_ESCAPE)
			await photo("Recovery-World-"+name_)
		print("PASS: returned to ",candidate," for ",name_," with recovery rewards and preserved rank; XP ",t.advancement)
	else:
		if t.advancement!=([130,1,0,0] if name_=="Aster" else [0,0,0,0]) or t.supplies[0]!=1 or hero().commissions!=(2 if name_=="Aster" else 0): failed("Cold restoration/isolation");return
		print("PASS: restored ",name_," private advancement and old supplies after supervised cold restart")
	if candidate>=3046:
		var expected_tier:int=1 if hero().commissions>=2 else 0
		var equipment:Array=t.hud.bag.equipment(hero(),t.realm_build)
		var weapons:Array=equipment.filter(func(item):return item.id=="weapon")
		if t.realm_build>=3046:
			if weapons.size()!=1 or weapons[0].tier!=expected_tier or weapons[0].status!="Equipped": failed("Main-hand restored from canonical progress");return
		elif not weapons.is_empty(): failed("Older/recovery realm showed unavailable weapon");return
	await g.send_key_qa(KEY_ESCAPE)
	if not await wait_for(func():return not t.running): failed("Exit");return
	await create_timer(.5).timeout
	g.queue_free()
	await process_frame
	quit()
