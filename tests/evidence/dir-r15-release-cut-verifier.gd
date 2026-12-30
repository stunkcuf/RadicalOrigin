extends SceneTree
func _initialize():call_deferred("run")
func run():
	var base=OS.get_environment("RO_RECOVERY")
	var args=OS.get_cmdline_user_args()
	if args.size()!=1 or args[0]!="--isolated-local-qa":quit(1);return
	var paths=[
		["packs/game-b26e3969487d296906089040d2222b1ec270b9b56fb34d2f5e5e3c48c9219cc3.pck","b26e3969487d296906089040d2222b1ec270b9b56fb34d2f5e5e3c48c9219cc3",143991700],
		["packs/patch-3327b095afc934ee88816a8f7b9a508bd91d4c31af633676f66a964f43b5ea70.pck","3327b095afc934ee88816a8f7b9a508bd91d4c31af633676f66a964f43b5ea70",97020536],
		["packs/trail-c52d010a65d319ed3042c89a339fe423eb05e2269a400243ae1e510ba827baf8.pck","c52d010a65d319ed3042c89a339fe423eb05e2269a400243ae1e510ba827baf8",52369928],
		["packs/field-cdb188e869effd19641b96eef7002d660ee2c288b23dbc5abc7f7fbb00936bf4.pck","cdb188e869effd19641b96eef7002d660ee2c288b23dbc5abc7f7fbb00936bf4",82105100],
		["packs/encounter-0a9b40d61b0e8715c5a751e3cc6607c33ea3d7ed7ed649a136009bc30ad53f64.pck","0a9b40d61b0e8715c5a751e3cc6607c33ea3d7ed7ed649a136009bc30ad53f64",144970692],
		["packs/settlements-4f71fd42de4c1b69ec4c592f9a0da1083159e808fa0cdd18a1e0bb11d5f45e98.pck","4f71fd42de4c1b69ec4c592f9a0da1083159e808fa0cdd18a1e0bb11d5f45e98",24722152]
	]
	var bridge=OS.get_environment("RO_BRIDGE")
	if FileAccess.get_sha256(bridge)!="f5cfcbc8281faaa75393b16c4e04dfc13cb2ae454d0e917e63e8512c8046c795" or not ProjectSettings.load_resource_pack(bridge,true):quit(2);return
	var cls=load("res://release_bridge.gd")
	var installer=cls.new()
	DirAccess.make_dir_recursive_absolute(installer.CACHE)
	var flow=installer.install_flow()
	if flow.is_empty() or installer.install_flow()!=flow:quit(11);return
	var bad=FileAccess.open(flow,FileAccess.WRITE)
	bad.store_string("isolated corrupt cache fixture")
	bad.close()
	if installer.check(flow,installer.FLOW_HASH,installer.FLOW_BYTES) or installer.install_flow()!=flow:quit(12);return
	print("EMBEDDED FLOW cold/warm/corrupt-repair verified ",FileAccess.get_sha256(flow))
	if flow.is_empty() or not installer.check(flow,installer.FLOW_HASH,installer.FLOW_BYTES):quit(3);return
	for p in paths:
		var path=OS.get_environment("RO_PACKS")+"/"+p[0].get_file()
		if not installer.check(path,p[1],p[2]) or not ProjectSettings.load_resource_pack(path,true):printerr("pack fail ",p[0]);quit(4);return
		print("EXACT MOUNT ",p[0],":",p[2])
	installer.free()
	if not ProjectSettings.load_resource_pack(flow,true):quit(5);return
	if load("res://release_info.gd").BUILD!=3257:quit(13);return
	var main=ResourceLoader.load("res://main.tscn","PackedScene",ResourceLoader.CACHE_MODE_IGNORE_DEEP)
	if main==null:quit(6);return
	print("MAIN PACKED SCENE LOADED; changed compiled flow ",FileAccess.get_sha256(flow))
	var tr=GDScript.new()
	tr.source_code=FileAccess.get_file_as_string(OS.get_environment("CUT_RUNTIME"))
	if tr.reload()!=OK:printerr("CUT_RUNTIME compile failed (frozen base HUD)");quit(30);return
	print("CUT_RUNTIME compiles in frozen pack context; NOT full cumulative HUD integration ", FileAccess.get_sha256(OS.get_environment("CUT_RUNTIME")))
	var held=GDScript.new()
	held.source_code=FileAccess.get_file_as_string(base+"/source-wip/shorebound_rake_presentation.gd")
	if held.reload()!=OK:quit(31);return
	var cases:Array=[{}, {"profile":{}}, {"chapter":0,"profile":{"id":"shore","role":"Raker","variant":0,"attack":"swipe"},"p":Vector3(156,0,28)}]
	for chapter in [0,1]:
		for site in [-1,0,3]:
			for role in ["Raker","Howler"]:
				for variant in [0,1]:
					for position in [Vector3.INF,Vector3(156,0,28),Vector3(166,0,28),Vector3(166.01,0,28),Vector3(184,0,28),Vector3(147,0,28)]:
						var e={"chapter":chapter,"profile":{"id":"shore","role":role,"variant":variant,"attack":"swipe"},"p":position}
						if site>=0:e.site=site
						cases.append(e)
	var same:=0
	var hit:=0
	for e in cases:
		var old:bool=held.matches(e)
		var new:bool=tr.first_fight_camera_target(e)
		if old!=new:printerr("PREDICATE changed ",e);quit(32);return
		same+=1
		if new:hit+=1
	print("Camera-only pure predicate parity ",same," cases, matching ",hit,"; no motion resource mounted")
	quit(0)
