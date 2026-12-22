extends SceneTree
func _initialize():run.call_deferred()
func run():
	var args:=OS.get_cmdline_user_args()
	if not OS.get_environment("XDG_DATA_HOME").contains("story-pact-isolated-tls") or args.size()!=3:quit(3);return
	if not ProjectSettings.load_resource_pack(args[0],true) or not ProjectSettings.load_resource_pack(args[1],true):quit(4);return
	var g=load("res://main.tscn").instantiate();root.add_child(g);var t=g.trial
	t.signed_in=FileAccess.get_file_as_string("user://synthetic-pass-key").strip_edges()
	t.signed_origin="wss://localhost:24781";t.hosted_origin=""
	if not t.begin(false,"localhost",24781,{"name":args[2],"people":4,"style":1},false,true,true):quit(5);return
	var until:=Time.get_ticks_msec()+15000
	while Time.get_ticks_msec()<until:
		if t.joined and t.realm_build==3147 and not t.story_pact_view.is_empty() and t.frame.get("story",[]).size()==8 and t.advancement.size()==4:
			var expected:=2 if args[2]=="Support Rowan" else 3
			var me:Dictionary=t.frame.players[t.local_id()]
			if me.name!=args[2] or me.aether!=expected or t.advancement[0]!=(75 if expected==2 else 125) or t.supplies!=[0,3,0] or not t.frame.story[0]&2048 or t.story_pact_view.gid!=0:quit(6);return
			print("PASS: native TLS cold resume ",me.name," Aether=",me.aether," XP=",t.advancement[0]," personal seal, no stale pact")
			t.leave();await create_timer(.3).timeout;g.queue_free();await process_frame;quit(0);return
		await create_timer(.05).timeout
	push_error("TLS resume failed: joined=%s realm=%s"%[t.joined,t.realm_build]);quit(2)
