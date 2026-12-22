extends SceneTree
func _initialize():run.call_deferred()
func run():
	var args:=OS.get_cmdline_user_args()
	if not OS.get_environment("XDG_DATA_HOME").contains("charm-attunement-tls") or args.size()!=2:quit(3);return
	if not ProjectSettings.load_resource_pack(args[0],true) or not ProjectSettings.load_resource_pack(args[1],true):quit(4);return
	var g=load("res://main.tscn").instantiate();root.add_child(g);var t=g.trial
	t.signed_in=FileAccess.get_file_as_string("user://synthetic-pass-key").strip_edges()
	t.signed_origin="wss://localhost:24781";t.hosted_origin=""
	if not t.begin(false,"localhost",24781,{"name":"Charm Aster","people":4,"style":1},false,true,true):quit(5);return
	var until:=Time.get_ticks_msec()+20000
	while Time.get_ticks_msec()<until:
		if t.joined and t.realm_build==3148 and t.frame.get("story",[]).size()==8 and t.advancement.size()==4 and t.frame.players[t.local_id()].has("charm"):
			var me:Dictionary=t.frame.players[t.local_id()]
			if me.name!="Charm Aster" or me.aether!=4 or t.advancement[0]!=150 or t.supplies!=[0,6,1] or me.charm!=1 or t.Sim.Charms.rank(me,1,t.frame.story,t.realm_build)!=3:push_error("Incorrect durable receipt");quit(6);return
			print("PASS: exact native TLS cold resume ",me.name," Aether=",me.aether," XP=",t.advancement[0]," stock=",t.supplies," charm rank III")
			t.leave();await create_timer(.3).timeout;g.queue_free();await process_frame;quit(0);return
		await create_timer(.05).timeout
	push_error("TLS resume failed: joined=%s realm=%s"%[t.joined,t.realm_build]);quit(2)
