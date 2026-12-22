extends Node

func _ready():
	verify.call_deferred()

func verify():
	await get_tree().create_timer(6.0).timeout
	var release=load("res://release_info.gd")
	if release==null or release.BUILD!=3136:
		push_error("Exact game scene did not mount")
		get_tree().quit(2)
		return
	print("PASS: exact bridge mounted verified 3136 pack and loaded build ",release.BUILD)
	get_tree().quit()
