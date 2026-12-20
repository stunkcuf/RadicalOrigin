extends "open_reach_qa.gd"

func read_report()->Dictionary:
	var body:=FileAccess.get_file_as_string(t.field_report_last_path)
	var value:Variant=JSON.parse_string(body)
	return value if value is Dictionary else {}

func run():
	if not "--isolated-local-qa" in OS.get_cmdline_user_args() or not OS.get_environment("XDG_DATA_HOME").contains("field-report-") or DirAccess.dir_exists_absolute(ProjectSettings.globalize_path("user://bug_reports")):failed("Isolation required");return
	g=load("res://main.tscn").instantiate();root.add_child(g);g.legacy_saves=true;g.main_menu();t=g.trial
	if not g.press_menu_button("Play local realm"):failed("Local realm");return
	t.name_entry.text="PrivateTestHero"
	t.race_entry.select(4);t.style_entry.select(1)
	if not g.press_menu_button("Enter Waystation"):failed("Create");return
	if not await wait_for(func():return t.joined and t.advancement.size()==4 and t.player_art.has(t.local_id())):failed("Join");return
	if not await walk_to(t.Sim.STEWARD):failed("Explore to steward");return
	await g.send_key_qa(KEY_E)
	if not await wait_for(func():return hero().commission_active):failed("Accept commission");return
	# A report records actually acknowledged state, not arbitrary credentials
	# or receipt dictionary contents. Inject only in the disposable client.
	t.last_combat_report={"zone":t.current_zone(),"sequence":8,"skill":1,"result":0,"damage":25.,"hits":1,"kills":0,"secret":"DO_NOT_WRITE_ME"}
	var seq:int=t.action_seq
	var prior:Vector3=hero().p
	await g.send_key_qa(KEY_F8)
	if not await wait_for(func():return not t.field_report_last_path.is_empty() and FileAccess.file_exists(t.field_report_last_path)):failed("F8 writes report");return
	var report:=read_report()
	if report.is_empty() or absf(report.position_xz_m[0]-prior.x)>.16 or absf(report.position_xz_m[1]-prior.z)>.16 or report.phase!="outpost" or report.mode!="local" or report.class!="Mage" or int(report.commissions[0])!=0 or not report.commissions[1] or int(report.commissions[2])!=0 or int(report.commissions[3])!=0:failed("Actual field report values "+str(report));return
	if report.client_build!=t.Release.BUILD or report.realm_build!=t.realm_build or report.screenshot!="unavailable" or report.last_combat_receipt.damage!=25. or t.action_seq!=seq:failed("Report build, receipt, headless screenshot and no action");return
	var text:=FileAccess.get_file_as_string(t.field_report_last_path)
	for forbidden in ["PrivateTestHero","DO_NOT_WRITE_ME","chat","pass","token","127.0.0.1","user://"]:
		if text.contains(forbidden):failed("Private text leaked: "+forbidden);return
	var first:String=t.field_report_last_path
	await g.send_key_qa(KEY_F8)
	if t.field_report_last_path!=first:failed("Repeated F8 not throttled");return
	var failure:=FileAccess.open("user://report-blocked",FileAccess.WRITE)
	failure.store_string("existing local file");failure.close()
	if t.FieldReport.save(t,"user://report-blocked").ok or FileAccess.get_file_as_string("user://report-blocked")!="existing local file":failed("Write failure not safe");return
	if not await walk_to(t.Sim.LUMEN_NODES[0]):failed("Explore to first node");return
	await g.send_key_qa(KEY_E)
	if not await wait_for(func():return hero().ore==1):failed("Gather");return
	await g.send_key_qa(KEY_I)
	if not t.armory_open:failed("Inventory");return
	while Time.get_ticks_msec()<t.field_report_until:await process_frame
	await g.send_key_qa(KEY_F8)
	if not await wait_for(func():return t.field_report_last_path!=first and FileAccess.file_exists(t.field_report_last_path)):failed("Report while inventory open");return
	var second:=read_report()
	if int(second.commissions[0])!=0 or not second.commissions[1] or int(second.commissions[2])!=1 or int(second.commissions[3])!=0 or second.position_xz_m==report.position_xz_m or second.snapshot_tick<=report.snapshot_tick or not t.armory_open:failed("Updated field report, bag remains open");return
	await g.send_key_qa(KEY_ESCAPE);await g.send_key_qa(KEY_ESCAPE)
	if not await wait_for(func():return not t.running and not is_instance_valid(t.local_root)):failed("Exit");return
	await process_frame
	await create_timer(.4).timeout
	if not g.press_menu_button("Play local realm") or not g.press_menu_button("Continue local hero"):failed("Resume");return
	if not await wait_for(func():return t.joined and t.frame.get("players",{}).has(t.local_id()) and hero().ore==1 and hero().commission_active):failed("Actual same progression after report");return
	if hero().name!="PrivateTestHero":failed("Identity");return
	await g.send_key_qa(KEY_ESCAPE)
	if not await wait_for(func():return not t.running):failed("Final exit");return
	print("PASS: actual F8 in world and bag, exact coordinates and current quest, sanitized receipt, no network action, throttle/failure, headless screenshot unavailable, same hero and progress after resume")
	g.queue_free();await process_frame;quit()
