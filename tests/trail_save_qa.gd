extends SceneTree
# A pre-overland ledger with a real partial mission, paid region and old caches.
func _initialize():
	call_deferred("run")

func run():
	if not "--isolated-local-qa" in OS.get_cmdline_user_args() or FileAccess.file_exists("user://trail_legacy_qa.json"):
		quit(1);return
	var g:Node=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.save_path="user://trail_legacy_qa.json"
	var old:Dictionary={"name":"Ira","faction":0,"sub":1,"build":"Mage","stats":g.L.PRESETS.Mage.duplicate(),"region":1,"found":1,"collected":[1],"defeated":[2],"kills":1,"level":4,"xp":10,"caches":[0],"gold":109,"relics":[g.L.REGIONS[0].reward],"ending":-1,"cleared_regions":[0]}
	g.RegionProgress.initialize(old)
	var bytes:=JSON.stringify(old).to_utf8_buffer()
	var file:=FileAccess.open(g.save_path,FileAccess.WRITE)
	file.store_buffer(bytes)
	file.close()
	g.resume_save()
	var backup:String=g.save_path+".pre-overland-"+bytes.get_string_from_utf8().sha256_text().left(12)+".bak"
	if not g.active or FileAccess.get_file_as_bytes(backup)!=bytes:
		push_error("Missing rollback copy");quit(2);return
	g.walk_region_qa(6)
	var outside:Dictionary=g.read_save()
	if outside.is_empty() or outside.visited!=[0,1,6] or outside.cleared_regions!=[0] or outside.gold!=109 or outside.relics!=old.relics:
		push_error("Migration invented rewards");quit(3);return
	g.resume_save()
	g.walk_region_qa(1)
	var saved:Dictionary=g.read_save()
	if saved.is_empty() or saved.defeated!=[2] or saved.collected!=[1] or saved.caches!=[0] or FileAccess.get_file_as_bytes(backup)!=bytes:
		push_error("Lost progress on return");quit(4);return
	saved.visited.append(1)
	if g.RegionProgress.normalize_save(saved):
		push_error("Invalid ledger accepted");quit(5);return
	print("PASS: old campaign backup byte-exact, gold and relic retained, jumped ahead with no false clears, partial guardian/fragment/cache IDs preserved, duplicate visits rejected")
	g.queue_free()
	await process_frame
	quit()
