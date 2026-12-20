extends SceneTree
## Disposable real realm/store: direct damage, actual healing, story guardian flags,
## anti-leech cases, then persistent rewards checked after reopening the ledger.
const S=preload("res://trial_sim.gd")
const Store=preload("res://realm_store.gd")
const World=preload("res://realm_world.gd")
const FILE="user://story-support-fixture.json"
var realm:RefCounted
func _initialize(): call_deferred("run")
func fail(why:String):
	push_error(why)
	if realm: realm.close()
	quit(2)
func run():
	if not "--isolated-local-qa" in OS.get_cmdline_user_args() or FileAccess.file_exists(FILE): fail("Fresh isolated data required");return
	var db:=Store.new()
	if not db.open(FILE): fail("Store");return
	realm=World.new()
	var ids:Dictionary={}
	for i in range(4):
		var name_:String=["Rook","Cedar","Briar","Aster"][i]
		var style:=0 if i==0 else 3
		var record:=db.create(name_,i,style)
		ids[i+2]=record.hash
		if not realm.add_player(i+2,name_,i,style): fail("Join");return
	realm.realm_transact=func(id,op):return db.transact(ids[id],op)
	var sim:RefCounted=realm.zones[0]
	var home:Vector3=S.Story.home(0,0)
	var initial:int=(S.Story.complete(0)|S.Story.TALK)&~8
	for hero in realm.players.values():
		for bit in [1,2,4,16,32,64,S.Story.TALK]:
			if db.transact(ids[hero.id],"story_0_%d"%bit).is_empty(): fail("Seed prerequisites");return
		realm.apply_profile(hero,db.profiles[ids[hero.id]])
		if hero.story[0]!=initial: fail("Prerequisites");return
	var tank:Dictionary=realm.players[2]
	var healer:Dictionary=realm.players[3]
	var other:Dictionary=realm.players[4]
	var spectator:Dictionary=realm.players[5]
	for hero in realm.players.values(): hero.p=home+Vector3(0,0,6)
	tank.p=home+Vector3(0,0,2)
	sim.update_hunts()
	var e:Dictionary={}
	for foe in sim.foes.values():
		if foe.get("chapter",-1)==0 and foe.site==0: e=foe;break
	if e.is_empty(): fail("Natural story guardian");return
	sim.perform(tank,1)
	if not e.contributors.get(2,false): fail("Actual basic hit");return
	# A full-health cast or an arbitrary wound does not earn credit.
	healer.power=0.;sim.perform(healer,S.Kit.ALTERNATE)
	tank.hp-=10.
	healer.power=0.;sim.perform(healer,S.Kit.ALTERNATE)
	if e.contributors.has(3): fail("Unrelated health loss credited");return
	# Old wound; self-healing; invulnerable attack; pure spectator hit.
	sim.hit_player_from_foe(tank,18.,e);sim.tick+=S.HUNT_SUPPORT_TICKS+1
	healer.power=0.;sim.perform(healer,S.Kit.ALTERNATE)
	if e.contributors.has(3): fail("Expired wound credited");return
	sim.hit_player_from_foe(other,18.,e)
	healer.power=0.;sim.perform(healer,S.Kit.ALTERNATE)
	if e.contributors.has(3): fail("Healing non-attacker credited");return
	tank.invuln=1.;sim.hit_player_from_foe(tank,18.,e);tank.invuln=0.
	healer.power=0.;sim.perform(healer,S.Kit.ALTERNATE)
	if e.contributors.has(3): fail("Guarded damage credited");return
	sim.hit_player_from_foe(tank,18.,e);sim.heal_player(tank,10.,tank)
	healer.power=0.;sim.perform(healer,S.Kit.ALTERNATE)
	if e.contributors.has(3): fail("Already consumed wound credited");return
	# A healer outside the leash or a fully reset encounter never qualifies.
	sim.hit_player_from_foe(tank,18.,e)
	healer.p=home+Vector3(0,0,S.WILD_LEASH+1.)
	tank.p=home+Vector3(0,0,S.WILD_LEASH-3.)
	healer.power=0.;sim.perform(healer,S.Kit.ALTERNATE)
	if e.contributors.has(3): fail("Outside territory credited");return
	tank.p=home+Vector3(0,0,2)
	healer.p=home+Vector3(0,0,6)
	sim.hit_player_from_foe(tank,18.,e)
	e.reset_tick=sim.tick
	healer.power=0.;sim.perform(healer,S.Kit.ALTERNATE)
	if e.contributors.has(3): fail("Previous fight wound credited");return
	sim.tick+=1
	# Finish a real root-crush cast through the regular authoritative step.
	e.p=home;e.cast=S.Combat.cast("root",home,tank.p);e.wind=.01;e.cd=3.
	healer.p=home+Vector3(0,0,6)
	var before:float=tank.hp
	sim.step()
	if tank.hp>=before or not tank.has("hunt_wound"): fail("Root crush did not land");return
	healer.power=0.;sim.perform_reported(healer,S.Kit.ALTERNATE)
	if not e.contributors.has(3) or e.contributors[3]!=false or e.contributors.has(4) or e.contributors.has(5): fail("Pure support contribution");return
	if healer.recall_combat<=0. or healer.power<=0. or tank.hp<=before-20.: fail("Healing and combat lock");return
	# No reward for a healer healing an assisting healer, no duplicate credit.
	sim.hit_player_from_foe(healer,14.,e)
	other.power=0.;sim.perform(other,S.Kit.ALTERNATE)
	if e.contributors.has(4): fail("Support chain");return
	sim.hit_player_from_foe(tank,18.,e)
	healer.power=0.;sim.perform(healer,S.Kit.ALTERNATE)
	if e.contributors.size()!=2: fail("Repeated heal");return
	# Finish with genuine class attacks rather than injecting a kill.
	for i in range(12):
		if not sim.foes.has(e.id): break
		tank.basic=0.;tank.power=0.
		sim.perform(tank,1)
		if sim.foes.has(e.id): sim.perform(tank,2)
	if sim.foes.has(e.id): fail("Failed hunt");return
	if tank.story[0]!=(initial|8) or healer.story[0]!=(initial|8) or other.story[0]!=initial or spectator.story[0]!=initial: fail("Personal guardian flags");return
	for p in [tank,healer,other,spectator]:
		if p.aether!=0 or p.advancement[0]!=0 or sim.personal_loot.has(p.id): fail("No generic hunt payout for story");return
		p.p=S.Story.Land.SITES[0]+S.Story.GUIDE
	for p in [tank,healer]:
		if not realm.action(p.id,1,5): fail("Guide action");return
		realm.step()
		if p.aether!=2 or p.advancement[0]!=75 or not (p.story[0]&S.Story.CLAIM): fail("Personal guide claim");return
		realm.action(p.id,2,5)
		realm.step()
		if p.aether!=2 or p.advancement[0]!=75: fail("Duplicate claim");return
	for p in [other,spectator]:
		realm.action(p.id,1,5)
		realm.step()
		if p.aether!=0 or p.advancement[0]!=0 or p.story[0]!=initial: fail("Spectator claim");return
	var reopened:=Store.new()
	if not reopened.open(FILE): fail("Reopen");return
	for p in [tank,healer,other,spectator]:
		var saved:Dictionary=reopened.profiles[ids[p.id]]
		if saved.aether!=p.aether or saved.advancement!=p.advancement or saved.story!=p.story or saved.supplies!=p.supplies or saved.name!=p.name or saved.has("hunt_wound"): fail("Persistent exact reward/identity");return
	print("PASS: actual guardian damage and damage-free Radiant Pulse, personal guardian flags and guide claims; no repeat/overheal/stale/guard/self/spectator/chained credit, no hunt payout; exact cold ledger")
	realm.close();quit()
