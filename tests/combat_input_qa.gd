extends SceneTree
## Isolated combat-control QA. Never opens a live server or creates an
## Awakening session. Reuses a copy of an already-viewed test hero.
var Flow
var Release
var checks:=0
var faults:=0
func _initialize():run.call_deferred()
func check(ok:bool,label:String)->bool:
	checks+=1
	if not ok:
		faults+=1
		push_error(label)
	return ok
func wait_for(call:Callable,seconds:=8.)->bool:
	var until:=Time.get_ticks_msec()+int(seconds*1000.)
	while Time.get_ticks_msec()<until:
		if call.call():return true
		await process_frame
	return false
func delay(seconds:float):
	await create_timer(seconds).timeout
func key(value:int,pressed:bool):
	var event:=InputEventKey.new()
	event.physical_keycode=value;event.keycode=value;event.pressed=pressed
	Input.parse_input_event(event)
func unit():
	var f=Flow.new()
	var a:="outpost:1:7"
	var b:="outpost:1:8"
	# Immediate press and explicit held repeats only after readiness and gap.
	check(f.press(1,KEY_1,a,0.,1000),"immediate tap")
	check(f.poll(1200,true,a,"",0.,0.,true)==0,"repeat rate limit")
	check(f.poll(1340,true,a,"",.05,0.,true)==0,"no repeat during cooldown")
	check(f.poll(1360,true,a,"",0.,0.,true)==1,"held repeat")
	check(f.poll(1361,true,a,"",0.,0.,true)==0,"no duplicate")
	f.release(KEY_1)
	check(f.poll(2000,true,a,"",0.,0.,false)==0,"release")
	# No implicit selection and no auto-attack on target change.
	check(f.press(1,KEY_SPACE,"",0.,2000),"ordinary untargeted tap")
	check(f.held_key==0 and f.poll(2500,true,a,"",0.,0.,true)==0,"never acquire new target")
	f.press(1,KEY_1,a,0.,3000)
	check(f.poll(3600,true,b,"",0.,0.,true)==0 and f.held_key==0,"target switch disarms")
	# Buffered tap is one deliberate action, not a repeating signature.
	for skill in [1,2,370272]:
		f.cancel()
		check(not f.press(skill,0,a,.18,4000),"buffer near cooldown")
		check(f.poll(4050,true,a,a,.10,.10,false)==0,"wait for accepted readiness")
		check(f.poll(4180,true,a,a,0.,0.,false)==skill,"one buffered tap")
		check(f.poll(4200,true,a,a,0.,0.,false)==0,"no buffered duplicate")
	f.cancel()
	check(f.press(2,0,a,.7,5000),"long cooldown retains immediate manual attempt")
	check(f.queued_skill==0,"no long cooldown buffer")
	f.press(2,0,a,.18,5100)
	check(f.poll(5601,true,a,a,0.,0.,false)==0,"expiry")
	f.press(2,0,a,.18,5500)
	check(f.poll(5600,true,a,b,0.,0.,false)==0,"target mismatch")
	f.press(1,KEY_1,a,.18,5700)
	check(f.poll(5800,false,a,a,0.,0.,true)==0 and f.held_key==0 and f.queued_skill==0,"menu, focus, stall, death or transition clear")
	f.press(1,KEY_1,a,0.,6000)
	f.press(2,0,a,.18,6300)
	check(f.poll(6380,true,a,a,0.,.1,true)==0,"explicit signature ahead of repeated strike")
	check(f.poll(6480,true,a,a,0.,0.,true)==2,"signature priority")
	check(f.poll(6481,true,a,"",0.,0.,true)==0,"gap after buffered signature")
	f.cancel()
	f.press(1,KEY_1,a,0.,7000)
	check(f.poll(7400,true,a,"",0.,0.,true,false)==0 and f.held_key!=0,"stale snapshot no send, hold remains intentional")
	check(f.poll(7500,true,a,"",0.,0.,true,true)==1,"fresh snapshot resumes held strike")
	f.cancel()
	check(f.press(1,0,a,0.,7000) and f.held_key==0,"mouse tap not hold")
func run():
	var args:=OS.get_cmdline_user_args()
	if "--mount-bridge" in args:
		if not check(OS.get_environment("XDG_DATA_HOME").contains("combat-flow-isolated"),"isolated bridge environment"):quit(3);return
		var bridge=load("res://release_bridge.gd").new()
		DirAccess.make_dir_recursive_absolute(bridge.CACHE)
		var dest:String=bridge.CACHE.path_join("3143-%s.pck"%bridge.FLOW_HASH)
		# Corrupt cache: install_flow must replace it with embedded exact bytes.
		var f:=FileAccess.open(dest,FileAccess.WRITE)
		f.store_string("bad cache")
		f.close()
		var flow:String=bridge.install_flow()
		if not check(not flow.is_empty() and bridge.check(flow,bridge.FLOW_HASH,bridge.FLOW_BYTES),"embedded update installed and digest verified"):quit(3);return
		check(bridge.install_flow()==flow,"verified warm cache")
		bridge.free()
		var base:String=args[args.find("--mount-bridge")+1]
		if not check(ProjectSettings.load_resource_pack(base,true) and ProjectSettings.load_resource_pack(flow,true),"mounted reconstructed 3142 then exact 3143 code payload"):quit(3);return
	Flow=load("res://combat_input.gd")
	Release=load("res://release_info.gd")
	if not check(Release.BUILD==3143,"client version"):quit(3);return
	unit()
	if "--combat-local" in OS.get_cmdline_user_args():
		if not OS.get_environment("XDG_DATA_HOME").contains("combat-flow-isolated") or not FileAccess.file_exists("user://radical_origin_realm_keys.json"):
			push_error("requires copied already-viewed isolated hero");quit(3);return
		await play()
	print("Combat Flow build ",Release.BUILD," ",checks-faults,"/",checks," checks")
	quit(2 if faults else 0)
func play():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	var title_labels:=root.find_children("*","Label",true,false)
	check(title_labels.any(func(label):return String(label.text).contains("Build 3143")),"real title identifies 3143")
	g.legacy_saves=true
	g.main_menu()
	var t=g.trial
	if not check(g.press_menu_button("Play local realm"),"local menu"):return
	if not check(g.press_menu_button("Continue local hero"),"existing isolated hero"):return
	if not check(await wait_for(func():return t.joined and t.player_art.has(t.local_id()),30.),"join existing hero"):return
	var id:int=t.local_id()
	var server=t.local_server
	if not check(is_instance_valid(server),"isolated authority"):return
	# Emulate the existing live authority's advertised build; its combat
	# simulation and wire protocol are unchanged from 3142.
	t.realm_build=3142
	var p:Dictionary=server.sim.players[id]
	var zone=server.sim.zones[0]
	p.p=t.Sim.HUNTS[0]+Vector3(0,0,8.)
	if not check(await wait_for(func():return not zone.foes.is_empty()),"hunt encounter"):return
	var e:Dictionary={}
	for foe in zone.foes.values():
		if foe.hp>0:
			e=foe;break
	if not check(not e.is_empty(),"living foe"):return
	# Controlled training target: increase HP so repeated hits can be
	# observed separately, and avoid fixture death interrupting controls.
	e.hp=1000.;e.max_hp=1000.
	p.p=e.p+Vector3(0,0,1.1)
	p.invuln=30.
	p.basic=0.;p.power=0.
	if not check(await wait_for(func():return t.frame.foes.has(e.id) and t.frame.players[id].p.distance_to(e.p)<3.),"target in reach"):return
	t.target_id=int(e.id)
	if not check(not t.combat_input_context(1).is_empty(),"valid selected target"):return
	var old:float=e.hp
	var serial:int=p.action_id
	key(KEY_1,true)
	if not check(await wait_for(func():return p.action_id>=serial+2,5.),"actual held basic causes repeated authoritative hits"):key(KEY_1,false);return
	key(KEY_1,false)
	check(e.hp<old,"real damage")
	print("Hold two accepted strikes: ",old," -> ",e.hp)
	await delay(.20)
	var released:int=p.action_id
	await delay(1.)
	check(p.action_id==released,"release does not repeat")
	# Put the authoritative cooldown within the final 240 ms. A real
	# keyboard press must be deferred until the snapshot says ready.
	# Keep the local authority in the short final window until a real
	# client snapshot arrives, then let its normal cooldown expire.
	var until:=Time.get_ticks_msec()+3000
	while Time.get_ticks_msec()<until and not (float(t.frame.players[id].power)>.001 and float(t.frame.players[id].power)<=.24 and t.last_snapshot_age<.1):
		p.power=.24
		await process_frame
	if not check(float(t.frame.players[id].power)>.001 and float(t.frame.players[id].power)<=.24,"acknowledged short cooldown"):return
	serial=p.action_id
	key(KEY_2,true);key(KEY_2,false)
	check(await wait_for(func():return t.combat_input.queued_skill==2,.4),"real key buffered")
	check(await wait_for(func():return p.action_id>serial,3.),"buffer fires on accepted cooldown")
	print("Buffered signature accepted at serial ",p.action_id)
	# Hold again and open inventory. Opening a modal must cancel before
	# key release, and closing it while the physical key is down must
	# never resume the hold.
	await delay(.8)
	key(KEY_SPACE,true)
	await delay(.25)
	key(KEY_I,true);key(KEY_I,false)
	check(await wait_for(func():return t.armory_open),"bag opened")
	check(t.combat_input.held_key==0 and t.combat_input.queued_skill==0,"bag clears held intents")
	await delay(.2)
	serial=p.action_id
	await delay(.8)
	check(p.action_id==serial,"no strikes in bag")
	key(KEY_I,true);key(KEY_I,false)
	await delay(.9)
	check(p.action_id==serial,"closing bag cannot resume hold")
	key(KEY_SPACE,false)
	# Target clear is also a hard cancel, even while key held.
	key(KEY_1,true)
	await delay(.15)
	key(KEY_X,true);key(KEY_X,false)
	check(await wait_for(func():return t.target_id==0 and t.combat_input.held_key==0,1.),"explicit clear")
	await delay(.2)
	serial=p.action_id
	await delay(.8)
	check(p.action_id==serial,"no implicit acquisition")
	key(KEY_1,false)
	t.leave("QA complete")
	await delay(.3)
	g.queue_free()
	await process_frame
