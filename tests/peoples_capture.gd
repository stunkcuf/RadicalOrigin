extends "open_reach_qa.gd"
## Capture actual character creation previews, without contacting a realm.
func run():
	var args:=OS.get_cmdline_user_args()
	if args.size()!=2 or args[0]!="--isolated-local-qa" or not OS.get_environment("XDG_DATA_HOME").contains("route-test-") or FileAccess.file_exists("user://radical_origin_realm_keys.json"):
		failed("Fresh isolated preview required");return
	shots=args[1]
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	t=g.trial
	for i in range(4): await process_frame
	t.create_traveler({"host":"127.0.0.1","port":24680,"secure":false})
	for entry in [[0,2,"Kael","PAX-Rogue"],[2,0,"Thalen","Mitpal-Vanguard"],[4,2,"Nyra","Actorian-Veilblade"],[1,1,"Axiom","UX13-AstralFocus"],[3,3,"Ilyra","Swathern-DawnCenser"]]:
		t.name_entry.text=entry[2]
		t.race_entry.select(entry[0])
		t.style_entry.select(entry[1])
		t.style_entry.item_selected.emit(entry[1])
		await create_timer(.25).timeout
		await photo(entry[3])
	print("PASS: rendered five imported people on actual character creation previews")
	g.queue_free()
	await create_timer(.3).timeout
	quit()
