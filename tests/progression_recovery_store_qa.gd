extends SceneTree
## Run against the isolated reconstructed 3019-v12 recovery source.
const S=preload("res://realm_store.gd")
const FILE="user://recovery-fixture.json"
func _initialize(): call_deferred("run")
func fail(note:String):
	push_error(note)
	quit(2)
func run():
	if not "--isolated-local-qa" in OS.get_cmdline_user_args() or FileAccess.file_exists(FILE):
		fail("Fresh isolated home required");return
	var db:=S.new()
	if not db.open(FILE): fail("Open");return
	var a:=db.create("Aster",4,1)
	var b:=db.create("Briar",2,0)
	if a.is_empty() or b.is_empty() or db.transact(a.hash,"gather_dawnleaf").is_empty(): fail("Legacy create/gather");return
	var legacy:Dictionary=S.read_json(FILE)
	if legacy.version!=11 or legacy.profiles[a.hash].has("advancement"): fail("Legacy v11 writes");return
	# Stand in for a valid external v12 checkpoint. Only the fixture writer
	# sets these fields; the rollback authority must never change them.
	legacy.version=12
	legacy.profiles[a.hash].advancement=[600,1,1,1]
	legacy.profiles[b.hash].advancement=[65,0,0,0]
	if not S.atomic_json(FILE,legacy) or not db.open(FILE): fail("v12 checkpoint");return
	var bytes:=FileAccess.get_file_as_bytes(FILE)
	var before:=db.profiles.duplicate(true)
	for variant in ["decrease","increase","remove","missing","invalid-new"]:
		var next:=before.duplicate(true)
		match variant:
			"decrease": next[a.hash].advancement=[300,1,0,0]
			"increase": next[a.hash].advancement=[601,1,1,1]
			"remove": next.erase(b.hash)
			"missing": next[a.hash].erase("advancement")
			"invalid-new":
				next["a".repeat(64)]=before[a.hash].duplicate(true)
		if db.persist(next) or not db.last_write_failed or db.profiles!=before or FileAccess.get_file_as_bytes(FILE)!=bytes:
			fail("Unsafe write accepted: "+variant);return
	for op in ["train_0","train_1","train_2"]:
		if not db.transact(a.hash,op).is_empty() or FileAccess.get_file_as_bytes(FILE)!=bytes:
			fail("Recovery training");return
	var c:=db.create("Cedar",0,2)
	if c.is_empty() or c.profile.advancement!=[0,0,0,0]: fail("New v12 hero");return
	if db.transact(a.hash,"hunt").is_empty() or db.transact(a.hash,"gather_sunresin").is_empty() or not db.open(FILE): fail("Recovery rewards");return
	var current:=db.resume(a.key)
	if current.profile.advancement!=[600,1,1,1] or current.profile.aether!=before[a.hash].aether+1 or current.profile.supplies!=[1,1,0] or db.resume(b.key).profile!=before[b.hash] or S.read_json(FILE).version!=12:
		fail("v12 recovery lost progress");return
	var bad:Dictionary=S.read_json(FILE)
	bad.profiles[a.hash].advancement=[99,1,0,0]
	if not S.atomic_json(FILE,bad): fail("Create corrupt fixture");return
	var bad_bytes:=FileAccess.get_file_as_bytes(FILE)
	if db.open(FILE) or FileAccess.get_file_as_bytes(FILE)!=bad_bytes: fail("Malformed v12 accepted");return
	print("PASS: recovery v11 writes and v12 opening, immutable XP/rank, new zero-XP profile, old hunt/material awards, no dropped hero or malformed checkpoint rewrite")
	quit()
