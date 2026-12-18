extends SceneTree
## Two explorers chart different ground. A late arrival with no history
## receives both discoveries, including after a fresh server instance.
func _initialize():
	var runtime=load("res://trial_runtime.gd")
	var survey=runtime.World.Survey
	var codec=runtime.Protocol
	var file:="user://test.world"
	if not "--isolated-local-qa" in OS.get_cmdline_user_args() or FileAccess.file_exists(file):
		quit(1);return
	var realm=runtime.World.new()
	if not realm.survey.open(file) or not realm.add_player(2,"East",0,0) or not realm.add_player(3,"West",1,1):
		quit(2);return
	for seq in range(1,341):
		if not realm.movement(2,seq,Vector2.RIGHT) or not realm.movement(3,seq,Vector2.LEFT):
			quit(3);return
		realm.step()
	var east:Vector3=realm.players[2].p
	var west:Vector3=realm.players[3].p
	var a:Dictionary=codec.decode(codec.encode(realm.snapshot_for(2)))
	var b:Dictionary=codec.decode(codec.encode(realm.snapshot_for(3)))
	if east.x<80 or west.x> -80 or a.chart!=b.chart or not survey.known(a.chart,east) or not survey.known(a.chart,west) or survey.known(a.chart,Vector3(0,0,-220)):
		push_error("Wrong survey area");quit(4);return
	var invalid:Array=codec.encode(realm.snapshot_for(2))
	invalid[0][28]=survey.LIMIT
	if not codec.decode(invalid).is_empty(): quit(5);return
	realm.close()
	realm=runtime.World.new()
	if not realm.survey.open(file) or not realm.add_player(4,"Visitor",0,0):
		quit(6);return
	var after:Dictionary=codec.decode(codec.encode(realm.snapshot_for(4)))
	if after.chart!=a.chart: quit(7);return
	realm.survey.path="user://missing-directory/failure.world"
	if realm.survey.observe({4:{"hp":10,"p":Vector3(0,0,-220)}}) or realm.survey.rows!=a.chart:
		push_error("Uncommitted discovery leaked");quit(8);return
	realm.close()
	var damaged:=FileAccess.open(file,FileAccess.WRITE)
	damaged.store_string('{"version":1,"rows":[]}')
	damaged.close()
	var fresh=survey.new()
	if fresh.open(file) or FileAccess.get_file_as_string(file)!='{"version":1,"rows":[]}': quit(9);return
	print("PASS: independent east/west survey, shared snapshots, unseen territory hidden, new arrival after server restart, invalid bit mask, write rollback and damaged map preservation")
	quit()
