extends SceneTree
## Keyboard-equivalent movement intents from the Waystation, then separate
## controlled fixtures for speed, stream resistance and corrupt data checks.
var api
var realm
var db
var owners:Dictionary={}
var seq:=0
var meters:=0.
const FILE="user://river-realm.json"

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

func _initialize():
	if not "--isolated-local-qa" in OS.get_cmdline_user_args() or FileAccess.file_exists(FILE):
		quit(1);return
	api=load("res://trial_runtime.gd")
	var dial=api.Sim.Dial
	db=api.Store.new()
	if not db.open(FILE): quit(2);return
	var scout:Dictionary=db.create("Reed",0,1)
	var guest:Dictionary=db.create("Flint",2,0)
	owners={2:scout.hash,3:guest.hash}
	# Recreate an actual v8 schema with a relic and a partial commission.
	var before:Dictionary=api.Store.read_json(FILE)
	before.version=8
	for profile in before.profiles.values(): profile.erase("glass")
	var old:Dictionary=before.profiles[scout.hash]
	old.merge({"relics":2,"relic":2,"aether":7,"ore":1,"commission_active":true,"routes":8},true)
	var raw:=JSON.stringify(before)
	if not api.Store.atomic_bytes(FILE,raw.to_utf8_buffer()) or not db.open(FILE): quit(3);return
	realm=api.World.new()
	realm.realm_transact=func(id:int,op:String):return db.transact(owners[id],op)
	for id in owners:
		var profile:Dictionary=db.profiles[owners[id]]
		if not realm.add_player(id,profile.name,profile.people,profile.style): quit(4);return
		realm.apply_profile(realm.players[id],profile)
	var a:Dictionary=realm.players[2]
	var b:Dictionary=realm.players[3]
	if a.glass or b.glass or realm.action(2,1,dial.FORGE) or not db.transact(scout.hash,"riverstride").is_empty(): quit(5);return
	if not move_to(dial.SITES[0]) or not use(2) or a.glass!=1 or b.glass!=0: quit(6);return
	var backup:=FILE+".v8-"+raw.sha256_text().left(12)+".bak"
	if FileAccess.get_file_as_string(backup)!=raw or not use(2) or a.glass!=1: quit(7);return
	# Another player can pick the same flower. No server-global depletion.
	b.p=a.p
	b.hp=71
	if not use(3) or b.glass!=1 or b.hp!=71: quit(8);return
	if not move_to(dial.SITES[2]) or not use(2) or a.glass!=5: quit(9);return
	if not db.transact(scout.hash,"bloom_4").is_empty() or dial.ready(a.glass): quit(10);return
	for target in [Vector3(-96,0,-493),Vector3(-96,0,-578),Vector3(0,0,-580),dial.DIAL]:
		if not move_to(target): quit(11);return
	if not use(2) or not dial.ready(a.glass) or b.glass!=1 or realm.action(2,seq+1,dial.FORGE): quit(12);return
	var packet:Array=api.Protocol.encode(realm.snapshot_for(2))
	var frame:Dictionary=api.Protocol.decode(packet)
	if frame.is_empty() or frame.players[2].glass!=a.glass or frame.players[2].routes!=a.routes: quit(13);return
	packet[1][0][0][14]=64<<5
	if not api.Protocol.decode(packet).is_empty(): quit(14);return
	for target in [Vector3(-96,0,-578),Vector3(-96,0,-493),Vector3(-5,0,-48),Vector3(0,0,11),api.Sim.WORKSHOP]:
		if not move_to(target): quit(15);return
	var prior:=FileAccess.get_file_as_bytes(FILE)
	db.path="user://unavailable/ledger.json"
	if not use(2,dial.FORGE) or not db.last_write_failed or not dial.ready(a.glass) or FileAccess.get_file_as_bytes(FILE)!=prior: quit(16);return
	db.path=FILE
	if not use(2,dial.FORGE) or a.glass!=96 or realm.action(2,seq+1,dial.FORGE): quit(17);return
	print("PASS: walked ",meters," m round trip via Bellstone, shared bloom, recovered memory, rejected remote, failed and repeated crafts")
	var reload_db=api.Store.new()
	if not reload_db.open(FILE): quit(18);return
	var renewed:Dictionary=reload_db.resume(scout.key).profile
	if renewed.glass!=96 or renewed.relic!=2 or renewed.ore!=1 or renewed.aether!=7 or renewed.routes!=a.routes or reload_db.resume(guest.key).profile.glass!=1: quit(19);return
	for player in [a,b]:
		player.p=Vector3(1000,0,0)
		if not realm.movement(player.id,seq+2,Vector2.RIGHT): quit(20);return
	realm.step()
	if absf((a.p.x-b.p.x)-.098)>.001: quit(21);return
	for player in [a,b]:
		player.p=Vector3(0,0,-540)
		if not realm.movement(player.id,seq+3,Vector2.ZERO): quit(22);return
	realm.step()
	if absf(a.p.x/b.p.x-.3)>.002: quit(23);return
	for player in [a,b]:
		player.p=Vector3.ZERO
		if not realm.movement(player.id,seq+4,Vector2.RIGHT): quit(24);return
	realm.step()
	if a.p!=b.p: quit(25);return
	for bits in [7,64,97,128,-1]:
		renewed.glass=bits
		if api.Store.valid_profile(renewed): quit(26);return
	for size in [Vector2(640,480),Vector2(1280,720)]:
		var ui:Dictionary=api.HUD.armory_layout(size)
		if not ui.panel.encloses(ui.stride) or ui.stride.intersects(ui.stow) or ui.stride.intersects(ui.rows[2]): quit(27);return
	realm.close()
	print("PASS: v8 exact backup, current ledger resume, separate keys, no gear, Aether or quest loss, +35% wilderness speed, 70% drift reduction, normal hub speed, wire, ledger and layout guards")
	quit()
