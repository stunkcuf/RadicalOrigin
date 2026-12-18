extends SceneTree
## Exercise server movement and snapshot decoding at every campaign site
## without a client-supplied position or any profile or storage connection.
func _initialize():
	var runtime=load("res://trial_runtime.gd")
	var land=runtime.Sim.Land
	var realm=runtime.World.new()
	var seq:=0
	for id in [2,3]:
		if not realm.add_player(id,"Survey "+str(id),0,id-2):
			push_error("Admission failed");quit(1);return
	for site in [Vector3(35,0,16),land.START,land.SITES[0],Vector3(-96,0,-390),Vector3(-96,0,-890),land.SITES[1],land.SITES[2],land.SITES[3],land.SITES[4],land.SITES[5],land.SITES[6]]:
		for tick in range(56000):
			seq+=1
			var done:=true
			for id in [2,3]:
				var delta:Vector3=site-realm.players[id].p
				var direction:=Vector2.ZERO
				if delta.length()>.5:
					done=false
					direction=Vector2(delta.x,delta.z).normalized()
				if not realm.movement(id,seq,direction):
					push_error("Rejected input");quit(2);return
			realm.step()
			if done: break
		var frame:Dictionary=runtime.Protocol.decode(runtime.Protocol.encode(realm.snapshot_for(2)))
		for id in [2,3]:
			if not frame.get("players",{}).has(id) or frame.players[id].p.distance_to(site)>1 or realm.zone_of(id)!=0:
				push_error("Unreachable "+str(site)+" stopped "+str(realm.players[id].p));quit(3);return
		var survey:Dictionary=runtime.Protocol.decode_map(runtime.Protocol.encode_map(realm.personal[2]))
		var i:int=land.SITES.find(site)
		if survey.is_empty() or (i>=0 and survey.towns!=(1<<(i+1))-1) or (site.z==-890 and survey.towns!=1):
			push_error("Settlement fog "+str(site)+" "+str(survey.get("towns")));quit(4);return
		print("Walked to ",site," • ",land.title(site))
	realm.close()
	print("PASS: two server-simulated heroes reached the campaign start and seven story coordinates on foot with replicated positions")
	quit()
