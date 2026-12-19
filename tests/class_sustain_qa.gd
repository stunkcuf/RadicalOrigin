extends SceneTree
## Isolated authority QA for 0.30.41 class sustain and fair pursuit.
const Sim=preload("res://trial_sim.gd")
const Combat=preload("res://enemy_combat.gd")

func _initialize(): call_deferred("run")
func fail(message:String): push_error(message);quit(2)

func run():
	if not "--isolated-local-qa" in OS.get_cmdline_user_args() or not OS.get_environment("XDG_DATA_HOME").contains("sustain-test-"):
		fail("Isolated QA required");return
	var sim:=Sim.new()
	for style in range(4):
		if not sim.add_player(style+1,"Sustain "+str(style),style,style): fail("Add class");return
	sim.phase="wave"
	var expected:=[1.25,.85,.55,0.0]
	for style in range(4):
		var p:Dictionary=sim.players[style+1]
		p.hp=p.max_hp-50.0
		p.dodge=1.0
		var before:float=p.hp
		sim.perform(p,3)
		if style==3:
			if p.hp!=before+40.0 or p.invuln!=0.0 or p.heal!=10.0: fail("Cleric sustain");return
		else:
			if p.hp!=before or not is_equal_approx(p.invuln,expected[style]) or p.heal!=[8.0,7.0,6.0][style]: fail("Defensive sustain %d: hp %.2f/%.2f invuln %.2f/%.2f cooldown %.2f"%[style,p.hp,before,p.invuln,expected[style],p.heal]);return
			if style==2 and not is_equal_approx(p.dodge,.35): fail("Feint dodge recovery");return
		var cooldown:float=p.heal
		sim.perform(p,3)
		if p.heal!=cooldown: fail("Sustain cooldown");return
	# Heartwood progression and the existing charm still matter, but no longer
	# grant Warriors, Mages or Rogues free health.
	var warrior:Dictionary=sim.players[1]
	warrior.heal=0.0
	warrior.invuln=0.0
	warrior.heartwood=4
	warrior.relic=Sim.Gear.HEARTROOT
	var warrior_hp:float=warrior.hp
	sim.perform(warrior,3)
	if warrior.hp!=warrior_hp or not is_equal_approx(warrior.invuln,1.49): fail("Heartroot class scaling");return
	# Cleric group value remains separate from personal Restoring Light.
	var cleric:Dictionary=sim.players[4]
	cleric.power=0.0
	cleric.p=warrior.p+Vector3(0,0,2)
	cleric.hp=cleric.max_hp-50.0
	warrior.hp=warrior.max_hp-50.0
	sim.perform(cleric,2)
	if cleric.hp!=cleric.max_hp-12.0 or warrior.hp!=warrior.max_hp-12.0: fail("Cleric co-op healing");return
	# A locked warning remains truthful. Moving out before impact avoids it, then
	# the authority gives the creature a bounded visible pursuit step and one
	# quicker warned follow-up. No cast is retargeted after it begins.
	for p in sim.players.values(): p.hp=0.0
	warrior.hp=warrior.max_hp
	warrior.p=Vector3(0,0,6)
	sim.phase="wave"
	sim.wave=1
	var profile:=Combat.profile(3,1)
	var cast:=Combat.cast("howl",Vector3.ZERO,warrior.p)
	var foe:Dictionary={"id":91,"profile":profile,"p":Vector3.ZERO,"hp":100.0,"max_hp":100.0,"yaw":0.0,"cast":cast,"wind":Sim.TICK,"cd":cast.duration+cast.recover,"sequence":1}
	sim.foes={91:foe}
	warrior.p=Vector3(6,0,0)
	var hp_before:float=warrior.hp
	sim.step()
	if warrior.hp!=hp_before or not foe.cast.is_empty() or not foe.pressure or not is_equal_approx(foe.pursuit,Sim.PURSUIT_MISS): fail("Locked miss pressure");return
	var origin:Vector3=foe.p
	for i in range(5): sim.step()
	if foe.p.distance_to(origin)<1.0 or not foe.pressure: fail("Visible pursuit");return
	foe.pursuit=0.0
	foe.cd=0.0
	sim.step()
	if foe.cast.is_empty() or foe.cast.target!=warrior.p or foe.cast.duration>=float(Combat.ATTACKS.howl.wind) or foe.pressure: fail("Warned pressure follow-up");return
	# A deliberately timed class defense still blocks the authoritative hit.
	warrior.heal=0.0
	warrior.invuln=0.0
	sim.perform(warrior,3)
	var guarded:float=warrior.hp
	sim.hit_player(warrior,50.0)
	if warrior.hp!=guarded: fail("Guard timing");return
	print("PASS: four distinct class sustain actions, no non-healer free heal, Cleric co-op healing, Heartroot scaling, locked telegraph miss, bounded visible pursuit, warned faster follow-up and timed guard")
	quit()
