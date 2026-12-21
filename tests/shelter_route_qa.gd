extends SceneTree
const W=preload("res://realm_wayfinder.gd")
const J=preload("res://realm_journey.gd")
const S=W.Sim
const R=S.Relays
var count:=0
func _initialize():call_deferred("run")
func check(ok:bool,msg:String)->bool:
	if not ok:push_error(msg);quit(2)
	else:count+=1
	return ok
func run():
	if not check("--isolated-local-qa" in OS.get_cmdline_user_args(),"Isolated only"):return
	var me:Dictionary={"p":R.point(0,R.WEST),"hp":100.,"commissions":0,"commission_active":false,"expeditions":0}
	var frame:Dictionary={"phase":"outpost","realm":true,"story":S.Story.EMPTY,"near_relays":{}}
	var stock:Array=[0,0,0]
	if not check(J.cards(frame,me,stock,[],3085)[3].action=="ashglass","No unseen shelter suggestion"):return
	frame.near_relays={0:{"mask":0,"seconds":0}}
	if not check(J.cards(frame,me,stock,[],3056)[3].action=="ashglass","Unsupported realm"):return
	if not check(J.cards(frame,me,stock,[],3085)[3].action=="signal_shelter","Advertised optional activity"):return
	if not check(W.resolve("signal_shelter",frame,me,-1,null,stock).p==R.point(0,R.WEST),"Nearest west"):return
	me.p=R.point(0,R.EAST)
	if not check(W.resolve("signal_shelter",frame,me,-1,null,stock).p==R.point(0,R.EAST),"Nearest east"):return
	frame.near_relays[0]={"mask":2,"seconds":17}
	if not check(W.resolve("signal_shelter",frame,me,-1,null,stock).p==R.point(0,R.WEST) and W.resolve("signal_shelter",frame,me,-1,null,stock).detail.contains("17s"),"Remaining post and authoritative timer"):return
	frame.near_relays[0]={"mask":R.READY,"seconds":22}
	var other:=frame.duplicate(true);other.near_relays[0].mask=R.RESTING
	if not check(W.resolve("signal_shelter",frame,me,-1,null,stock).p==R.POINTS[0],"Eligible personal cache"):return
	if not check(W.resolve("signal_shelter",other,me,-1,null,stock).p==null and J.cards(other,me,stock,[],3085)[3].action=="ashglass","Claimed or spectator cannot see cache or obscure expedition"):return
	if not check(W.resolve("signal_shelter",frame,me,-1,null,[0,0,S.Supplies.LIMITS[2]]).p==null,"Full pouch"):return
	if not check(W.resolve("signal_shelter",frame,me,-1,null,[]).p==null,"Absent personal stock"):return
	me.p=Vector3.ZERO
	if not check(W.resolve("signal_shelter",frame,me,-1,null,stock).p==null,"Stale out-of-range view"):return
	frame.hub_fault=true
	if not check(W.resolve("signal_shelter",frame,me,-1,null,stock).p==null and J.cards(frame,me,stock,[],3085).is_empty(),"Storage pause"):return
	frame.hub_fault=false;me.hp=0
	if not check(W.resolve("signal_shelter",frame,me,-1,null,stock).p==null,"Downed"):return
	me.hp=100.;frame.phase="frontier"
	if not check(W.resolve("signal_shelter",frame,me,-1,null,stock).p==S.Frontier.CAMP and J.cards(frame,me,stock,[],3085)[3].action=="return","Other zone return"):return
	if not check(stock==[0,0,0] and frame.near_relays[0].mask==R.READY,"No action or mutation"):return
	print("PASS: ",count," shelter guidance checks")
	quit()
