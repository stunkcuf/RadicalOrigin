extends SceneTree
const W=preload("res://realm_wayfinder.gd")
const J=preload("res://realm_journey.gd")
const S=W.Sim
var checks:=0
func _initialize():call_deferred("run")
func check(ok:bool,msg:String)->bool:
	if not ok:push_error(msg);quit(2)
	else:checks+=1
	return ok
func run():
	if not check("--isolated-local-qa" in OS.get_cmdline_user_args(),"Isolated only"):return
	var c:=Vector2i(-1,0)
	var p:=S.Herbs.point(c)
	var me:Dictionary={"p":Vector3.ZERO,"hp":100.,"commissions":2,"commission_active":false,"expeditions":0,"armor":[0,0],"weapon_choice":[0,0],"aether":1}
	var frame:Dictionary={"phase":"outpost","realm":true,"story":S.Story.EMPTY,"near_herbs":{c:false},"near_loot":{}}
	var stock:Array=[0,0,0]
	if not check(J.cards(frame,me,stock,[],3084)[1].action=="armor_recipe","Armor Track for missing materials"):return
	var route:=W.resolve("armor_recipe",frame,me,-1,null,stock)
	if not check(route.p==S.HUNTS[0] and route.detail=="Aether 1/2 • Sunresin 0/2","Known starter hunt, not hard Cinder Crown"):return
	me.p=p+Vector3(0,0,1)
	if not check(W.resolve("armor_recipe",frame,me,-1,null,stock).p==p,"Nearby resin before detour"):return
	var other:=frame.duplicate(true);other.near_herbs[c]=true
	if not check(W.resolve("armor_recipe",other,me,-1,null,stock).p==S.HUNTS[0],"Personal depletion"):return
	me.aether=2
	frame.near_herbs[c]=true
	frame.near_loot={11:{"p":me.p+Vector3(2,0,0),"kind":S.Loot.RESIN},12:{"p":me.p,"kind":S.Loot.LEAF}}
	if not check(W.resolve("armor_recipe",frame,me,-1,null,[0,1,0]).p==frame.near_loot[11].p,"Only missing typed resin salvage"):return
	frame.near_loot.clear()
	if not check(W.resolve("armor_recipe",frame,me,-1,null,[0,1,0]).p==null,"No fabricated missing node"):return
	me.p=S.WORKSHOP+Vector3(1,0,0)
	var ready:Array=[0,2,0]
	route=W.resolve("armor_recipe",frame,me,-1,null,ready)
	if not check(route.p==S.WORKSHOP and route.line.contains("Sunward Vest") and ready==[0,2,0] and me.armor==[0,0],"Forge route no implicit craft"):return
	me.armor=[1,1];me.aether=0
	if not check(W.resolve("armor_recipe",frame,me,-1,null,stock).p==null and J.cards(frame,me,stock,[],3084)[1].action=="weapon_recipe","Accepted armor owns, explicit next recipe"):return
	me.aether=3
	route=W.resolve("weapon_recipe",frame,me,-1,null,ready)
	if not check(route.line.contains("Duelist or Channeler") and route.detail=="Aether 3/3 • Sunresin 2/2","Equal costs and manual choice"):return
	me.weapon_choice=[2,2]
	if not check(W.resolve("weapon_recipe",frame,me,-1,null,stock).line.contains("earned"),"Accepted weapon owns"):return
	me.weapon_choice=[0,0];me.commissions=1
	if not check(W.resolve("weapon_recipe",frame,me,-1,null,ready).p==null,"Locked commissioning"):return
	me.commissions=2
	if not check(W.resolve("weapon_recipe",frame,me,-1,null,[]).p==null,"No absent supply state"):return
	frame.hub_fault=true
	if not check(W.resolve("weapon_recipe",frame,me,-1,null,ready).p==null,"Storage pause"):return
	frame.hub_fault=false;me.hp=0
	if not check(W.resolve("weapon_recipe",frame,me,-1,null,ready).p==null,"Downed"):return
	me.hp=100.;frame.phase="frontier"
	if not check(W.resolve("weapon_recipe",frame,me,-1,null,ready).p==S.Frontier.CAMP,"Other zone safe return"):return
	print("PASS: ",checks," first equipment route checks: personal depletion, starter hunt, salvage, forge, ownership, manual choice, no mutations and safety guards")
	quit()
