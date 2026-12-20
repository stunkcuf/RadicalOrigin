extends "open_reach_qa.gd"
const Read=preload("res://enemy_cast_readout.gd")
func click(box:Rect2):
	var bag=t.hud.bag
	var event:=InputEventMouseButton.new()
	event.button_index=MOUSE_BUTTON_LEFT
	event.position=t.hud.size*.5+(box.get_center()-bag.SIZE*.5)*bag.zoom(t.hud.size)
	event.pressed=true
	t.input_event(event)
	await create_timer(.20).timeout
func mark(label:String):
	var f:=FileAccess.open(OS.get_environment("RO_RELAY_FLAGS").path_join(label),FileAccess.WRITE)
	f.store_string("observed");f.close()
func marked(label:String)->bool:return FileAccess.file_exists(OS.get_environment("RO_RELAY_FLAGS").path_join(label))
func run():
	var args:=OS.get_cmdline_user_args()
	if args.size()!=4 or args[0]!="--isolated-local-qa" or not OS.get_environment("XDG_DATA_HOME").contains("resonance-tls-client-"):failed("Isolated TLS QA required");return
	var phase:=args[1];var name_:String=args[2];var build:=int(args[3]);var old:=name_=="Rook"
	g=load("res://main.tscn").instantiate();root.add_child(g);t=g.trial
	t.entry_path="user://test.server";t.hosted_origin="wss://localhost:24781"
	if not g.press_menu_button("Start Game") or not is_instance_valid(t.pass_field):failed("TLS entry");return
	t.pass_field.text=FileAccess.get_file_as_string("user://test.pass").strip_edges()
	if not g.press_menu_button("Sign in"):failed("Admission");return
	if not await wait_for(func():return not t.running and not t.selected_hero.is_empty()) or t.selected_hero.name!=name_:failed("Select hero");return
	if not g.press_menu_button("Enter Eldryth"):failed("Enter");return
	if not await wait_for(func():return t.joined and t.realm_build==build and t.supplies.size()==3 and hero().has("armor") and hero().has("weapon_choice") and t.player_art.has(t.local_id()) and hero().get("gear_set",-1)==4):failed("Profile");return
	await create_timer(.6).timeout
	var gear:Array=[3,2] if old else [2,2]
	var acquired:=old or phase not in ["prior","upgrade"]
	if hero().armor!=gear or hero().weapon_choice!=gear or hero().commissions!=2 or hero().aether!=(0 if acquired else 3) or hero().relic!=(2 if acquired else 0) or hero().relics!=(2 if acquired else 0) or t.advancement!=[300,2 if acquired else 1,0,0]:failed("Profile gear or mastery "+str([hero().armor,hero().weapon_choice,hero().aether,hero().relic,t.advancement]));return
	if t.supplies!=[0,int(old and phase=="forward"),0]:failed("Initial stock");return
	var supported:bool=not old and build>=3064
	if supported:
		if not await wait_for(func():return hero().get("resonance",-1)==(4 if acquired else 0)):failed("Acknowledged resonance");return
	else:
		if hero().has("resonance") or t.player_art[t.local_id()].get_node("Rig/Torso").has_node("ResonantClasp"):failed("Phantom old-client/authority resonance");return
	if phase=="upgrade":
		if not old:
			await g.send_key_qa(KEY_K)
			if not t.armory_open or not t.skill_view:failed("Actual skills menu");return
			await g.send_key_qa(KEY_1)
			if not await wait_for(func():return t.advancement==[300,2,0,0]):failed("Actual mastery training");return
			await g.send_key_qa(KEY_ESCAPE)
			if not await walk_to(t.Sim.WORKSHOP,1.7) or not await wait_for(func():return t.can_use_armory() and t.can_swap_relics()):failed("Approach forge");return
			await g.send_key_qa(KEY_I)
			var bag=t.hud.bag
			await click(bag.SET_TAB)
			await click(bag.set_rect(4))
			if bag.category!=4 or bag.set_choice!=4 or bag.resonance_need(hero(),4)!=[3,0] or not bag.resonance_status(hero(),4,t.advancement).contains("Forge"):failed("Actual resonance planner");return
			await click(bag.RESONANCE_RELIC)
			if not await wait_for(func():return hero().aether==0 and hero().relic==2 and hero().relics==2 and hero().get("resonance",0)==4):failed("Actual relic forge + resonance");return
			if not await wait_for(func():return bag.model.get_node("Rig/Torso").has_node("ResonantClasp") and t.player_art[t.local_id()].get_node("Rig/Torso").has_node("ResonantClasp")):failed("Actual equipped resonance clasp");return
			if bag.resonance_need(hero(),4)!=[0,0] or bag.resonance_status(hero(),4,t.advancement)!="Resonance active":failed("Actual active status");return
			await g.send_key_qa(KEY_ESCAPE)
			if not await walk_to(Vector3.ZERO,1.5):failed("Return plaza");return
		mark(name_+"-plaza")
		if not await wait_for(func():return marked("Rook-plaza") and marked("Aster-plaza") and t.frame.players.size()==2):failed("Both in plaza");return
		if supported:
			for id in t.frame.players:
				if id!=t.local_id() and t.frame.players[id].get("resonance",-1)!=0:failed("Old peer improperly resonant");return
		var home:Vector3=t.Sim.HUNTS[0]
		if not await walk_to(home+Vector3(1.1 if old else 2.5,0,0),1.5):failed("Approach real hunt");return
		mark(name_+"-ready")
		if not await wait_for(func():return marked("Rook-ready") and marked("Aster-ready") and t.frame.players.size()>=2):failed("Both at hunt");return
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
		if not await wait_for(func():return t.counter_status().get("state",0)==1 and t.counter_status().foe==id):failed("Counter opening");return
		if hero().hp<before:failed("Dodge protection");return
		var normal:float=t.Sim.Kit.base_damage(hero().style,1)*t.Sim.Progress.factor(t.advancement,0)*t.Sim.Weapon.factor(hero())*t.Sim.Choices.factor(hero(),1)*t.Sim.Kit.damage_multiplier(t.Sim.sigil_bonus(hero().expeditions)+t.Sim.Gear.damage(hero().relic)+t.Sim.Armor.damage(hero()))
		var seq:int=t.last_combat_report.get("sequence",0)
		await g.send_key_qa(KEY_1)
		if not await wait_for(func():return t.last_combat_report.get("sequence",0)>seq and t.last_combat_report.result==t.Sim.Report.DAMAGE):failed("Actual basic");return
		var expected:float=normal*(1.30 if supported else 1.20)
		if absf(expected-t.last_combat_report.damage)>.11:failed("Incorrect counter delta "+str(t.last_combat_report.damage)+" vs "+str(expected));return
		if not await wait_for(func():return t.counter_status().get("state",0)==2):failed("Counter spent");return
		print("PASS: ",name_," real Shift through ",sequence,", actual counter damage ",t.last_combat_report.damage," vs normal ",normal," and expected ",expected," client ",t.Release.BUILD)
		mark(name_+"-done")
		if not await wait_for(func():return marked("Rook-done") and marked("Aster-done")):failed("Both performed counter");return
	elif phase=="recovery" and old:
		if not await walk_to(t.Sim.Herbs.point(Vector2i(-1,0)),1.6):failed("Recovery gathering");return
		await g.send_key_qa(KEY_E)
		if not await wait_for(func():return t.supplies==[0,1,0]):failed("Recovery material");return
	elif supported:
		await g.send_key_qa(KEY_I)
		var bag=t.hud.bag
		await click(bag.SET_TAB)
		if bag.set_choice!=4 or bag.resonance_status(hero(),4,t.advancement)!="Resonance active" or not await wait_for(func():return bag.model.get_node("Rig/Torso").has_node("ResonantClasp")):failed("Cold/forward resonance");return
		await g.send_key_qa(KEY_ESCAPE)
	print("PASS: ",phase," realm ",build,", same ",name_," counters and gear")
	await g.send_key_qa(KEY_ESCAPE)
	if not await wait_for(func():return not t.running):failed("Exit");return
	g.queue_free();await process_frame;quit()
