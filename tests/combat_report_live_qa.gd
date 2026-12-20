extends "open_reach_qa.gd"
const SAFE=6
const RANGE=3
const DAMAGE=0
const COOLDOWN=2
## Actual player movement, Tab selection, key attacks and private receipts on
## the real local dedicated realm. No direct authority/player writes.
func receipt_after(seq:int,result:int)->bool:
	return await wait_for(func():return t.last_combat_report.get("sequence",0)>seq and t.last_combat_report.get("result",-1)==result)
func run():
	var args:=OS.get_cmdline_user_args()
	if args.size() not in [1,2] or args[0]!="--isolated-local-qa" or not OS.get_environment("XDG_DATA_HOME").contains("report-live-") or FileAccess.file_exists("user://radical_origin_realm_keys.json"): failed("Fresh disposable realm");return
	if args.size()==2: shots=args[1]
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.legacy_saves=true
	g.main_menu()
	t=g.trial
	if not g.press_menu_button("Play local realm"): failed("Start");return
	t.name_entry.text="Ember"
	t.race_entry.select(0);t.style_entry.select(1)
	if not g.press_menu_button("Enter Waystation"): failed("Create");return
	if not await wait_for(func():return t.joined and t.realm_build==t.Release.BUILD and hero().style==1): failed("Build");return
	await create_timer(1.3).timeout
	await g.send_key_qa(KEY_1)
	if not await receipt_after(0,SAFE): failed("Protected-area receipt");return
	var seq:int=t.last_combat_report.sequence
	if not await walk_to(t.Sim.HUNTS[0],17.5): failed("Approach");return
	if not await wait_for(func():return t.frame.foes.values().any(func(e):return e.p.distance_to(t.Sim.HUNTS[0])<6.)): failed("Natural hunt");return
	var found:Dictionary={}
	for e in t.frame.foes.values():
		if e.p.distance_to(t.Sim.HUNTS[0])<6.: found=e;break
	if found.is_empty(): failed("Hunt identity");return
	var id:int=found.id
	for i in range(10):
		await g.send_key_qa(KEY_TAB)
		if t.target_id==id: break
	if t.target_id!=id or hero().p.distance_to(t.selected_target().p)<=t.Sim.Target.reach(1,1): failed("Selected target initially outside reach");return
	await g.send_key_qa(KEY_1)
	if not await receipt_after(seq,RANGE): failed("Range receipt");return
	seq=t.last_combat_report.sequence
	await photo("MoveCloser")
	if not await walk_to(t.Sim.HUNTS[0],7.5): failed("Close to hunt");return
	if not await wait_for(func():return not t.selected_target().is_empty() and hero().p.distance_to(t.selected_target().p)<=10.2 and t.target_line_clear(hero(),t.selected_target())): failed("Target in reach");return
	var before:float=t.selected_target().hp
	await g.send_key_qa(KEY_1)
	if not await receipt_after(seq,DAMAGE): failed("Damage receipt");return
	if not is_equal_approx(t.last_combat_report.damage,22.) or t.last_combat_report.hits!=1 or t.last_combat_report.kills!=0: failed("Exact 22 Mage basic");return
	seq=t.last_combat_report.sequence
	if not await wait_for(func():return not t.selected_target().is_empty() and t.selected_target().hp<before): failed("Real target lost health");return
	await photo("ArcBoltHit")
	await g.send_key_qa(KEY_1)
	if not await receipt_after(seq,COOLDOWN): failed("Cooldown receipt");return
	var balance:int=hero().aether
	for i in range(55):
		if hero().aether>balance: break
		if hero().hp<=0: failed("Hero downed");return
		if hero().hp<60. and hero().heal<=0.: await g.send_key_qa(KEY_3)
		if hero().power<=.01: await g.send_key_qa(KEY_2)
		elif hero().basic<=.01: await g.send_key_qa(KEY_1)
		await create_timer(.16).timeout
	if not await wait_for(func():return hero().aether>balance): failed("Real reward");return
	if not await wait_for(func():return t.last_combat_report.get("kills",0)==1): failed("Confirmed final blow");return
	if t.last_combat_report.damage<=0. or not t.combat_notice.contains("defeated"): failed("Readable defeat receipt");return
	await photo("Defeated")
	var earned:int=hero().aether
	await g.send_key_qa(KEY_ESCAPE)
	if not await wait_for(func():return not t.running): failed("Exit");return
	await create_timer(.65).timeout
	if not g.press_menu_button("Play local realm") or not g.press_menu_button("Continue local hero"): failed("Resume");return
	if not await wait_for(func():return t.joined and hero().name=="Ember" and hero().aether==earned): failed("Durable reward");return
	if not t.last_combat_report.is_empty() or not t.combat_notice.is_empty(): failed("Stale receipt after reconnect");return
	print("PASS: actual local authority, protected and out-of-range receipts, exact Mage 22 damage, cooldown, confirmed lethal damage and durable Aether, cleared feedback across resume")
	await g.send_key_qa(KEY_ESCAPE)
	if not await wait_for(func():return not t.running): failed("Leave");return
	g.queue_free()
	await process_frame
	quit()
