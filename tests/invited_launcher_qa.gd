extends SceneTree
## Verify a distributed launcher carries a valid private handoff without ever
## printing or exporting the credential itself. Network fetches are fixtures.
class Boot extends "res://boot.gd":
	var manifest:PackedByteArray
	var pack:PackedByteArray
	func fetch(url:String,_limit:int,_seconds:int)->PackedByteArray:
		await get_tree().process_frame
		if not manifest.is_empty():
			if url==FEED+"channel.json":return manifest
			if url==OWNER:return '{"id":993001160}'.to_utf8_buffer()
			if url==FEED+"game.pck":return pack
		return PackedByteArray()

func _initialize():
	verify.call_deferred()

func verify():
	var args:=OS.get_cmdline_user_args()
	if args.size() not in [2,3] or args[0]!="--isolated-local-qa" or not OS.get_environment("XDG_DATA_HOME").contains("patch-test-"):
		quit(2);return
	var boot:=Boot.new()
	boot.base_path=args[1]
	var expected_build:=Boot.FLOOR
	if args.size()==3:
		boot.manifest=FileAccess.get_file_as_bytes(args[2].path_join("channel.json"))
		boot.pack=FileAccess.get_file_as_bytes(args[2].path_join("game.pck"))
		var item:=Boot.channel(boot.manifest)
		if item.is_empty() or Boot.digest(boot.pack)!=item.sha256:
			quit(2);return
		expected_build=item.build
	root.add_child(boot)
	current_scene=boot
	await scene_changed
	await process_frame
	var t=current_scene.trial
	if not Boot.valid_hash(Boot.INVITE) or t.launch_invite!=Boot.INVITE or t.hosted_origin!=t.Secure.LAUNCH_ORIGIN:
		printerr("FAIL: distributed launcher is missing the hosted access handoff")
		quit(1);return
	if t.Release.BUILD!=expected_build:
		printerr("FAIL: distributed launcher did not load the expected game build")
		quit(1);return
	print("PASS: distributed root launcher carries hosted access, loads build ",expected_build," and selects the fixed Eldryth origin")
	quit()
