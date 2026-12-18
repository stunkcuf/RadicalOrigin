extends SceneTree
## Keyboard-equivalent movement intents from the Waystation, then separate
## controlled fixtures for failure, contribution and timer boundaries.
var api
var realm
var db
var owners:Dictionary={}
var seq:=0
var meters:=0.
const FILE="user://cutwater-realm.json"

func move_to(goal:Vector3)->bool:
	var p:Dictionary=realm.players[2]
	for tick in range(3700):
		var pos:Vector3=p.p
		var d:=goal-pos
		seq+=1
		if not realm.movement(2,seq,(Vector2(d.x,d.z)/.28).limit_length()): return false
		realm.step()
		meters+=pos.distance_to(p.p)
		if d.length()<.18: return true
	push_error("Walk stalled at "+str(p.p)+" on way to "+str(goal))
	return false

func use(id:int,code:=5)->bool:
	seq+=1
	if not realm.action(id,seq,code): return false
	for i in range(8): realm.step()
	return true

var server
var keys:Dictionary={}

func add(id:int)->bool:
	var entry:Dictionary=db.create("Walker"+str(id),0,1)
	if entry.is_empty() or not realm.add_player(id,entry.profile.name,0,1): return false
	owners[id]=entry.hash
	keys[id]=entry.key
	return true

func _initialize():
	if not "--isolated-local-qa" in OS.get_cmdline_user_args() or FileAccess.file_exists(FILE):
		quit(1);return
	api=load("res://trial_runtime.gd")
	db=api.Store.new()
	if not db.open(FILE): quit(2);return
	realm=api.World.new()
	server=api.new(null)
	server.sim=realm
	server.dedicated=true
	server.realm_store=db
	server.realm_members=owners
	var ray=realm.zones[0].ray
	ray.award=server.save_rescue
	var result:=exercise(ray)
	if result==0 and not solo_routes(): result=29
	realm.close()
	server.free()
	print("Exit ",result)
	quit(result)

func exercise(ray)->int:
	if not add(2) or not add(3): return 3
	for bend in range(ray.BENDS.size()):
		for i in range(3):
			var pos:Vector3=ray.stake(bend,i)
			if pos.distance_to(ray.center(bend))+ray.REACH>ray.BANK_RADIUS or not "Cut first" in ray.hint(bend<<3,pos): return 28
	var a:Dictionary=realm.players[2]
	var b:Dictionary=realm.players[3]
	if not use(2) or ray.mask: return 4
	if not move_to(Vector3(53,0,-490)) or not move_to(ray.stake(0,0)) or not use(2): return 5
	if ray.mask!=1 or not use(2) or ray.mask!=1: return 6
	if not move_to(ray.stake(0,1)) or not use(2) or ray.mask!=3: return 7
	b.p=a.p
	if not use(3) or ray.helpers.has(3): return 8
	if not add(4): return 9
	var c:Dictionary=realm.players[4]
	c.p=ray.stake(0,2)
	var snap:Dictionary=api.Protocol.decode(api.Protocol.encode(realm.snapshot_for(4)))
	if snap.is_empty() or snap.ray!=ray.packed() or not "2 / 3" in ray.hint(snap.ray,c.p): return 10
	if not use(4) or ray.mask!=7 or a.aether!=2 or c.aether!=2 or b.aether: return 11
	if not use(4) or c.aether!=2: return 12
	var reload_db=api.Store.new()
	if not reload_db.open(FILE) or not reload_db.resume(keys[2]).profile.aether==2 or reload_db.resume(keys[4]).profile.aether!=2 or reload_db.resume(keys[3]).profile.aether: return 13
	if db.rescue([owners[2],owners[2]]) or db.rescue(["fake"]): return 14
	print("PASS: walked ",meters," m from plaza, two cuts, late helper freed ray, bystander excluded, no duplicate and both paid after reload")
	for i in range(ray.ticks): realm.step()
	if ray.bend!=1 or ray.mask: return 15
	# Complete all three cuts on foot at the ford, far bank first.
	a.p=ray.stake(1,2)
	if not use(2) or not move_to(Vector3(-96,0,-494)) or not move_to(ray.stake(1,1)) or not use(2) or not move_to(ray.stake(1,0)) or not use(2): return 16
	if ray.mask!=7 or a.aether!=4 or c.aether!=2: return 17
	for i in range(ray.ticks): realm.step()
	if ray.bend!=2: return 18
	c.p=ray.stake(2,1)
	if not use(4) or not ray.helpers.has(4): return 19
	realm.remove_player(4)
	if ray.helpers.has(4): return 20
	for i in range(ray.ticks): realm.step()
	if ray.mask or ray.bend!=2 or not ray.helpers.is_empty(): return 21
	for id in range(5,11):
		if not add(id): return 22
	a.p=ray.stake(2,0)
	b.p=ray.stake(2,1)
	if not use(2) or not use(3) or ray.mask!=3: return 23
	var packet:Array=api.Protocol.encode(realm.snapshot_for(2))
	var pages:Array=api.Protocol.hub_pages(packet)
	if pages.size()!=2 or var_to_bytes(pages[0]).size()>1200: return 24
	var assembler=api.HubPages.new()
	if not assembler.push(pages[1],-1).is_empty() or assembler.push(pages[0],-1).get("ray",-1)!=ray.packed(): return 25
	for bad in [1,7,24,(ray.WINDOW+1)<<5|1,(ray.FLIGHT+1)<<5|7]:
		packet[0][3]=bad
		if not api.Protocol.decode(packet).is_empty() or ray.valid(bad): return 26
	print("PASS: solo ford, migration, disconnect, timeout, reordered eight-resident pages, malformed states")
	var prior:=FileAccess.get_file_as_bytes(FILE)
	db.path="user://missing/ledger.json"
	a.p=ray.stake(2,2)
	if not use(2) or not realm.hub_fault or not db.last_write_failed or ray.mask!=3 or a.aether!=4 or b.aether!=0 or FileAccess.get_file_as_bytes(FILE)!=prior: return 27
	print("PASS: injected ledger failure paused realm before release with no partial credit")
	return 0

func solo_routes()->bool:
	# Start on the south bank of each bend. No boots, dodge, compass or
	# transit shortcut. Only movement intents can carry this traveler across.
	for bend in range(3):
		var world=api.World.new()
		if not world.add_player(2,"Wren",0,1): return false
		var ray=world.zones[0].ray
		ray.bend=bend
		ray.award=func(ids:Array):return ids==[2]
		var me:Dictionary=world.players[2]
		me.p=ray.stake(bend,0)
		var actions:=0
		var ticks:=0
		for i in range(3):
			var target:Vector3=ray.stake(bend,i)
			while target.distance_to(me.p)>2.5 and ticks<ray.WINDOW:
				var delta:Vector3=target-me.p
				ticks+=1
				if not world.movement(2,ticks,Vector2(delta.x,delta.z).normalized()): return false
				world.step()
			actions+=1
			if not world.action(2,actions,5): return false
			world.step()
		print("Bend ",bend," solo ticks ",ticks+actions," at ",me.p," mask ",ray.mask)
		var success:bool=ray.mask==7
		world.close()
		if not success: return false
	return true
