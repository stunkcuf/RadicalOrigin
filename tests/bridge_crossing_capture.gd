extends "bridge_routes_capture.gd"
## Targeted graphics QA. Stages only the approach in private fresh QA, then
## crosses both complete decks via real movement against local authority.
func run():
	var args:=OS.get_cmdline_user_args()
	if args.size()!=2 or args[0]!="--isolated-local-qa" or not OS.get_environment("XDG_DATA_HOME").contains("route-test-") or FileAccess.file_exists("user://radical_origin_realm_keys.json"):failed("Fresh isolated QA required");return
	shots=args[1]
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.legacy_saves=true
	g.main_menu()
	t=g.trial
	if not g.press_menu_button("Play local realm"):failed("Start");return
	t.name_entry.text="Cairn"
	t.race_entry.select(2)
	t.style_entry.select(0)
	if not g.press_menu_button("Enter Waystation"):failed("Create");return
	if not await wait_for(func():return t.joined and t.realm_build==3027 and is_instance_valid(t.hud)):failed("Join");return
	await create_timer(.6).timeout
	if not await free_route():failed("Free exploration");return
	for i in [1,2]:
		var at:=B.centre(i)+B.axis(i)*(B.half(i)+8.)
		if not await stage(at):failed("Stage isolated approach");return
		print("QA staged approach ",B.NAMES[i]," — walking begins")
		if not await bridge_pass(i,false):failed("Walk "+B.NAMES[i]);return
		if not t.Regional.known(t.frame,B.centre(i)):failed("Survey");return
	print("PASS: both staged-approach bridges walked on matching local authority, survey verified")
	await g.send_key_qa(KEY_ESCAPE)
	if not await wait_for(func():return not t.running and not is_instance_valid(t.local_root)):failed("Exit");return
	g.queue_free()
	await create_timer(.5).timeout
	quit()
