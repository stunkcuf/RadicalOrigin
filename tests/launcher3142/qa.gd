extends Node

const GAME_HASH="b26e3969487d296906089040d2222b1ec270b9b56fb34d2f5e5e3c48c9219cc3"
const GAME_BUILD=3138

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
	if args.size()!=7:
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
	var travel_hash:="c52d010a65d319ed3042c89a339fe423eb05e2269a400243ae1e510ba827baf8"
	var travel:=cache.path_join("3138-"+travel_hash+".pck")
	if not copy_exact(args[3],travel,travel_hash) or FileAccess.get_sha256(travel)!=travel_hash:
		push_error("Trail pack mismatch")
		get_tree().quit(2)
		return
	var field_hash:="cdb188e869effd19641b96eef7002d660ee2c288b23dbc5abc7f7fbb00936bf4"
	var field:=cache.path_join("3140-"+field_hash+".pck")
	if not copy_exact(args[4],field,field_hash) or FileAccess.get_sha256(field)!=field_hash:
		push_error("Field kit mismatch")
		get_tree().quit(2)
		return
	if not copy_exact(args[5],cache.path_join("3141-0a9b40d61b0e8715c5a751e3cc6607c33ea3d7ed7ed649a136009bc30ad53f64.pck"),"0a9b40d61b0e8715c5a751e3cc6607c33ea3d7ed7ed649a136009bc30ad53f64"):
		get_tree().quit(2)
		return
	if not copy_exact(args[6],cache.path_join("3142-4f71fd42de4c1b69ec4c592f9a0da1083159e808fa0cdd18a1e0bb11d5f45e98.pck"),"4f71fd42de4c1b69ec4c592f9a0da1083159e808fa0cdd18a1e0bb11d5f45e98"):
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
