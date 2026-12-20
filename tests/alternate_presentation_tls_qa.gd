extends "open_reach_qa.gd"
const K=preload("res://realm_combat_kit.gd")
const R=preload("res://realm_combat_report.gd")
func run():
	var args:=OS.get_cmdline_user_args()
	if args.size()!=4 or args[0]!="--isolated-local-qa" or not OS.get_environment("XDG_DATA_HOME").contains("presentation-tls-client-"): failed("Isolated TLS QA required");return
	var mode:=args[1];var name_:String=args[2];var build:=int(args[3]);var rich:=name_=="Rook"
	g=load("res://main.tscn").instantiate();root.add_child(g);t=g.trial
	t.entry_path="user://test.server";t.hosted_origin="wss://localhost:24781"
	if not g.press_menu_button("Start Game") or not is_instance_valid(t.pass_field): failed("TLS sign in");return
	t.pass_field.text=FileAccess.get_file_as_string("user://test.pass").strip_edges()
	if not g.press_menu_button("Sign in"): failed("Admission");return
	if not await wait_for(func():return not t.running and not t.selected_hero.is_empty()) or t.selected_hero.name!=name_: failed("Select existing hero");return
	if not g.press_menu_button("Enter Eldryth"): failed("Enter");return
	if not await wait_for(func():return t.joined and t.realm_build==build and t.supplies.size()==3 and t.advancement==([130,1,0,0] if rich else [65,0,0,0]) and hero().has("armor") and hero().has("weapon_choice")): failed("Capability/progression");return
	await create_timer(1.3).timeout
	if hero().armor!=([3,1] if rich else [2,2]) or hero().weapon_choice!=([3,1] if rich else [2,2]) or hero().commissions!=2 or hero().aether!=0 or t.supplies[1]!=(1 if mode=="forward" else 0): failed("Exact existing gear/resources");return
	var initial:int=t.action_seq
	if build<3052:
		if t.alternate_available() or t.hud.action_count()!=5: failed("Prior/recovery host must hide alternate");return
		await g.send_key_qa(KEY_6)
		if t.action_seq!=initial: failed("Prior client gate");return
	else:
		if not t.alternate_available() or t.hud.action_count()!=6 or t.hud.hot_slot(t.hud.slot_rect(5).get_center())!=K.ALTERNATE: failed("Sixth actual clickable hotbar slot");return
		await g.send_key_qa(KEY_6)
		if not await wait_for(func():return t.last_combat_report.get("skill",0)==K.ALTERNATE and t.last_combat_report.get("result",-1)==R.SAFE): failed("Actual key 6 safe-zone denial: %s at %s seq %s"%[t.last_combat_report,hero().p,t.action_seq]);return
	if mode=="observe":
		if not await wait_for(func():return t.frame.players.values().any(func(p):return p.name=="Aster" and p.action==2 and p.action_id>0)): failed("Legacy observer did not see acknowledged alternate as signature");return
		var observed:Dictionary=t.frame.players.values().filter(func(p):return p.name=="Aster")[0]
		var observer_id:int=observed.id
		if not await wait_for(func():return t.player_art.has(observer_id) and t.player_art[observer_id].get_meta("pose_kind","")=="astral"): failed("Legacy observer received standard pose");return
		print("PASS: 3052 client remains connected and renders 3053 remote alternate using original signature pose")
	if mode=="combat":
		var seq:int=t.last_combat_report.sequence
		if not await walk_to(t.Sim.HUNTS[0],7.5): failed("Approach natural hunt");return
		if not await wait_for(func():return t.frame.foes.values().any(func(e):return e.p.distance_to(hero().p)<=10.2 and t.target_line_clear(hero(),e) and e.hp>100.)): failed("Visible target in reach");return
		var id:=0
		for e in t.frame.foes.values():
			if e.p.distance_to(hero().p)<=10.2 and t.target_line_clear(hero(),e) and e.hp>100.: id=e.id;break
		if id==0: failed("Natural hunt target");return
		for i in range(10):
			await g.send_key_qa(KEY_TAB)
			if t.target_id==id: break
		if t.target_id!=id: failed("Explicit target selection");return
		var before:float=t.selected_target().hp
		var event:=InputEventMouseButton.new()
		event.button_index=MOUSE_BUTTON_LEFT;event.position=t.hud.slot_rect(5).get_center();event.pressed=true
		t.input_event(event)
		if not await wait_for(func():return t.last_combat_report.get("sequence",0)>seq and t.last_combat_report.get("skill",0)==K.ALTERNATE and t.last_combat_report.get("result",-1)==R.DAMAGE): failed("Actual clicked targeted alternate receipt");return
		var expected:float=68.*t.Sim.Kit.damage_multiplier(t.Sim.sigil_bonus(hero().expeditions)+t.Sim.Gear.damage(hero().relic)+8)*1.12
		if absf(t.last_combat_report.damage-expected)>.06 or t.last_combat_report.hits!=1 or not t.combat_notice.contains("Astral Lance"): failed("Exact gear-scaled Astral Lance and named receipt");return
		if not await wait_for(func():return t.frame.foes.has(id) and absf(before-t.frame.foes[id].hp-expected)<.06 and hero().power>0.): failed("Authoritative target HP and shared CD");return
		if not await wait_for(func():return hero().action==6 and t.player_art[t.local_id()].get_meta("pose_kind","")=="astral_lance"): failed("Negotiated real alternate pose");return
		if not g.has_skill_fx("astral_lance"): failed("No actual distinct lance mesh");return
		print("PASS: 3053 client renders acknowledged actual alternate-specific pose and lance mesh")

		seq=t.last_combat_report.sequence
		await g.send_key_qa(KEY_2)
		if not await wait_for(func():return t.last_combat_report.get("sequence",0)>seq and t.last_combat_report.get("skill",0)==2 and t.last_combat_report.get("result",-1)==R.COOLDOWN): failed("Real standard signature denied on shared cooldown");return
		print("PASS: real TLS targeted click produced ",t.last_combat_report," after Astral Lance nominal ",expected," and same-target exact HP delta")
	if mode=="recover":
		if not await walk_to(t.Sim.Herbs.point(Vector2i(-1,0) if rich else Vector2i(0,-1)),1.8): failed("Recovery gather");return
		await g.send_key_qa(KEY_E)
		if not await wait_for(func():return t.supplies[1]==1): failed("Recovery reward");return
	print("PASS: ",mode," realm ",build," existing ",name_," and exact gear; alternate visibility ",t.alternate_available())
	await g.send_key_qa(KEY_ESCAPE)
	if not await wait_for(func():return not t.running): failed("Exit");return
	await create_timer(.5).timeout
	g.queue_free();await process_frame;quit()
