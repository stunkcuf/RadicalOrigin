extends SceneTree
const S=preload("res://trial_sim.gd")
const A=S.Armor
const Store=preload("res://realm_store.gd")
const World=preload("res://realm_world.gd")
const Bag=preload("res://realm_inventory.gd")
const FILE="user://armor-fixture.json"
var world:RefCounted
func _initialize(): call_deferred("run")
func fail(note:String):
	push_error(note)
	if world: world.close()
	quit(2)
func run():
	if not "--isolated-local-qa" in OS.get_cmdline_user_args() or FileAccess.file_exists(FILE): fail("Fresh isolated home required");return
	var db:=Store.new()
	if not db.open(FILE): fail("Open");return
	var one:=db.create("Rook",2,0)
	var two:=db.create("Aster",4,1)
	if one.is_empty() or two.is_empty(): fail("Create");return
	for i in range(5):
		if db.transact(one.hash,"hunt").is_empty() or db.transact(one.hash,"gather_sunresin").is_empty(): fail("Earn stock");return
	var v12:=FileAccess.get_file_as_bytes(FILE)
	if Store.read_json(FILE).version!=12: fail("Unexpected eager schema migration");return
	world=World.new()
	world.realm_transact=func(id,op):return db.transact(one.hash if id==2 else two.hash,op)
	world.add_player(2,"Rook",2,0)
	world.add_player(3,"Aster",4,1)
	var sim:RefCounted=world.zones[0]
	var p:Dictionary=world.players[2]
	var friend:Dictionary=world.players[3]
	world.apply_profile(p,db.resume(one.key).profile)
	p.hp=60.
	p.p=Vector3.ZERO
	if sim.action(2,1,A.FIRST_ACTION+1): fail("Remote unowned purchase");return
	p.p=S.WORKSHOP
	if not sim.action(2,2,A.FIRST_ACTION+1): fail("Craft admission");return
	sim.perform(p,A.FIRST_ACTION+1)
	p.queued.clear()
	if p.armor!=[1,1] or p.supplies!=[0,3,0] or p.aether!=3 or p.hp!=60. or friend.armor!=[0,0] or Store.read_json(FILE).version!=13: fail("Atomic craft, migration, no heal or other-player isolation");return
	var backup:=FILE+".v12-"+v12.get_string_from_utf8().sha256_text().left(12)+".bak"
	if FileAccess.get_file_as_bytes(backup)!=v12: fail("Exact pre-migration backup");return
	p.invuln=0
	sim.hit_player(p,20.)
	if not is_equal_approx(p.hp,43.): fail("Actual armor mitigation");return
	p.recall_combat=0.
	p.hub_cd=0.
	sim.perform(p,A.FIRST_ACTION+2)
	if p.armor!=[3,2] or p.aether!=0 or p.supplies!=[0,0,0] or not is_equal_approx(p.hp,43.) or A.damage(p)!=8 or A.incoming(p)!=1.: fail("Offensive chest / cost / no heal");return
	var target:Dictionary={"id":901,"p":p.p,"home":p.p,"hp":100.,"max_hp":100.,"contributors":{}}
	sim.enemy_damage(target,20.,p)
	if not is_equal_approx(target.hp,78.4): fail("Actual offensive armor damage");return
	var before:Dictionary=db.resume(one.key).profile
	var invalid:=db.profiles.duplicate(true)
	invalid[one.hash].armor=[1,1]
	if db.persist(invalid) or db.resume(one.key).profile!=before: fail("Lost permanent ownership");return
	# Owned items remain available far from forge, but never in combat.
	p.p=Vector3.ZERO
	p.recall_combat=8.
	p.hub_cd=0.
	if sim.action(2,3,A.FIRST_ACTION): fail("Unsafe stow admitted");return
	p.recall_combat=0.
	sim.perform(p,A.FIRST_ACTION)
	p.hub_cd=0.
	sim.perform(p,A.FIRST_ACTION+1)
	if p.armor!=[3,1] or p.aether!=before.aether or p.supplies!=before.supplies or p.hp!=43.: fail("Free safe stow/equip");return
	# Only this recipient receives their private ownership.
	var packet:=A.packet(0,sim.players,3)
	var view:=A.read(packet,3)
	if view.mask!=0 or view.roster[2]!=1 or view.roster[3]!=0 or not A.read(PackedInt32Array([A.FEATURE,0,0,1,3,1]),3).is_empty(): fail("Bounded private ownership packet");return
	# Failed checkpoint cannot change visible gear or spend items.
	world.realm_transact=func(_id,_op):return {}
	p.hub_cd=0.
	sim.perform(p,A.FIRST_ACTION+2)
	if p.armor!=[3,1]: fail("Unacknowledged gear changed");return
	if not db.open(FILE) or db.resume(one.key).profile.armor!=[3,1] or db.resume(two.key).profile.armor!=[0,0] or db.resume(one.key).profile.advancement!=before.advancement: fail("Cold restore");return
	if A.valid([0,1]) or A.valid([3,3]) or A.valid([1.5,0]): fail("Invalid values");return
	if Bag.equipment(p,3046).any(func(item):return item.has("chest")): fail("Old realm catalog");return
	var items:=Bag.equipment(p,A.BUILD)
	if items[-1].status!="Owned" or items[-2].status!="Equipped": fail("Owned catalog");return
	world.close()
	world=null
	var g:Node3D=load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	for people in range(5):
		for style in range(4):
			var actor:Node3D=g.FactionArt.create(g,Vector3.ZERO,people,S.STYLES[style])
			var torso:=actor.get_node_or_null("Rig/Torso") as MeshInstance3D
			if torso==null: fail("Missing torso");return
			var colors:Array=[]
			for i in range(torso.mesh.get_surface_count()): colors.append(torso.get_surface_override_material(i))
			for item in [1,2,0]:
				A.equip(actor,item)
				var changed:=false
				for i in range(colors.size()):
					if torso.get_surface_override_material(i)!=colors[i]: changed=true
				if changed!=(item!=0) or torso.get_meta("chest_item")!=item: fail("Material reversion %d/%d/%d"%[people,style,item]);return
			actor.free()
	g.queue_free()
	await process_frame
	print("PASS: v12 -> v13 exact backup, atomic two-recipe craft, actual damage mitigation and outgoing damage, safe free swaps, no healing, checkpoint failure, private ownership, cold restoration, all 20 torso material variants and reversion")
	quit()
