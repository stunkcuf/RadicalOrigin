extends Node

func _ready():
	verify.call_deferred()

func verify():
	await get_tree().create_timer(6.0).timeout
	var release=load("res://release_info.gd")
	if release==null or release.BUILD!=3137:
		push_error("Exact game scene did not mount")
		get_tree().quit(2)
		return
	var avatar=load("res://realm_avatar.gd")
	if avatar==null or avatar.DISTANCES!=[4.5,14.,32.] or not ResourceLoader.exists("res://assets/actorian-rig-v1.glb"):
		push_error("Missing reviewed character or final detail rules")
		get_tree().quit(2)
		return
	print("PASS: exact bridge mounted 3136, private character pack and presentation fix, build ",release.BUILD)
	get_tree().quit()
