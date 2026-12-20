extends SceneTree
const S=preload("res://trial_sim.gd")
const H=preload("res://trial_hud.gd")
const K=S.Kit
var sim:RefCounted
func _initialize(): call_deferred("run")
func fail(why:String): push_error(why);quit(2)
func foe(id:int,pos:Vector3,hp:=122.)->Dictionary:
	return {"id":id,"p":pos,"home":pos,"hp":hp,"max_hp":122.,"profile":S.Combat.profile(2,0),"yaw":0.,"wind":0.,"cast":{},"cd":90.,"sequence":0}
func strike(p:Dictionary,skill:int,id:int)->Dictionary:
	p.combat_receipts=[]
	sim.tick+=10
	sim.perform_reported(p,S.Target.encode(skill,id))
	return S.Report.read(p.combat_receipts.back()) if not p.combat_receipts.is_empty() else {}
func run():
	if not "--isolated-local-qa" in OS.get_cmdline_user_args() or not OS.get_environment("XDG_DATA_HOME").contains("combat-balance-"): fail("Isolation");return
	sim=S.new()
	sim.add_player(1,"Aster",0,0)
	sim.phase="wave";sim.wave=1
	var p:Dictionary=sim.players[1]
	p.p=Vector3.ZERO
	for style in range(4):
		for loadout in [0,1,2,3]:
			var geared:bool=loadout>0
			p.commissions=2 if loadout>=2 else 0
			p.clears=1 if loadout==3 else 0
			p.style=style
			p.basic=0.;p.power=0.
			p.expeditions=3 if geared else 0
			p.relic=2 if geared else 0
			p.advancement=[19000,7,7,5] if geared else [0,0,0,0]
			sim.foes={1:foe(1,Vector3(2,0,0))}
			var bonus:int=S.sigil_bonus(p.expeditions)+S.Gear.damage(p.relic)
			var basic:=K.estimate(style,1,bonus,S.Progress.factor(p.advancement,0)*S.Weapon.factor(p))
			var r:=strike(p,1,1)
			if r.get("result",-1)!=S.Report.DAMAGE or absf(r.damage-basic)>.051 or absf(p.basic-K.cd(style,1))>.001: fail("Basic preview / authority mismatch %s"%style);return
			var expected:=K.estimate(style,2,bonus,1.)
			r=strike(p,2,1)
			if r.get("result",-1)!=S.Report.DAMAGE or absf(r.damage-expected)>.051 or not sim.foes.has(1) or sim.foes[1].hp<=0.: fail("Signature mismatch or opening one-shot %s"%style);return
			if not is_equal_approx(p.power,K.cd(style,2)*S.Progress.factor(p.advancement,1)): fail("Cooldown mastery");return
			if not H.damage_help(p,p.advancement,1).contains(K.amount(basic)): fail("UI basic amount");return
			if not H.damage_help(p,p.advancement,1,3045).contains(K.amount(K.estimate(style,1,bonus,S.Progress.factor(p.advancement,0)))): fail("Old realm estimate");return
			if not H.damage_help(p,p.advancement,2).contains(K.amount(expected)): fail("UI signature amount");return
	p.expeditions=0;p.relic=0;p.advancement=[0,0,0,0];p.commissions=0;p.clears=0
	p.style=2;p.power=0.
	sim.foes={1:foe(1,Vector3(2,0,0),45.)}
	var report:=strike(p,2,1)
	if report.get("damage",-1)!=45. or report.kills!=1 or not H.damage_help(p,p.advancement,2).contains("62 below 40% HP"): fail("Rogue execute / capped receipt");return
	p.style=1;p.power=0.;p.p=Vector3(12,0,-12)
	sim.foes={1:foe(1,Vector3(12,0,-10)),2:foe(2,Vector3(10,0,-10)),3:foe(3,Vector3(12,0,-6))}
	report=strike(p,2,1)
	if report.get("damage",-1)!=104. or report.hits!=2 or sim.foes[1].hp!=70. or sim.foes[2].hp!=70. or sim.foes[3].hp!=122.: fail("Mage area cover and exact damage");return
	p.style=0;p.power=0.;p.p=Vector3(12,0,-11.8)
	sim.foes={1:foe(1,Vector3(12,0,-10)),2:foe(2,Vector3(10,0,-10)),3:foe(3,Vector3(12,0,-7))}
	report=strike(p,2,1)
	if report.get("damage",-1)!=84. or report.hits!=2 or sim.foes[3].hp!=122.: fail("Warrior area cover");return
	if K.base_damage(1,1)!=26. or K.base_damage(1,2)!=52.: fail("Mage tuning");return
	print("PASS: four classes fresh/mastered/Wayfarer/Resonant opening attacks survive, matching actual and displayed numbers, masteries, capped Rogue execute, Mage and Warrior splash cover, 26/52 Mage")
	quit()
