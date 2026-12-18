extends "open_reach_qa.gd"
## Start on the player title. Supply one isolated user home per client.
func wait_for(check:Callable)->bool:
	var limit:=Time.get_ticks_msec()+95000
	while Time.get_ticks_msec()<limit:
		if check.call(): return true
		await process_frame
	return false

func run():
	var args:=OS.get_cmdline_user_args()
	var resume:=args.size()==3 and args[2]=="--resume"
	if args.size()<2 or args[0]!="--isolated-local-qa" or FileAccess.file_exists("user://radical_origin_realm_keys.json")!=resume:
		failed("A fresh client home is required");return
	var scout:=args[1]=="Flint"
	if args.size()==3 and not resume: shots=args[2]
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	t=g.trial
	for i in range(4): await process_frame
	await photo("Title")
	for i in range(1 if resume else 0,2):
		if g.overlay.find_children("*","Button",true,false).size()!=3 or not g.press_menu_button("Start Game"):
			failed("Expected a single world title");return
		if i==0:
			if not is_instance_valid(t.name_entry): failed("New hero expected");return
			t.name_entry.text=args[1]
			t.race_entry.select(2 if scout else 3)
			t.race_entry.item_selected.emit(t.race_entry.selected)
			t.style_entry.select(0 if scout else 1)
			t.style_entry.item_selected.emit(t.style_entry.selected)
			for f in range(5): await process_frame
			await photo("Awakening")
			if not g.press_menu_button("Enter Eldryth"): failed("Enter");return
		elif not t.running or not t.starting: failed("Did not resume directly");return
		if not await wait_for(func():return t.joined and t.player_art.has(t.local_id())): failed("No admission");return
		if is_instance_valid(t.local_root) or t.hosting or not t.wants_realm or hero().name!=args[1] or hero().people!=(2 if scout else 3) or hero().style!=(0 if scout else 1):
			failed("Identity or authority changed");return
		if i==0:
			if not await wait_for(func():return t.frame.players.size()==2): failed("Peer missing");return
			if scout:
				if not await wait_for(func():return t.frame.players.size()==1): failed("Peer did not leave");return
			else:
				t.yaw=.45
				t.pitch=3.3
				t.distance=7.
				for f in range(8): await process_frame
				await photo("Together")
			print("PASS: two distinct travelers in one dedicated world")
		else:
			print("PASS: direct return for ",hero().name)
		await g.send_key_qa(KEY_ESCAPE)
		if not await wait_for(func():return not t.running): failed("Could not leave");return
		await create_timer(1.).timeout
	g.queue_free()
	await process_frame
	quit()
