extends SceneTree
# Test the actual exported launcher plus its adjacent seed without connecting
# to a live service or displaying any credential.
class Boot extends "res://boot.gd":
	func fetch(_url:String,_limit:int,_seconds:int)->PackedByteArray:
		await get_tree().process_frame
		return PackedByteArray()

func _initialize():
	launch.call_deferred()

func launch():
	var args:=OS.get_cmdline_user_args()
	if not OS.get_environment("XDG_DATA_HOME").contains("patch-test-") or args.size()!=2:
		quit(2)
		return
	var boot:=Boot.new()
	boot.base_path=args[0]
	root.add_child(boot)
	current_scene=boot
	await scene_changed
	await process_frame
	var t=current_scene.trial
	if t.launch_invite.length()!=64 or t.launch_invite.sha256_text()!=args[1] or t.hosted_origin!=t.Secure.LAUNCH_ORIGIN:
		print("FAIL: invitation did not reach the running game")
		quit(1)
		return
	if FileAccess.file_exists(t.Secure.INSTALL_FILE):
		quit(1)
		return
	var key:String=t.Secure.installation()
	if key.length()!=64 or t.Secure.installation()!=key:
		quit(1)
		return
	var f:=FileAccess.open(t.Secure.INSTALL_FILE,FileAccess.WRITE)
	f.store_string("damaged")
	f.close()
	if not t.Secure.installation().is_empty() or FileAccess.get_file_as_string(t.Secure.INSTALL_FILE)!="damaged":
		quit(1)
		return
	print("PASS: invitation handoff, fixed origin, stable profile, damaged identity preserved")
	quit()
