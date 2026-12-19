extends SceneTree
## Drive the authority using only the directions displayed to the traveler.
## Verify a complete rescue and equipment trip without test placement.
var api
var world
var db
var server

func trip(bend:int)->int:
	var seq:=0
	var file:="user://river-trip-"+str(bend)+".json"
	if FileAccess.file_exists(file): return 2
	db=api.Store.new()
	if not db.open(file): return 3
	var account:Dictionary=db.create("Ember",0,1)
	world=api.World.new()
	world.realm_transact=func(_id,op):return db.transact(account.hash,op)
	server=api.new(null)
	server.sim=world
	server.dedicated=true
	server.realm_store=db
	server.realm_members={2:account.hash}
	var ray=world.zones[0].ray
	ray.bend=bend
	ray.award=server.save_rescue
	if not world.add_player(2,"Ember",0,1): return 4
	var me:Dictionary=world.players[2]
	var walked:=0.
	var cuts:=0
	var legs:=0
	var mode:="rescue"
	for tick in range(16000):
		var s:={"phase":"outpost","realm":true,"ray":ray.packed()}
		var goal:Dictionary=api.Wayfinder.resolve(mode,s,me)
		if not goal.get("p") is Vector3 or me.hp<=0: return 5
		var prev:Vector3=me.p
		var delta:Vector3=goal.p-prev
		var use:bool=goal.line.begins_with("E ")
		seq+=1
		if not world.movement(2,seq,Vector2.ZERO if use else Vector2(delta.x,delta.z).normalized()): return 6
		if use:
			if not world.action(2,seq,api.Sim.Dial.FORGE if api.Sim.Dial.ready(me.glass) else 5): return 7
			legs+=1
			if mode=="rescue": cuts+=1
		world.step()
		walked+=prev.distance_to(me.p)
		if mode=="rescue" and ray.mask==7:
			if cuts!=3 or me.aether!=2: return 8
			mode="river"
		if me.glass==96:
			var load_db=api.Store.new()
			if not load_db.open(file): return 9
			var profile:Dictionary=load_db.resume(account.key).profile
			if profile.glass!=96 or profile.aether!=2 or legs!=7: return 10
			print("PASS: bend ",bend," walked ",roundi(walked)," m, three cuts, two blooms, Sundial, forge, reload")
			return 0
		if use:
			for j in range(8): world.step()
	print("Stuck ",me.p," bend ",bend," glass ",me.glass," mask ",ray.mask," cuts ",cuts)
	return 11

func _initialize():
	if not "--isolated-local-qa" in OS.get_cmdline_user_args() or not OS.get_environment("XDG_DATA_HOME").contains("route-test-"):
		quit(1);return
	api=load("res://trial_runtime.gd")
	for bend in range(3):
		var rc:=trip(bend)
		if world: world.close()
		if server: server.free()
		if rc:
			print("FAIL: river guide ",rc," bend ",bend)
			quit(rc);return
	quit()
