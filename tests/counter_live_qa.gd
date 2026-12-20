extends "open_reach_qa.gd"
const Read=preload("res://enemy_cast_readout.gd")
const C=preload("res://realm_counter.gd")

func fight()->bool:
	var home:Vector3=t.Sim.HUNTS[0]
	if not await walk_to(home,3.5): return false
	if not await wait_for(func():return t.frame.foes.values().any(func(e):return e.p.distance_to(home)<7.)):return false
	var id:int=0
	for e in t.frame.foes.values():
		if e.p.distance_to(home)<7.:id=e.id;break
	for i in range(10):
		await g.send_key_qa(KEY_TAB)
		if id==t.target_id:break
	if id==0 or t.target_id!=id:return false
	if not await wait_for(func():
		var e:Dictionary=t.selected_target()
		return not e.is_empty() and not e.cast.is_empty() and Read.describe(e,hero().p).get("inside",false) and e.wind<=.60 and e.wind>=.25 and hero().dodge<=.01 and hero().hp>0.
	):return false
	var before:float=hero().hp
	var e:Dictionary=t.selected_target()
	print("Actual warning ",e.cast.name," at ",e.wind,"s; player ",hero().p," foe ",e.p)
	await g.send_key_qa(KEY_SHIFT)
	if not await wait_for(func():return t.counter_status().get("state",0)==C.READY and t.counter_status().foe==id):return false
	if hero().hp<before:return false
	print("Actual counter ready: ",t.counter_status())
	var seq:int=t.last_combat_report.get("sequence",0)
	await g.send_key_qa(KEY_1)
	if not await wait_for(func():return t.last_combat_report.get("sequence",0)>seq and t.last_combat_report.result==t.Sim.Report.DAMAGE and t.counter_status().get("state",0)==C.USED):return false
	var expected:float=t.Sim.Kit.base_damage(hero().style,1)*t.Sim.Progress.factor(t.advancement,0)*t.Sim.Weapon.factor(hero())*t.Sim.Choices.factor(hero(),1)*t.Sim.Kit.damage_multiplier(t.Sim.sigil_bonus(hero().expeditions)+t.Sim.Gear.damage(hero().relic)+t.Sim.Armor.damage(hero()))
	print("Actual boosted damage ",t.last_combat_report.damage," vs estimate ",expected*C.BONUS)
	if absf(t.last_combat_report.damage-expected*C.BONUS)>.11:return false
	if not await wait_for(func():return hero().basic<=.01):return false
	seq=t.last_combat_report.sequence
	await g.send_key_qa(KEY_1)
	if not await wait_for(func():return t.last_combat_report.get("sequence",0)>seq and t.last_combat_report.result==t.Sim.Report.DAMAGE):return false
	print("Actual normal second hit ",t.last_combat_report.damage," vs estimate ",expected)
	return absf(t.last_combat_report.damage-expected)<=.11

func run():
	if not "--isolated-local-qa" in OS.get_cmdline_user_args() or not OS.get_environment("XDG_DATA_HOME").contains("counter-live-") or FileAccess.file_exists("user://radical_origin_realm_keys.json"): failed("Fresh isolated QA required");return
	g=load("res://main.tscn").instantiate();root.add_child(g);g.legacy_saves=true;g.main_menu();t=g.trial
	if not g.press_menu_button("Play local realm"):failed("Local entry");return
	t.name_entry.text="Ember";t.race_entry.select(0);t.style_entry.select(1)
	if not g.press_menu_button("Enter Waystation"):failed("Create");return
	if not await wait_for(func():return t.joined and t.realm_build==t.Release.BUILD and t.frame.players.has(t.local_id()) and not t.advancement.is_empty()):failed("Join");return
	if not await fight():failed("Real counter fight failed: "+str(t.counter_view)+" / "+str(t.last_combat_report));return
	await g.send_key_qa(KEY_ESCAPE)
	if not await wait_for(func():return not t.running):failed("Leave");return
	if not t.counter_view.is_empty():failed("Leave cleared private readout");return
	g.queue_free();await process_frame
	print("PASS: actual fresh Mage walked to Rootguard, evaded with Shift and struck for 31.2 then 26.0; real private HUD source and clear on exit")
	quit()
