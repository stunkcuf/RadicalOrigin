extends SceneTree
func _initialize():run.call_deferred()
func run():
	if not OS.get_environment("XDG_DATA_HOME").contains("interrupt-native-fixture-"):quit(3);return
	var g=load("res://main.tscn").instantiate();root.add_child(g)
	var t=g.trial
	var until:=Time.get_ticks_msec()+60000
	while Time.get_ticks_msec()<until and (not t.dedicated or t.sim.players.size()!=2):
		await process_frame
	if not t.dedicated or t.sim.players.size()!=2:quit(4);return
	var zone=t.sim.zones[t.sim.HUB]
	zone.foes.clear()
	for p in t.sim.players.values():
		p.p=t.Sim.WORKSHOP+Vector3(0,0,0 if p.name.ends_with("1") else 1)
		p.travel_lock=0.;p.invuln=0.;p.recall_combat=0.
	print("Positioned isolated existing heroes at actual Waystation forge.")
