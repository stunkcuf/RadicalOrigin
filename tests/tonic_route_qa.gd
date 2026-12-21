extends SceneTree
const W=preload("res://realm_wayfinder.gd")
const J=preload("res://realm_journey.gd")
const S=W.Sim
func _initialize():call_deferred("run")
func check(ok:bool,msg:String)->bool:
	if not ok:push_error(msg);quit(2)
	return ok
func run():
	if not check("--isolated-local-qa" in OS.get_cmdline_user_args(),"Isolated only"):return
	var c:=Vector2i(0,0)
	var r:=Vector2i(-1,0)
	var other:=Vector2i(-1,-1)
	var me:Dictionary={"p":S.Herbs.point(c)+Vector3(0,0,2),"hp":100.,"commissions":0,"commission_active":false,"expeditions":0}
	var frame:Dictionary={"phase":"outpost","realm":true,"story":S.Story.EMPTY,"near_herbs":{c:false,r:true},"near_loot":{}}
	var stock:Array=[0,0,0]
	var card:Dictionary=J.cards(frame,me,stock,[],3083)[2]
	if not check(card.action=="tonic" and card.button=="Track","Existing Journey card tracks recipe"):return
	var goal:=W.resolve("tonic",frame,me,-1,null,stock)
	if not check(goal.p==S.Herbs.point(c) and goal.line=="E   Gather Dawnleaf" and goal.detail=="Dawnleaf 0/2 • Sunresin 0/1","Acknowledged nearby plant"):return
	# Same location, different authenticated hero's personal claim packet.
	var partner:=frame.duplicate(true)
	partner.near_herbs[c]=true
	if not check(W.resolve("tonic",partner,me,-1,null,stock).p==null and W.resolve("tonic",frame,me,-1,null,stock).p==goal.p,"Independent depletion and no invented spawn"):return
	frame.near_loot={77:{"p":me.p+Vector3(3,0,0),"kind":S.Loot.RESIN}}
	frame.near_herbs[c]=true
	goal=W.resolve("tonic",frame,me,-1,null,[1,0,0])
	if not check(goal.p==frame.near_loot[77].p and goal.line.contains("Sunresin"),"Personal salvage only"):return
	if not check(W.resolve("tonic",frame,me,-1,null,[1,1,0]).p==null,"Do not guide to already sufficient ingredient"):return
	frame.near_herbs={other:false,c:false,r:false}
	frame.near_loot.clear()
	me.p=S.Herbs.point(other)+Vector3(0,0,2)
	if not check(W.resolve("tonic",frame,me,-1,null,[1,1,0]).p==S.Herbs.point(other),"Second leaf advances, even if nearer resin"):return
	frame.near_herbs={c:false}
	me.p=Vector3(500,0,500)
	if not check(W.resolve("tonic",frame,me,-1,null,[0,0,0]).p==null,"Stale out-of-range view not a target"):return
	me.p=S.WORKSHOP+Vector3(1,0,0)
	var ready:Array=[2,1,0]
	if not check(J.cards(frame,me,ready,[],3083)[2].action=="tonic" and W.resolve("tonic",frame,me,-1,null,ready).p==S.WORKSHOP and W.resolve("tonic",frame,me,-1,null,ready).line.contains("Brew tonic"),"Forge without implicit crafting"):return
	if not check(W.resolve("tonic",frame,me,-1,null,[0,0,1]).p==null and J.cards(frame,me,[0,0,1],[],3083)[2].action=="bag","Tonic ready, no further gathering"):return
	if not check(W.resolve("tonic",frame,me,-1,null,[]).p==null,"Unreported supply state"):return
	frame.hub_fault=true
	if not check(W.resolve("tonic",frame,me,-1,null,ready).p==null,"Storage pause"):return
	frame.hub_fault=false;me.hp=0
	if not check(W.resolve("tonic",frame,me,-1,null,ready).p==null,"Downed no route"):return
	me.hp=100.;frame.phase="wilds"
	if not check(W.resolve("tonic",frame,me,-1,null,ready).p==S.WILD_CAMP,"Non-hub return, no phantom herb"):return
	if not check(stock==[0,0,0] and ready==[2,1,0],"Planner never mutates stock"):return
	print("PASS: recipe tracking reads personal acknowledged resources, depletion, salvage and range, moves to forge, completes, guards paused/downed/other-zone and does not mutate stock")
	quit()
