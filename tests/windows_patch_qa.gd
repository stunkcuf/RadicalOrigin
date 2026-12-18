extends SceneTree
# Run only with a disposable XDG_DATA_HOME, loading the exported launcher.
class Fixture extends "res://boot.gd":
	var manifest:PackedByteArray
	var pack:PackedByteArray
	var mode:=""
	var downloads:=0
	func _ready(): pass
	func fetch(url:String,limit:int,seconds:int)->PackedByteArray:
		await get_tree().process_frame
		if mode=="offline": return PackedByteArray()
		if url==FEED+"channel.json" and limit==1024 and seconds==5: return manifest
		if url==OWNER:
			return ('{"id":1}' if mode=="squat" else '{"id":993001160}').to_utf8_buffer()
		if url==FEED+"game.pck" and limit==pack.size() and seconds==60:
			downloads+=1
			if mode=="partial": return pack.slice(0,pack.size()-1)
			if mode=="corrupt":
				var copy:=pack.duplicate()
				copy[-1]^=1
				return copy
			return pack
		return PackedByteArray()

func _initialize():
	checks.call_deferred()

func check(value:bool,message:String):
	if not value:
		printerr("FAIL: ",message)
		quit(1)
		return
	print("PASS: ",message)

func checks():
	var args:=OS.get_cmdline_user_args()
	if args.size()<2 or args[0]!="--isolated-local-qa" or not OS.get_environment("XDG_DATA_HOME").contains("patch-test-") or DirAccess.dir_exists_absolute(Fixture.CACHE):
		quit(2)
		return
	var f:=Fixture.new()
	root.add_child(f)
	current_scene=f
	f.status=Label.new()
	f.add_child(f.status)
	f.manifest=FileAccess.get_file_as_bytes(args[1].path_join("channel.json"))
	f.pack=FileAccess.get_file_as_bytes(args[1].path_join("game.pck"))
	var m:=Fixture.channel(f.manifest)
	if m.is_empty():
		quit(2)
		return
	if m.build==Fixture.FLOOR:
		f.base_path=args[1].path_join("game.pck")
		check(await f.update()=="Up to date" and f.downloads==0,"no redownload of bundled release")
		f.base_path="user://missing-base.pck"
	for key in ["build","sha256","format","bytes"]:
		var wrong:Dictionary=JSON.parse_string(f.manifest.get_string_from_utf8())
		wrong[key]="../outside"
		check(Fixture.channel(JSON.stringify(wrong).to_utf8_buffer()).is_empty(),"malformed "+key)
	for mode in ["offline","squat","corrupt","partial"]:
		f.mode=mode
		var msg:=await f.update()
		check(msg!="Update installed" and Fixture.installed().is_empty(),"no activation on "+mode)
	check(f.downloads==2,"offline and wrong publisher avoid downloads")
	f.mode=""
	check(await f.update()=="Update installed","install full game pack")
	var path:String=Fixture.installed()[0].path
	check(FileAccess.get_sha256(path)==m.sha256,"installed digest")
	check(await f.update()=="Up to date" and f.downloads==3,"second launch without download")
	var old:=f.manifest
	var next:Dictionary=JSON.parse_string(old.get_string_from_utf8())
	next.sha256="a".repeat(64)
	f.manifest=JSON.stringify(next).to_utf8_buffer()
	check(await f.update()=="Inconsistent update","no silent replacement of a build")
	next.build+=1
	f.manifest=JSON.stringify(next).to_utf8_buffer()
	check(await f.update()=="Patch incomplete" and FileAccess.get_sha256(path)==m.sha256,"bad upgrade leaves working pack")
	f.manifest=old
	var broken:=FileAccess.open(path,FileAccess.WRITE)
	broken.store_8(0)
	broken.close()
	check(await f.update()=="Update installed" and FileAccess.get_sha256(path)==m.sha256,"repair damaged cache")
	f.mode="offline"
	await f.start()
	await scene_changed
	await process_frame
	check(current_scene.name=="RadicalOrigins" and current_scene.status=="menu","launch game after offline restart")
	if args.size()==3:
		await create_timer(1.5).timeout
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png(args[2])==OK,"capture patched title")
	quit()
