extends "open_reach_qa.gd"
const Read=preload("res://enemy_cast_readout.gd")
func mark(label:String):
	var f:=FileAccess.open(OS.get_environment("RO_RELAY_FLAGS").path_join(label),FileAccess.WRITE)
	f.store_string("observed");f.close()
func marked(label:String)->bool:return FileAccess.file_exists(OS.get_environment("RO_RELAY_FLAGS").path_join(label))
func run():
	var args:=OS.get_cmdline_user_args()
	if args.size()!=4 or args[0]!="--isolated-local-qa" or not OS.get_environment("XDG_DATA_HOME").contains("counter-tls-client-"):failed("Isolated TLS QA required");return
	var phase:=args[1];var name_:String=args[2];var build:=int(args[3]);var old:=name_=="Rook"
	g=load("res://main.tscn").instantiate();root.add_child(g);t=g.trial
	t.entry_path="user://test.server";t.hosted_origin="wss://localhost:24781"
	if not g.press_menu_button("Start Game") or not is_instance_valid(t.pass_field):failed("TLS entry");return
	t.pass_field.text=FileAccess.get_file_as_string("user://test.pass").strip_edges()
	if not g.press_menu_button("Sign in"):failed("Admission");return
	if not await wait_for(func():return not t.running and not t.selected_hero.is_empty()) or t.selected_hero.name!=name_:failed("Select hero");return
	if not g.press_menu_button("Enter Eldryth"):failed("Enter");return
	if not await wait_for(func():return t.joined and t.realm_build==build and t.supplies.size()==3 and hero().has("armor") and hero().has("weapon_choice") and t.player_art.has(t.local_id())):failed("Profile");return
	await create_timer(1.1).timeout
	var gear:Array=[3,1] if old else [2,2]
	if hero().armor!=gear or hero().weapon_choice!=gear or hero().expeditions!=1 or hero().heartwood!=int(not old) or hero().commissions!=2 or hero().aether!=0:failed("Gear or progression");return
	if t.supplies!=[0,int(old and phase=="forward"),0]:failed("Initial stock");return
	var modern:bool=t.Release.BUILD>=3059
	if modern and not t.counter_status().is_empty():failed("A transient counter carried through login");return
	if phase=="upgrade" or (phase=="prior" and modern):
		var home:Vector3=t.Sim.HUNTS[0]
		# Two real clients approach the same encounter. The legacy player
		# stands on the same side, keeps combat actions strictly limited.
		var at:=home+Vector3(1.1 if old else 2.5,0,0)
		if not await walk_to(at,1.5):failed("Approach real hunt");return
		if phase=="upgrade":
			mark(name_+"-ready")
			if not await wait_for(func():return marked("Rook-ready") and marked("Aster-ready") and t.frame.players.size()>=2):failed("Both at same hunt");return
		var id:int=0
		for e in t.frame.foes.values():
			if e.p.distance_to(home)<7.:id=e.id;break
		for i in range(10):
			await g.send_key_qa(KEY_TAB)
			if id==t.target_id:break
		if id==0 or t.target_id!=id:failed("Actual target");return
		if not await wait_for(func():
			var e:Dictionary=t.selected_target()
			return not e.is_empty() and not e.cast.is_empty() and Read.describe(e,hero().p).get("inside",false) and e.wind>=.25 and e.wind<=.66 and hero().dodge<=.01 and hero().hp>0.
		):failed("Actual incoming warning "+str(hero().p));return
		var before:float=hero().hp
		var sequence:int=t.selected_target().sequence
		await g.send_key_qa(KEY_SHIFT)
		if not await wait_for(func():return hero().action==4 and hero().invuln>.25):failed("Actual Shift");return
		if modern and build>=3059:
			if not await wait_for(func():return t.counter_status().get("state",0)==1 and t.counter_status().foe==id):failed("Current actual counter");return
		else:
			if not await wait_for(func():return t.selected_target().get("cast",{}).is_empty() or t.selected_target().get("sequence",0)>sequence):failed("Older cast resolution");return
			if modern and not t.counter_status().is_empty():failed("Old authority phantom counter");return
		if hero().hp<before:failed("Dodge protection");return
		var normal:float=t.Sim.Kit.base_damage(hero().style,1)*t.Sim.Progress.factor(t.advancement,0)*t.Sim.Weapon.factor(hero())*t.Sim.Choices.factor(hero(),1)*t.Sim.Kit.damage_multiplier(t.Sim.sigil_bonus(hero().expeditions)+t.Sim.Gear.damage(hero().relic)+t.Sim.Armor.damage(hero()))
		var seq:int=t.last_combat_report.get("sequence",0)
		await g.send_key_qa(KEY_1)
		if not await wait_for(func():return t.last_combat_report.get("sequence",0)>seq and t.last_combat_report.result==t.Sim.Report.DAMAGE):failed("Actual basic");return
		var expected:float=normal*(1.20 if modern and build>=3059 else 1.)
		if absf(expected-t.last_combat_report.damage)>.11:failed("Wrong actual HP delta "+str(t.last_combat_report.damage)+" vs "+str(expected));return
		if modern and build>=3059 and not await wait_for(func():return t.counter_status().get("state",0)==2):failed("Counter spent");return
		print("PASS: ",name_," real Shift through ",sequence,", real basic damage ",t.last_combat_report.damage," vs normal ",normal," on client ",t.Release.BUILD," authority ",build)
		if phase=="upgrade":
			mark(name_+"-done")
			if not await wait_for(func():return marked("Rook-done") and marked("Aster-done")):failed("Both hit");return
	elif phase=="recovery" and old:
		if not await walk_to(t.Sim.Herbs.point(Vector2i(-1,0)),1.6):failed("Recovery gathering");return
		await g.send_key_qa(KEY_E)
		if not await wait_for(func():return t.supplies==[0,1,0]):failed("Recovery material");return
	print("PASS: ",phase," realm ",build,", same ",name_," counters and gear")
	await g.send_key_qa(KEY_ESCAPE)
	if not await wait_for(func():return not t.running):failed("Exit");return
	g.queue_free();await process_frame;quit()
