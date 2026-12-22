extends Node

const GAME_HASH="e861d447fd4acaf7138348302ef84726235e233d891a25ae7491d8150ae57422"
const GAME_BUILD=3136

func copy_exact(source:String,target:String,expected:=GAME_HASH)->bool:
	# Release QA may seed a content-addressed hard link to avoid duplicating the
	# complete pack on space-constrained build runners. It is still verified
	# byte-for-byte below before the bridge is mounted.
	if FileAccess.file_exists(target) and FileAccess.get_sha256(target)==expected:
		return true
	var input:=FileAccess.open(source,FileAccess.READ)
	var output:=FileAccess.open(target,FileAccess.WRITE)
	if input==null or output==null:return false
	while input.get_position()<input.get_length():
		output.store_buffer(input.get_buffer(mini(1048576,input.get_length()-input.get_position())))
	output.flush()
	var ok:=output.get_error()==OK
	input.close()
	output.close()
	return ok

func _ready():
	var args:=OS.get_cmdline_user_args()
	if args.size()!=3:
		push_error("Bridge QA requires bridge and game pack paths")
		get_tree().quit(2)
		return
	Engine.set_meta("eldryth_invite","a".repeat(64))
	var cache:="user://eldryth-content"
	if DirAccess.make_dir_recursive_absolute(cache)!=OK:
		get_tree().quit(2)
		return
	var target:=cache.path_join("%d-%s.pck"%[GAME_BUILD,GAME_HASH])
	if not copy_exact(args[1],target) or FileAccess.get_sha256(target)!=GAME_HASH:
		push_error("Could not seed exact cached game pack")
		get_tree().quit(2)
		return
	var patch_hash:="3327b095afc934ee88816a8f7b9a508bd91d4c31af633676f66a964f43b5ea70"
	var patch:=cache.path_join("3137-"+patch_hash+".pck")
	if not copy_exact(args[2],patch,patch_hash) or FileAccess.get_sha256(patch)!=patch_hash:
		push_error("Character pack mismatch")
		get_tree().quit(2)
		return
	if not ProjectSettings.load_resource_pack(args[0],true):
		push_error("Could not mount exact bridge pack")
		get_tree().quit(2)
		return
	var scene:=ResourceLoader.load("res://main.tscn","PackedScene",ResourceLoader.CACHE_MODE_IGNORE_DEEP) as PackedScene
	if scene==null:
		push_error("Bridge scene missing")
		get_tree().quit(2)
		return
	get_tree().change_scene_to_packed.call_deferred(scene)
