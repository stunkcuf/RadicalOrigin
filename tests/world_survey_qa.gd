extends SceneTree
## Two explorers chart different ground. A late arrival with no history
## sees neither. Only the returning explorer gets their original map.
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
	if not realm.personal[2].open(file+".east"): quit(11);return
	for seq in range(1,341):
		if not realm.movement(2,seq,Vector2.RIGHT) or not realm.movement(3,seq,Vector2.LEFT):
			quit(3);return
		realm.step()
	var east:Vector3=realm.players[2].p
	var west:Vector3=realm.players[3].p
	var a:Dictionary=codec.decode_map(codec.encode_map(realm.personal[2]))
	var b:Dictionary=codec.decode_map(codec.encode_map(realm.personal[3]))
	if east.x<80 or west.x> -80 or a.chart==b.chart or not survey.known(a.chart,east) or survey.known(a.chart,west) or survey.known(b.chart,east) or not survey.known(b.chart,west) or survey.known(a.chart,Vector3(0,0,-220)):
		push_error("Wrong survey area");quit(4);return
	var invalid:PackedInt32Array=codec.encode_map(realm.personal[2])
	invalid[0]=survey.LIMIT
	if not codec.decode_map(invalid).is_empty(): quit(5);return
	realm.close()
	realm=runtime.World.new()
	if not realm.survey.open(file) or not realm.add_player(4,"Visitor",0,0):
		quit(6);return
	var after:Dictionary=codec.decode_map(codec.encode_map(realm.personal[4]))
	if after.chart!=survey.blank() or after.provinces!=0 or not survey.known(realm.survey.rows,west): quit(7);return
	if not realm.add_player(5,"East",0,0) or not realm.personal[5].open(file+".east"): quit(12);return
	var returning:Dictionary=codec.decode_map(codec.encode_map(realm.personal[5]))
	if returning.chart!=a.chart: quit(13);return
	var path=survey.new()
	path.observe({1:{"hp":1,"p":Vector3.ZERO,"insight":0}})
	var prior:PackedInt32Array=path.rows.duplicate()
	path.observe({1:{"hp":1,"p":Vector3.ZERO,"insight":2}})
	if prior==path.rows or not survey.known(path.rows,Vector3(73,0,0)): quit(14);return
	realm.survey.path="user://missing-directory/failure.world"
	if realm.survey.observe({4:{"hp":10,"p":Vector3(0,0,-220)}}) or not survey.known(realm.survey.rows,west) or survey.known(realm.survey.rows,Vector3(0,0,-220)):
		push_error("Uncommitted discovery leaked");quit(8);return
	realm.close()
	var damaged:=FileAccess.open(file,FileAccess.WRITE)
	damaged.store_string('{"version":1,"rows":[]}')
	damaged.close()
	var fresh=survey.new()
	if fresh.open(file) or FileAccess.get_file_as_string(file)!='{"version":1,"rows":[]}': quit(9);return
	print("PASS: independent east/west survey, private maps, returning and new arrivals after server restart, expanding personal sight, invalid bit mask, write rollback and damaged map preservation")
	quit()
