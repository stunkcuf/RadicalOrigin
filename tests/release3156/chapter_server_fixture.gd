extends SceneTree
const Story=preload("res://realm_story.gd")
func _initialize():run.call_deferred()
func run():
	if not OS.get_environment("XDG_DATA_HOME").contains("focus-native-fixture-"):quit(3);return
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	var t=g.trial
	var until:=Time.get_ticks_msec()+60000
	while Time.get_ticks_msec()<until and (not t.dedicated or t.sim.players.size()!=2):
		await process_frame
	if not t.dedicated or t.sim.players.size()!=2:quit(4);return
	# Controlled isolated initial fixture; all actions below are real network inputs.
	for p in t.sim.players.values():
		if p.name=="Focus QA 1":p.p=Story.Land.SITES[0]+Story.GUIDE
		elif p.name=="Focus QA 2":p.p=Story.Land.SITES[0]+Story.GUIDE+Vector3(0,0,1)
		else:quit(5);return
		p.travel_lock=0.;p.invuln=0.
	print("Synthetic two-hero fixture positioned at same guide with personal objectives ready")
