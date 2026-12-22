extends Node

func _ready():
	verify.call_deferred()

func verify():
	await get_tree().create_timer(6.0).timeout
	var release=load("res://release_info.gd")
	if release==null or release.BUILD!=3142:
		push_error("Exact game scene did not mount")
		get_tree().quit(2)
		return
	var avatar=load("res://realm_avatar.gd")
	if not ResourceLoader.exists("res://court_art.gd") or not ResourceLoader.exists("res://assets/courts/threshold_ring_spire.glb") or not ResourceLoader.exists("res://encounter_models.gd") or not ResourceLoader.exists("res://assets/encounters/vault-motion-far.glb") or not ResourceLoader.exists("res://attack_outline.gd") or load("res://wilderness_landmarks.gd").POST_RADIUS!=1.60 or not ResourceLoader.exists("res://assets/field_kit/ground_terminal.glb") or not ResourceLoader.exists("res://assets/astral_r2/astral-motion-r1.glb") or not ResourceLoader.exists("res://assets/wilderness_r2/skybreak-lens.glb") or avatar==null or avatar.DISTANCES!=[4.5,14.,32.] or not ResourceLoader.exists("res://assets/actorian-rig-v1.glb"):
		push_error("Missing reviewed character or final detail rules")
		get_tree().quit(2)
		return
	print("PASS: exact bridge mounted the full client through build ",release.BUILD)
	get_tree().quit()
