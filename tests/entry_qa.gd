extends "open_reach_qa.gd"

func run():
	if not "--isolated-local-qa" in OS.get_cmdline_user_args() or FileAccess.file_exists("user://radical_origin_realm_keys.json"):
		failed("Fresh home required");return
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	t=g.trial
	t.entry_path="user://test.server"
	for bad in ["","8.8.8.8:24680","0.0.0.0:24680","172.32.1.2:24680","192.168.1.12:80","127.0.0.1:65536","127.0.0.1:24680\n10.0.0.4:24680","localhost:24680","10.1.10.2:1234:5678"]:
		if not t.Entry.parse(bad).is_empty(): failed("Endpoint accepted "+bad);return
	if t.Entry.select_host(PackedStringArray(["127.0.0.1","192.168.1.20"]),24680).get("host")!="192.168.1.20": failed("Host address");return
	if not t.Entry.select_host(PackedStringArray(["172.16.0.5","10.2.0.10"]),24680).is_empty(): failed("Ambiguous host");return
	if not g.press_menu_button("Start Game") or t.running or not g.press_menu_button("Retry") or not g.press_menu_button("Back"): failed("Missing destination");return
	if not t.Store.atomic_bytes(t.entry_path,"127.0.0.1:26239\n".to_utf8_buffer()): failed("Fixture");return
	t.hosted_origin="ws://invalid.example"
	if not g.press_menu_button("Start Game") or t.running or not g.press_menu_button("Back"): failed("Unencrypted destination accepted");return
	t.hosted_origin="wss://realm.example"
	if not g.press_menu_button("Start Game") or not is_instance_valid(t.pass_field) or t.running or not g.press_menu_button("Back"): failed("Stale file redirected shared sign-in");return
	t.hosted_origin=""
	if not g.press_menu_button("Start Game") or not g.press_menu_button("Enter Eldryth") or not t.starting: failed("Connect");return
	await g.send_key_qa(KEY_ESCAPE)
	if t.running or t.starting or not g.press_menu_button("Start Game") or not g.press_menu_button("Enter Eldryth"): failed("Cancel");return
	if not await wait_for(func():return not t.running): failed("Timeout");return
	if is_instance_valid(t.local_root) or t.hosting or t.starting or FileAccess.file_exists(t.Store.CLIENT_KEYS) or not g.press_menu_button("Back"): failed("Fallback or key");return
	var invalid:="invalid key fixture"
	if not t.Store.atomic_bytes(t.Store.CLIENT_KEYS,invalid.to_utf8_buffer()): failed("Key fixture");return
	if not g.press_menu_button("Start Game") or t.running or g.press_menu_button("Enter Eldryth") or not g.press_menu_button("Back") or FileAccess.get_file_as_string(t.Store.CLIENT_KEYS)!=invalid: failed("Bad keys");return
	g.queue_free()
	await process_frame
	print("PASS: single LAN selection, ambiguous IP, missing endpoint, cancel, server down, no silent world or replacement key, corrupt key preserved")
	quit()
