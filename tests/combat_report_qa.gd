extends SceneTree
const Sim=preload("res://trial_sim.gd")
const R=Sim.Report
const H=preload("res://trial_hud.gd")
var sim:RefCounted
func _initialize(): call_deferred("run")
func fail(why:String): push_error(why);quit(2)
func fixture(id:int,pos:Vector3,hp:float)->Dictionary:
	return {"id":id,"p":pos,"home":pos,"hp":hp,"max_hp":100.,"profile":Sim.Combat.profile(2,0),"yaw":0.,"wind":0.,"cast":{},"cd":90.,"sequence":0}
func attempt(p:Dictionary,code:int)->Dictionary:
	p.combat_receipts=[]
	sim.tick+=10
	sim.perform_reported(p,code)
	return R.read(p.combat_receipts.back()) if not p.combat_receipts.is_empty() else {}
func run():
	if not "--isolated-local-qa" in OS.get_cmdline_user_args() or not OS.get_environment("XDG_DATA_HOME").contains("report-test-"): fail("Isolation");return
	sim=Sim.new()
	sim.add_player(1,"Aster",0,0)
	sim.add_player(2,"Briar",0,0)
	sim.phase="wave";sim.wave=1
	var p:Dictionary=sim.players[1]
	p.p=Vector3.ZERO
	sim.foes[1]=fixture(1,Vector3(12,0,0),100.)
	var r:=attempt(p,Sim.Target.encode(1,1))
	if r.get("result",-1)!=R.RANGE or r.damage!=0 or p.basic!=0: fail("Range");return
	sim.foes[1].p=Vector3(2,0,0)
	r=attempt(p,Sim.Target.encode(1,1))
	if r.get("result",-1)!=R.DAMAGE or r.damage!=28. or r.hits!=1 or r.kills!=0 or sim.foes[1].hp!=72. or not sim.players[2].get("combat_receipts",[]).is_empty(): fail("Private real damage");return
	r=attempt(p,Sim.Target.encode(1,1))
	if r.get("result",-1)!=R.COOLDOWN or sim.foes[1].hp!=72.: fail("Cooldown");return
	p.combat_receipts=[]
	sim.perform_reported(p,Sim.Target.encode(1,1))
	if not p.combat_receipts.is_empty(): fail("Repeated refusal throttle");return
	p.basic=0.;sim.foes[1].hp=7.4
	r=attempt(p,Sim.Target.encode(1,1))
	if r.get("result",-1)!=R.DAMAGE or not is_equal_approx(r.damage,7.4) or r.kills!=1 or sim.foes.has(1): fail("Exact capped lethal damage");return
	p.basic=0.
	r=attempt(p,Sim.Target.encode(1,1))
	if r.get("result",-1)!=R.NO_TARGET: fail("Missing target");return
	p.p=Vector3(12,0,-11);p.style=1
	sim.foes[1]=fixture(1,Vector3(12,0,-5),100.)
	r=attempt(p,Sim.Target.encode(1,1))
	if r.get("result",-1)!=R.COVER or sim.foes[1].hp!=100. or p.basic!=0.: fail("Cover");return
	p.p=Vector3.ZERO;p.style=0;p.power=0.
	sim.foes={1:fixture(1,Vector3(2,0,0),25.),2:fixture(2,Vector3(3,0,0),100.)}
	r=attempt(p,Sim.Target.encode(2,1))
	if r.get("result",-1)!=R.DAMAGE or r.damage!=67. or r.hits!=2 or r.kills!=1 or sim.foes[2].hp!=58.: fail("AOE exact damage and kills");return
	p.style=3;p.power=0.;sim.foes.clear()
	r=attempt(p,2)
	if r.get("result",-1)!=R.CAST or r.damage!=0.: fail("Cleric support not fake damage");return
	sim.phase="outpost";p.p=Vector3.ZERO;p.basic=0.
	r=attempt(p,1)
	if r.get("result",-1)!=R.SAFE: fail("Waystation protection");return
	p.hp=0.
	r=attempt(p,1)
	if r.get("result",-1)!=R.DOWNED: fail("Downed");return
	var packet:=R.packet(0,4,1,R.DAMAGE,23.5,2,1)
	if R.read(packet).damage!=23.5 or not R.read(PackedInt32Array([R.FEATURE,0,4,1,R.DAMAGE,0,1,1])).is_empty(): fail("Codec");return
	for i in range(packet.size()):
		var invalid:=packet.duplicate();invalid[i]=-1
		if not R.read(invalid).is_empty(): fail("Malformed "+str(i));return
	if not R.read(PackedInt32Array([R.FEATURE,0,1,1,R.SAFE,10,1,0])).is_empty(): fail("False damage in rejection");return
	if H.reach_label(4.,3.4,true,0.)!="0.6m needed" or H.reach_label(4.,4.8,true,0.)!="In reach" or H.reach_label(1.,3.4,false,0.)!="Cover" or H.reach_label(1.,3.4,true,2.)!="2.0s": fail("Dual range/cooldown hints");return
	if sim.snapshot().players[1].has("combat_receipts"): fail("Private not snapshot");return
	print("PASS: actual capped damage, lethal and aggregate AOE, protected camp, downed, cover/range/cooldown/no-target, no fabricated Cleric damage, private receipt, throttle, strict wire validation, dual skill readiness")
	quit()
