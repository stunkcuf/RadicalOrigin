extends SceneTree
## Independent authority cross-zone, resource and persistence checks of chest armor.
const S=preload("res://trial_sim.gd")
const A=S.Armor
const H=preload("res://trial_hud.gd")
const Store=preload("res://realm_store.gd")
const W=preload("res://realm_world.gd")
const B=preload("res://realm_inventory.gd")
const Frontier=preload("res://realm_frontier_sim.gd")
const Reservoir=preload("res://realm_reservoir_sim.gd")
var errors:=0
func _initialize(): call_deferred("run")
func check(ok:bool,detail:String):
	if not ok:
		errors+=1
		push_error(detail)
func close(a:float,b:float)->bool: return absf(a-b)<.051
func fixture():
	return {"id":1,"p":Vector3(2,0,0),"home":Vector3(2,0,0),"hp":500.,"max_hp":500.,"profile":S.Combat.profile(2,0),"yaw":0.,"wind":0.,"cast":{},"cd":90.,"sequence":0}
func run():
	if not "--isolated-local-qa" in OS.get_cmdline_user_args() or not OS.get_environment("XDG_DATA_HOME").contains("armor-adversarial-"): quit(3);return
	# Real ledger commits. Start with a v12 ledger with advancement/stock/relic.
	var store:=Store.new()
	var path:="user://armor-adversarial.json"
	check(store.open(path),"open fresh")
	var created:=store.create("Armor QA",2,1)
	var friend:=store.create("Other QA",1,0)
	check(not created.is_empty() and not friend.is_empty(),"create identities")
	if created.is_empty() or friend.is_empty(): quit(2);return
	var key:String=created.key
	var id:String=created.hash
	var other:String=friend.hash
	for i in range(6): check(not store.transact(id,"hunt").is_empty(),"earn Aether")
	for i in range(5): check(not store.transact(id,"gather_sunresin").is_empty(),"earn resin")
	var before:=FileAccess.get_file_as_bytes(path)
	var original:Dictionary=store.profiles[id].duplicate(true)
	check(store.disk_version==12,"material stocks and earned XP on v12")
	var sim:=S.new()
	sim.realm=true;sim.managed=true;sim.phase="outpost"
	sim.add_player(1,"Armor QA",2,1)
	sim.add_player(2,"Other QA",1,0)
	var p:Dictionary=sim.players[1]
	sim.apply_profile(p,original)
	sim.realm_transact=func(peer:int,op:String):return store.transact(id if peer==1 else other,op)
	p.p=Vector3.ZERO
	p.hp=37.
	check(not sim.can_change_armor(p,1),"no distant unowned forge")
	p.p=S.WORKSHOP
	p.recall_combat=3.
	check(not sim.can_change_armor(p,1),"combat lock")
	p.recall_combat=0.
	p.hub_cd=0.
	p.travel_lock=0.
	sim.foes={1:{"hp":10.,"p":p.p+Vector3(2,0,0)}}
	check(not sim.can_change_armor(p,1),"hostile proximity")
	sim.foes.clear()
	var failed_path:=store.path
	store.path=path+"/not-a-dir"
	sim.fit_armor(p,1)
	check(p.armor==[0,0] and p.aether==original.aether and p.supplies==original.supplies and p.hp==37. and FileAccess.get_file_as_bytes(path)==before,"failed write cannot equip/spend/heal")
	store.path=failed_path
	p.hub_cd=0.
	sim.fit_armor(p,1)
	check(p.armor==[1,1] and p.aether==4 and p.supplies[1]==3 and p.hp==37. and store.disk_version==13,"first craft exact spend, no healing, v13")
	p.hub_cd=0.
	sim.fit_armor(p,2)
	check(p.armor==[3,2] and p.aether==1 and p.supplies[1]==0 and p.hp==37.,"second craft exact spend")
	var durable:=FileAccess.get_file_as_bytes(path)
	p.p=Vector3.ZERO;p.hub_cd=0.
	sim.fit_armor(p,1)
	check(p.armor==[3,1] and p.aether==1 and p.supplies[1]==0 and p.hp==37.,"free remote swap")
	p.hub_cd=0.
	sim.fit_armor(p,0)
	check(p.armor==[3,0] and p.aether==1 and p.supplies[1]==0 and p.hp==37.,"stow preserves ownership")
	p.hub_cd=0.;sim.fit_armor(p,2)
	check(p.armor==[3,2] and p.aether==1 and p.supplies[1]==0 and p.hp==37.,"free re-equip")
	check(store.profiles[other].armor==[0,0] and store.profiles[other].aether==0,"other identity unchanged")
	var reopened:=Store.new()
	check(reopened.open(path),"reopen v13")
	check(reopened.resume(key).profile.armor==[3,2] and reopened.resume(key).profile.supplies[1]==0 and reopened.resume(key).profile.aether==1,"exact persisted ownership and resources")
	check(not A.valid([1,2]) and not A.valid([4,0]) and not A.valid([1,1.5]) and not A.valid([0,2]),"invalid ownership fields")
	# Packet only includes recipient mask; reject forged duplicates, unknown recipient, and unowned selection.
	sim.players[2].armor=[1,1]
	var packed:=A.packet(0,sim.players,1)
	var decoded:=A.read(packed,1)
	check(decoded.mask==3 and decoded.roster=={1:2,2:1},"own mask and equipped roster only")
	check(A.read(packed,3).is_empty(),"unknown recipient rejected")
	var bad:=packed.duplicate();bad[2]=1
	check(A.read(bad,1).is_empty(),"unowned recipient selection rejected")
	bad=packed.duplicate();bad[6]=1
	check(A.read(bad,1).is_empty(),"duplicate actor rejected")
	bad=packed.duplicate();bad[1]=5
	check(A.read(bad,1).is_empty(),"invalid zone rejected")
	# Check actual damage, not just the advertised modifier, in all three combat simulations.
	var frontier:=Frontier.new();frontier.receive_player(p.duplicate(true));frontier.frontier_state=S.Frontier.SURGE
	var reservoir:=Reservoir.new();reservoir.receive_player(p.duplicate(true));reservoir.reservoir_state=S.Reservoir.PUMPS
	var arenas:Array=[sim,frontier,reservoir]
	sim.phase="wave";sim.wave=1
	for arena in arenas:
		var q:Dictionary=arena.players[1]
		q.p=Vector3.ZERO
		q.expeditions=1;q.relic=2;q.invuln=0.;q.hp=100.
		for chest in [0,1,2]:
			q.armor=[3,chest];q.hp=100.
			var e:Dictionary=fixture();arena.foes={1:e}
			arena.enemy_damage(e,26.,q)
			var expected:float=26.*(1.+float(S.sigil_bonus(1)+S.Gear.damage(2)+(8 if chest==2 else 0))*.01)
			check(close(500.-e.hp,expected),"actual zone outgoing %s %d: %s != %s"%[arena.phase,chest,500.-e.hp,expected])
			arena.hit_player(q,40.)
			check(close(q.hp,66. if chest==1 else 60.),"actual zone incoming %s %d: %s"%[arena.phase,chest,q.hp])
	# Verify displayed numbers for every class with armor, mastery and weapon,
	# and no armor modifier for a legacy realm.
	for style in range(4):
		p.style=style;p.expeditions=3;p.relic=2;p.armor=[3,2];p.commissions=2;p.clears=1;p.advancement=[19000,7,7,5]
		for action in [1,2]:
			var bonus:int=S.sigil_bonus(3)+S.Gear.damage(2)
			var factor:float=S.Progress.factor(p.advancement,0)*1.12
			var expected:=S.Kit.amount(S.Kit.estimate(style,action,bonus+8,factor))
			var legacy:=S.Kit.amount(S.Kit.estimate(style,action,bonus,factor))
			check(H.damage_help(p,p.advancement,action,3048).begins_with(expected),"3048 damage preview %d %d"%[style,action])
			check(H.damage_help(p,p.advancement,action,3046).begins_with(legacy),"3046 preview %d %d"%[style,action])
	# Check all race/class torso palettes and restore exact original override resources.
	var g:Node3D=load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	for people in range(5):
		for style in range(4):
			var actor:Node3D=g.FactionArt.create(g,Vector3.ZERO,people,S.STYLES[style])
			var torso:=actor.get_node_or_null("Rig/Torso") as MeshInstance3D
			check(torso!=null,"torso %d/%d"%[people,style])
			if torso==null: actor.free();continue
			var materials:Array=[]
			for i in range(torso.mesh.get_surface_count()): materials.append(torso.get_surface_override_material(i))
			for chest in [1,2,0]:
				A.equip(actor,chest)
				var changed:=0
				for i in range(materials.size()):
					if torso.get_surface_override_material(i)!=materials[i]: changed+=1
				check((changed>0 if chest>0 else changed==0),"torso actual tint / restore %d/%d/%d"%[people,style,chest])
			actor.free()
	g.queue_free()
	await process_frame
	print("ARMOR INDEPENDENT QA: %d failures. Atomic forge, no healing, resource deduction, stow/swap, second identity, cold ledger, malformed roster, three combat zones, 4-class explicit preview and 20 race/class material restoration."%errors)
	quit(2 if errors else 0)
