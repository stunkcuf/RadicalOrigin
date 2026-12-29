extends SceneTree
const H=preload("res://qa_trial_hud.gd")
const S=H.Sim
const R=preload("res://trial_runtime.gd")
var checks:=0
var failures:=0
func _initialize():run.call_deferred()
func check(ok:bool,reason:String):
	checks+=1
	if not ok:failures+=1;push_error(reason)
func hero(style:int)->Dictionary:
	return {"style":style,"p":Vector3.ZERO,"hp":100.,"max_hp":100.,"basic":0.,"power":0.}
func foe(id:int,at:Vector3,hp:=100.)->Dictionary:
	return {"id":id,"p":at,"home":at,"hp":hp,"max_hp":100.,"profile":S.Combat.profile(2,0),"yaw":0.,"wind":0.,"cast":{},"cd":90.,"sequence":0}
func run():
	if not "--isolated-local-qa" in OS.get_cmdline_user_args() or not OS.get_environment("XDG_DATA_HOME").contains("combatfocus-qa-"):quit(3);return
	check(H.compact_reach("23.5m needed")=="+23.5m","Compact remaining distance")
	check(H.compact_reach("In reach")=="Ready","Compact ready")
	for screen in [Vector2(800,600),Vector2(960,540),Vector2(1920,1080)]:
		var r:=H.target_rect(screen,true,true)
		var line:="1: +28.6m  •  2: +27.2m  •  6: +28.2m"
		check(ThemeDB.fallback_font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,10).x<=r.size.x-14,"Compact range at "+str(screen))
	var p:=hero(0)
	var e:=foe(7,Vector3(4,0,0))
	var c:=H.combat_choice(p,e,{1:p},true,true)
	check(c.basic.contains("needed") and c.signature=="In reach" and c.alternate=="In reach","Warrior different reach")
	check(c.hint.contains("guard"),"Warrior guard choice")
	p.style=1;e.p=Vector3(12,0,0)
	c=H.combat_choice(p,e,{1:p},true,true)
	check(c.signature.contains("needed") and c.alternate=="In reach" and c.hint.contains("Astral Lance"),"Mage long range")
	c=H.combat_choice(p,e,{1:p},false,true)
	check(c.alternate=="Cover" and not c.hint.contains("within reach"),"Mage blocked lance")
	p.style=2;e.p=Vector3(2,0,0)
	for hp in [100.,60.01,60.,40.,39.99,1.]:
		e.hp=hp
		c=H.combat_choice(p,e,{1:p},true,true)
		check(c.hint.contains("opener bonus")== (hp>60.),"Strict opener threshold "+str(hp))
		check(c.hint.contains("execute bonus")== (hp<40.),"Strict execute threshold "+str(hp))
	p.power=1.4
	c=H.combat_choice(p,e,{1:p},true,true)
	check(c.signature=="1.4s" and c.alternate=="1.4s" and c.hint.contains("share cooldown"),"Shared cooldown")
	p.power=0.;c=H.combat_choice(p,e,{1:p},true,false)
	check(c.alternate.is_empty() and not c.hint.contains("6"),"Legacy hides alternate")
	p.style=3;p.hp=50.;var a:=hero(1);a.hp=60.;a.p=Vector3(7.49,0,0)
	var edge:=hero(2);edge.hp=50.;edge.p=Vector3(7.5,0,0)
	var dead:=hero(0);dead.hp=0.;var full:=hero(0)
	var roster:={1:p,2:a,3:edge,4:dead,5:full}
	check(H.injured_nearby(p,roster)==2,"Healing radius, self, no revive, full-health excluded")
	e.p=Vector3(20,0,0)
	c=H.combat_choice(p,e,roster,false,true)
	check(c.alternate=="Heal 2" and c.signature.contains("needed") and c.hint.contains("Radiant Pulse"),"Pulse independent of enemy range")
	c=H.combat_choice(p,e,roster,false,false)
	check(c.hint.contains("X clear") and c.alternate.is_empty(),"Legacy untargeted Sanctuary advice")
	c=H.combat_choice(p,{},roster,true,false)
	check(c.hint.begins_with("2 Sanctuary"),"Targetless Sanctuary advice")
	p.power=3.5;c=H.combat_choice(p,e,roster,false,true)
	check(c.alternate=="3.5s" and c.hint.contains("share cooldown"),"Cleric shared clock")
	p.power=0.;p.hp=100.;c=H.combat_choice(p,e,{1:p},false,true)
	check(c.alternate=="No wounds","No futile pulse promise")
	var f1:=foe(4,Vector3(0,0,2));f1.cast=S.Combat.cast("root",f1.p,p.p);f1.wind=.7
	var f2:=foe(2,Vector3(0,0,1));f2.cast=S.Combat.cast("root",f2.p,p.p);f2.wind=.3
	var f3:=foe(1,Vector3(9,0,0));f3.cast=S.Combat.cast("root",f3.p,p.p);f3.wind=.1
	var foes:={4:f1,2:f2,1:f3}
	check(H.nearest_danger(foes,p.p).id==2,"Earliest inside danger, not earlier outside")
	f1.wind=.3;check(H.nearest_danger(foes,p.p).id==2,"Stable tie")
	check(H.nearest_danger(foes,p.p,true).is_empty(),"Stale snapshot does not show cast")
	f2.hp=0.;check(H.nearest_danger(foes,p.p).id==4,"Dead cast excluded")
	f1.wind=0.;check(H.nearest_danger(foes,p.p).is_empty(),"Completed cast excluded")
	var holder:=Node3D.new();var runtime:=R.new(holder);var sim:=S.new()
	runtime.realm_build=3153;runtime.frame={"phase":"outpost"};sim.phase="outpost"
	var stone:Vector3=S.Land.Sites.POINTS[5]+Vector3(-17,0,26)
	var q:=S.Landmarks.POINTS[0];var off:Vector2=S.Landmarks.posts(0)[0]
	var post:=q+Vector3(off.x,0,off.y)
	for center in [stone,post,Vector3(0,0,80),Vector3(12,0,8)]:
		var from:Vector3=center-Vector3(4,0,0);var to:Vector3=center+Vector3(4,0,0)
		check(runtime.target_line_clear({"p":from},{"p":to})==sim.combat_line_clear(from,to),"Client matches authority cover "+str(center))
	check(not runtime.target_line_clear({"p":stone-Vector3(4,0,0)},{"p":stone+Vector3(4,0,0)}),"Stonewake cover blocked")
	check(not runtime.target_line_clear({"p":post-Vector3(4,0,0)},{"p":post+Vector3(4,0,0)}),"Landmark cover blocked")
	runtime.realm_build=3152;check(runtime.target_line_clear({"p":stone-Vector3(4,0,0)},{"p":stone+Vector3(4,0,0)}),"Legacy presentation retained")
	runtime.free();holder.free()
	# Real authority casts against controlled targets (not production saves).
	sim.add_player(1,"Aster",0,2);sim.add_player(2,"Ally",0,3);sim.phase="wave";sim.wave=1
	var main:Dictionary=sim.players[1];var ally:Dictionary=sim.players[2]
	main.p=Vector3(0,0,0);ally.p=Vector3(1,0,0)
	for hp in [610.,600.,400.,390.]:
		main.power=0.;sim.foes={7:foe(7,Vector3(2,0,0),hp)};sim.foes[7].max_hp=1000.
		var ability:int=S.Kit.ALTERNATE if hp>=600. else 2
		var expect:float=S.Kit.alternate_damage(2,hp>600.) if ability==S.Kit.ALTERNATE else S.Kit.base_damage(2,2,hp<400.)
		sim.perform(main,S.Target.encode(ability,7))
		check(is_equal_approx(sim.foes[7].hp,maxf(0.,hp-expect)),"Authority honors threshold "+str(hp))
		var prior:int=main.action_id;sim.perform(main,S.Target.encode(2,7));check(main.action_id==prior,"Shared cooldown prevents spam")
	main.style=3;main.power=0.;main.hp=20.;ally.hp=20.;sim.foes={7:foe(7,Vector3(20,0,0))}
	var before:float=ally.hp
	sim.perform(main,S.Kit.ALTERNATE)
	check(ally.hp>before and sim.foes[7].hp==100. and main.power>0.,"Authority untargeted ally healing and no enemy damage")
	print("COMBAT FOCUS ",checks-failures,"/",checks," passed")
	quit(2 if failures else 0)
