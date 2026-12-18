extends SceneTree

func _initialize():
	var api=load("res://trial_runtime.gd")
	var wild=api.Sim.Land.Wild
	var realm=api.World.new()
	var file:="user://wilderness_test.world"
	if not "--isolated-local-qa" in OS.get_cmdline_user_args() or FileAccess.file_exists(file): quit(1);return
	if not realm.survey.open(file) or not realm.add_player(2,"Traveler",0,1): quit(2);return
	var p:Dictionary=realm.players[2]
	for seq in range(1,5101):
		if not realm.movement(2,seq,Vector2.RIGHT): quit(3);return
		realm.step()
		if seq%500==0:
			var frame:Dictionary=api.Protocol.decode(api.Protocol.encode(realm.snapshot_for(2)))
			if frame.is_empty() or frame.players[2].p.distance_to(p.p)>.02: quit(4);return
	if p.p.x<1350: push_error("Blocked at "+str(p.p));quit(5);return
	print("Eastward walk ended at ",p.p)
	# Sample server snapshots at each reference site and all four corners.
	for i in range(wild.NAMES.size()):
		p.p=wild.point(wild.LOCATIONS[i])
		realm.step()
		var result:Dictionary=api.Protocol.decode_map(api.Protocol.encode_map(realm.personal[2]))
		if result.is_empty() or not (result.provinces&(1<<i)): quit(6);return
	for x in [-1.,1.]:
		for z in [-1.,1.]:
			var corner:Vector3=wild.CENTER+Vector3(x*wild.EXTENT.x,0,z*wild.EXTENT.y)
			var pos:Vector3=realm.zones[0].walk(corner,Vector3(x*10,0,z*10))
			if pos.distance_to(corner)>=1. or not pos.x<wild.EAST or not pos.x>wild.WEST or not pos.z<wild.SOUTH or not pos.z>wild.NORTH: quit(7);return
			p.p=pos
			var packet:Array=api.Protocol.encode(realm.snapshot_for(2))
			if api.Protocol.decode(packet).is_empty(): quit(8);return
			packet[1][0][1][1]+=z*2
			if not api.Protocol.decode(packet).is_empty(): quit(9);return
	var survey=api.World.Survey.new()
	if not survey.open(file) or survey.provinces!=2047: quit(10);return
	realm.close()
	print("PASS: continuous walk over 1.35 km, exact remote positions, all province flags on restart, four corners clamped, invalid coordinates rejected")
	quit()
