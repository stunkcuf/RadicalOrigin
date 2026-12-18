extends SceneTree
## No positions set on the live travelers. Walk from the real spawns via
## separate river crossings, then follow the north bank to Valenwood.
func _initialize():
	var api=load("res://trial_runtime.gd")
	var river=api.Sim.Land.Wild.River
	var realm=api.World.new()
	var file:="user://glassrun.fog"
	if not "--isolated-local-qa" in OS.get_cmdline_user_args() or FileAccess.file_exists(file): quit(1);return
	if not realm.add_player(2,"Scout",0,1) or not realm.add_player(3,"Reed",1,1): quit(2);return
	var a:Dictionary=realm.players[2]
	var b:Dictionary=realm.players[3]
	if not realm.personal[2].open(file): quit(3);return
	var start:=Vector3(0,0,-500)
	var goal:=Vector3(0,0,-582)
	var z:float=river.bed(-96)
	var detour:=[start,Vector3(-96,0,z+36),Vector3(-96,0,z-42),goal]
	var stage:=0
	var arrived:=[0,0]
	var pushed:=0.
	var split:=0
	var ford_drift:=0.
	var joined:=0
	for seq in range(1,4201):
		var to:Vector3=start if split==0 else goal
		if a.p.distance_to(start)<.4 and split==0: split=seq
		if stage<detour.size() and b.p.distance_to(detour[stage])<.4: stage+=1
		if not realm.movement(2,seq,aim(a.p,to)) or not realm.movement(3,seq,aim(b.p,detour[mini(stage,3)])): quit(4);return
		if river.force(a.p)>.3 and a.dodge<=0 and not realm.action(2,seq,4): quit(16);return
		realm.step()
		if split>0:
			pushed=minf(pushed,a.p.x)
			if stage==2: ford_drift=maxf(ford_drift,absf(b.p.x+96))
			if a.p.distance_to(goal)<.45 and not arrived[0]: arrived[0]=seq
			if stage==4 and not arrived[1]: arrived[1]=seq
			if arrived[0] and arrived[1]:
				joined=seq
				break
	print("Reunion ticks ",arrived," from ",split," downstream displacement ",-pushed," ford drift ",ford_drift)
	if joined==0 or pushed> -18 or ford_drift>1 or a.p.distance_to(b.p)>1 or arrived[0]>=arrived[1]: quit(5);return
	var frame:Dictionary=api.Protocol.decode(api.Protocol.encode(realm.snapshot_for(2)))
	if frame.is_empty() or frame.players[2].p.distance_to(frame.players[3].p)>1: quit(6);return
	realm.remove_player(3)
	var x:=10.
	var distance:=0.
	var finish:=0
	for seq in range(joined+1,joined+90001):
		var next:=Vector3(x,0,river.bed(x)-42.)
		var last:Vector3=a.p
		if not realm.movement(2,seq,aim(a.p,next)): quit(7);return
		realm.step()
		distance+=last.distance_to(a.p)
		if a.p.distance_to(next)<.35:
			if x>=11700:
				finish=seq
				break
			x+=10
	print("Travel ",distance," metres in ",(finish-joined)*.05," simulation seconds at ",a.p)
	if not finish or api.Sim.Land.Wild.province(a.p)!=2 or realm.hub_fault: quit(8);return
	var checkpoint=api.World.Survey.new()
	if not checkpoint.open(file) or checkpoint.trail.is_empty(): quit(9);return
	var copy:Dictionary=a.duplicate()
	checkpoint.resume(copy)
	if copy.p.distance_to(a.p)>48.1: quit(10);return
	var final_pos:Vector3=a.p
	a.hp=69
	realm.remove_player(2)
	realm.close()
	var after=api.World.Survey.new()
	if not after.open(file): quit(11);return
	copy.p=Vector3.ZERO
	after.resume(copy)
	if copy.p.distance_to(final_pos)>.02 or copy.hp!=69 or after.broad!=checkpoint.broad: quit(12);return
	var bad=after.record()
	bad.trail=[999999999,0,42]
	if after.restore(bad): quit(13);return
	# Bogus coordinates and failed disk writes must keep the last good point.
	var retained:Array=after.trail.duplicate()
	var bytes:=FileAccess.get_file_as_bytes(file)
	after.path="user://no-such-checkpoint-directory/failed.fog"
	copy.p=Vector3.ZERO
	if after.observe({4:copy},4,true) or after.trail!=retained or FileAccess.get_file_as_bytes(file)!=bytes: quit(17);return
	after.path=file
	if not after.observe({4:copy},4) or not after.trail.is_empty(): quit(14);return
	var old=api.World.Survey.new()
	if not old.open(file) or not old.trail.is_empty(): quit(15);return
	# Version-one fog files written before wilderness resume remain valid.
	var legacy=api.World.Survey.new()
	if not legacy.restore(old.record()) or legacy.broad!=old.broad or not legacy.trail.is_empty(): quit(18);return
	copy.p=final_pos
	if not legacy.observe({4:copy},4) or legacy.trail.is_empty(): quit(19);return
	copy.hp=0
	if not legacy.observe({4:copy},4) or not legacy.trail.is_empty(): quit(20);return
	print("PASS: legacy maps, downed recovery and rollback on failed checkpoint")
	print("PASS: divergent routes, reunion, onward walk to Valenwood, periodic and disconnect checkpoints, invalid position rejected, Waystation reset")
	quit()

func aim(p:Vector3,target:Vector3)->Vector2:
	var diff:=target-p
	return (Vector2(diff.x,diff.z)/.28).limit_length()
