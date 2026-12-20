extends SceneTree
const S=preload("res://trial_sim.gd")
const C=S.Choices
const Store=preload("res://realm_store.gd")
const Bag=preload("res://realm_inventory.gd")
const HUD=preload("res://trial_hud.gd")
const Frontier=preload("res://realm_frontier_sim.gd")
const Reservoir=preload("res://realm_reservoir_sim.gd")
var errors:=0
func _initialize(): run.call_deferred()
func check(ok:bool,message:String):
	if not ok: errors+=1;push_error(message)
func close(a:float,b:float)->bool: return absf(a-b)<.06
func run():
	if not "--isolated-local-qa" in OS.get_cmdline_user_args() or not OS.get_environment("XDG_DATA_HOME").contains("weapon-choice-"): quit(3);return
	var store:=Store.new()
	var file:="user://weapon-choice.json"
	check(store.open(file),"new ledger")
	var first:=store.create("Duelist QA",2,0)
	var second:=store.create("Other QA",4,1)
	var id:String=first.hash
	var other:String=second.hash
	for i in range(10): store.transact(id,"hunt")
	for i in range(8): store.transact(id,"gather_sunresin")
	store.transact(id,"armor_1")
	check(store.disk_version==13,"pre-existing chest ledger")
	var sim:=S.new()
	sim.realm=true;sim.managed=true;sim.phase="outpost"
	sim.add_player(1,"Duelist QA",2,0);sim.add_player(2,"Other QA",4,1)
	var p:Dictionary=sim.players[1]
	sim.apply_profile(p,store.profiles[id])
	sim.realm_transact=func(peer:int,op:String):return store.transact(id if peer==1 else other,op)
	p.p=S.WORKSHOP;p.hp=35.;p.travel_lock=0.
	check(not sim.can_change_weapon(p,1),"starter cannot forge weapon choice")
	for i in range(2):
		for op in ["accept","harvest","harvest","harvest","craft","deliver"]: check(not store.transact(id,op).is_empty(),"complete commission")
	sim.apply_profile(p,store.profiles[id]);p.hp=35.
	check(S.Weapon.tier(p)==1,"Wayfarer earned")
	var prior:Dictionary=store.profiles[id].duplicate(true)
	var before:=FileAccess.get_file_as_bytes(file)
	p.p=Vector3.ZERO
	check(not sim.can_change_weapon(p,1),"cannot craft remotely")
	p.p=S.WORKSHOP;p.recall_combat=3.
	check(not sim.can_change_weapon(p,1),"combat lock")
	p.recall_combat=0.;sim.foes={1:{"hp":10.,"p":p.p+Vector3(2,0,0)}}
	check(not sim.can_change_weapon(p,1),"near enemy lock")
	sim.foes.clear()
	store.path=file+"/not-a-directory"
	sim.fit_weapon(p,1)
	check(p.weapon_choice==[0,0] and p.aether==prior.aether and p.supplies==prior.supplies and p.hp==35. and FileAccess.get_file_as_bytes(file)==before,"disk failure no change or spend")
	store.path=file;p.hub_cd=0.
	check(sim.action(1,1,C.FIRST_ACTION+1),"bounded forge action")
	sim.perform(p,p.queued.pop_front())
	check(p.weapon_choice==[1,1] and p.aether==prior.aether-3 and p.supplies[1]==prior.supplies[1]-2 and p.hp==35. and store.disk_version==14,"real craft and schema 14")
	p.hub_cd=0.;sim.fit_weapon(p,2)
	check(p.weapon_choice==[3,2] and p.aether==prior.aether-6 and p.supplies[1]==prior.supplies[1]-4 and p.hp==35. and p.armor==prior.armor,"second craft independent of armor")
	p.p=Vector3.ZERO;p.hub_cd=0.
	p.basic=.3;p.power=2.5
	sim.fit_weapon(p,0)
	check(p.weapon_choice==[3,0] and p.hp==35. and p.basic==.3 and p.power==2.5,"balanced swap preserves health and cooldowns")
	p.hub_cd=0.;sim.fit_weapon(p,1)
	check(p.weapon_choice==[3,1] and p.aether==prior.aether-6 and p.supplies[1]==prior.supplies[1]-4,"free owned remote swap")
	check(not sim.action(1,2,C.FIRST_ACTION+1),"duplicate selection rejected")
	check(not sim.action(1,3,C.FIRST_ACTION+3),"unknown action rejected")
	check(store.profiles[other].weapon_choice==[0,0] and store.profiles[other].aether==0,"independent identities")
	var cold:=Store.new();check(cold.open(file),"cold open")
	check(cold.resume(first.key).profile==store.profiles[id],"exact profile cold")
	var corrupt:=cold.profiles.duplicate(true);corrupt[id].weapon_choice=[1,1]
	check(not cold.persist(corrupt),"reject ownership decrease")
	check(not C.valid([0,1]) and not C.valid([4,0]) and not C.valid([1.5,0]),"invalid selection")
	sim.players[2].weapon_choice=[2,2]
	var packet:=C.packet(0,sim.players,1)
	var data:=C.read(packet,1)
	check(data.mask==3 and data.roster=={1:1,2:2},"private ownership and public equipped choice")
	var bad:=packet.duplicate();bad[2]=2
	check(C.read(bad,1).is_empty() and C.read(packet,3).is_empty(),"reject forged mask/unknown recipient")
	bad=packet.duplicate();bad[6]=1;check(C.read(bad,1).is_empty(),"duplicate roster")
	sim.phase="wave";sim.wave=1
	var frontier:=Frontier.new();frontier.receive_player(p.duplicate(true));frontier.frontier_state=S.Frontier.SURGE
	var reservoir:=Reservoir.new();reservoir.receive_player(p.duplicate(true));reservoir.reservoir_state=S.Reservoir.PUMPS
	for arena in [sim,frontier,reservoir]:
		var actor:Dictionary=arena.players[1]
		actor.p=Vector3.ZERO;actor.travel_lock=0.;actor.hp=80.;actor.armor=[3,2];actor.expeditions=1;actor.relic=2;actor.advancement=[130,1,0,0];actor.commissions=2;actor.clears=1
		for style in range(4):
			actor.style=style
			for item in [0,1,2]:
				actor.weapon_choice=[3,item]
				for skill in [1,2]:
					actor.basic=0.;actor.power=0.;actor.hp=30.
					var e:Dictionary={"id":1,"p":Vector3(1.5,0,0),"home":Vector3(1.5,0,0),"hp":500.,"max_hp":500.,"profile":S.Combat.profile(2,0),"yaw":0.,"wind":0.,"cast":{},"cd":90.,"sequence":0}
					arena.foes={1:e}
					var base:float=S.Kit.base_damage(style,skill)
					var multiplier:float=(1.12*S.Progress.factor(actor.advancement,0)*C.BASIC[item]) if skill==1 else C.SIGNATURE[item]
					var loss:float=base*multiplier*S.Kit.damage_multiplier(S.sigil_bonus(1)+S.Gear.damage(2)+8)
					arena.perform(actor,skill)
					check(close(500.-e.hp,loss),"actual %s style %d choice %d skill %d expected %.2f got %.2f"%[arena.phase,style,item,skill,loss,500.-e.hp])
					check(HUD.damage_help(actor,actor.advancement,skill,3051).begins_with(S.Kit.amount(loss)),"HUD matches actual nominal")
					if style==3 and skill==2: check(actor.hp==minf(actor.max_hp,30.+S.Kit.SANCTUARY_HEAL),"unchanged cleric healing")
	var g:Node3D=load("res://main.tscn").instantiate()
	root.add_child(g);await process_frame
	for people in range(5):
		for style in range(4):
			var actor:Node3D=g.FactionArt.create(g,Vector3.ZERO,people,S.STYLES[style])
			var handle:=actor.get_node(S.Weapon.PATH)
			var signatures:Array=[]
			for item in [0,1,2,0]:
				S.Weapon.equip(actor,2,item)
				var colors:Array=[]
				for node in handle.find_children("*","MeshInstance3D",true,false):
					for i in range(node.mesh.get_surface_count()):
						var m:Material=node.get_surface_override_material(i)
						if m is StandardMaterial3D: colors.append(m.albedo_color)
				signatures.append(colors)
				check(handle.get_meta("weapon_choice")==item,"actual mesh choice applied")
			check(signatures[0]!=signatures[1] and signatures[1]!=signatures[2] and signatures[0]==signatures[3],"distinct twenty mesh palette variants and restore")
			actor.free()
	g.queue_free();await process_frame
	p.atlas=S.Atlas.COMPLETE
	var items:=Bag.equipment(p,3051)
	check(items.size()==10 and items.any(func(it):return it.id=="armor2") and items.any(func(it):return it.id=="weapon2"),"entire full catalog")
	for i in range(items.size()): check(Rect2(Vector2.ZERO,Bag.SIZE).encloses(Bag.tile(i,3)),"equipment tile within panel")
	check(not Bag.equipment(p,3049).any(func(it):return it.has("choice")),"older realm hides weapon choice")
	print("WEAPON CHOICE QA: %d failures; durable v14 purchase and swaps, no spend or cooldown/health exploit, two identities, packet, 72 actual combat comparisons, 20 mesh palettes, catalog bounds."%errors)
	quit(2 if errors else 0)
