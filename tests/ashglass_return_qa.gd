extends SceneTree
## Same-process only, no seat reservation or persisted expedition ticket.
const W=preload("res://realm_world.gd")
const S=W.Sim
var realm:RefCounted
var count:=0
func _initialize():call_deferred("run")
func check(ok:bool,msg:String)->bool:
	if not ok:push_error(msg);realm.close();quit(2)
	else:count+=1
	return ok
func join(id:int,owner:String)->Dictionary:
	if not realm.add_player(id,owner,2,0):return {}
	var p:Dictionary=realm.players[id]
	p.commission_owner=owner
	return p
func two()->void:
	realm=W.new()
	join(2,"Aster");join(3,"Briar")
	realm.transfer(2,W.FIELD);realm.transfer(3,W.FIELD)
func run():
	if not "--isolated-local-qa" in OS.get_cmdline_user_args():quit(3);return
	two()
	var field:RefCounted=realm.zones[W.FIELD]
	var p:Dictionary=realm.players[2]
	var pos:=Vector3(3,0,7)
	p.p=pos;p.hp=35.;p.yaw=.7;p.power=4.;p.heal=5.;p.move=Vector2.RIGHT;p.last_action=99;p.last_input=99;p.queued=[1];p.field_contrib=true
	var foe_id:int=field.foes.keys()[0]
	field.foes[foe_id].hp=field.foes[foe_id].max_hp*.4
	var run_id:int=field.run_number
	realm.remove_player(2)
	if not check(realm.counts()==[0,1,0,0,0] and realm.local_returns.Aster.zone==W.FIELD and not field.players.has(2),"No offline player or reserved seat"):return
	realm.tick+=20
	join(2,"Cedar")
	if not check(not realm.resume_local_return(2) and realm.zone_of(2)==W.HUB,"Reused peer cannot inherit identity"):return
	var back:=join(9,"Aster")
	if not check(realm.resume_local_return(9) and realm.zone_of(9)==W.FIELD and realm.counts()==[1,2,0,0,0],"Same run reentry"):return
	if not check(back.p==pos and back.hp==35. and back.yaw==.7 and absf(back.power-3.)<.001 and absf(back.heal-4.)<.001 and back.field_contrib,"Exact wounds, cooldown, evidence"):return
	if not check(back.last_input==0 and back.last_action==0 and back.queued.is_empty() and back.move==Vector2.ZERO and not realm.resume_local_return(9),"No replay; one admission"):return
	if not check(field.run_number==run_id and absf(field.foes[foe_id].hp/field.foes[foe_id].max_hp-.4)<.001,"No enemy heal, reset or new run"):return
	realm.remove_player(9)
	join(10,"Dale");realm.transfer(10,W.FIELD);join(11,"Eden");realm.transfer(11,W.FIELD);join(12,"Fenn");realm.transfer(12,W.FIELD)
	join(13,"Aster")
	if not check(not realm.resume_local_return(13) and realm.zone_of(13)==W.HUB and field.players.size()==4,"Full zone falls back, no seat reservation"):return
	realm.close();two();field=realm.zones[W.FIELD]
	realm.players[2].field_contrib=false
	realm.remove_player(2)
	var no_credit:=join(4,"Aster")
	if not check(realm.resume_local_return(4) and not no_credit.field_contrib,"Uncontributed hero gets no credit"):return
	realm.remove_player(4);field.finish("wilds_victory")
	join(5,"Aster")
	if not check(not realm.resume_local_return(5) and realm.zone_of(5)==W.HUB and realm.players[5].expeditions==0,"Offline finish cannot award or reinsert"):return
	realm.close();two()
	realm.remove_player(2);realm.transfer(3,W.HUB);realm.transfer(3,W.FIELD)
	join(5,"Aster")
	if not check(not realm.resume_local_return(5) and realm.zone_of(5)==W.HUB,"Reset run rejected"):return
	realm.close();two()
	join(6,"Cedar");realm.transfer(6,W.FIELD);realm.remove_player(2)
	realm.transfer(3,W.HUB);realm.transfer(3,W.FIELD);realm.transfer(6,W.HUB)
	join(5,"Aster")
	if not check(not realm.resume_local_return(5),"Continuous original witness required despite still-active run"):return
	realm.close();two()
	realm.remove_player(2);realm.tick+=W.LOCAL_RETURN_TICKS
	join(7,"Aster")
	if not check(not realm.resume_local_return(7),"Expired ticket"):return
	realm.close();two()
	realm.players[2].hp=0;realm.remove_player(2)
	if not check(not realm.local_returns.has("Aster"),"Downed hero cannot return to fight"):return
	realm.close();two()
	realm.pending_travel[2]=W.HUB;realm.remove_player(2)
	if not check(not realm.local_returns.has("Aster"),"Retreat intent is not disconnect"):return
	realm.close();two()
	realm.remove_player(3);realm.remove_player(2)
	if not check(not realm.local_returns.has("Aster"),"Solo expedition not kept alive"):return
	realm.close();two()
	realm.remove_player(2);realm.forget_local_return("Aster");join(8,"Aster")
	if not check(not realm.resume_local_return(8),"Deleted character ticket revoked"):return
	realm.close()
	if not check(realm.local_returns.is_empty(),"Cold close clears transient state"):return
	print("PASS: ",count," Ashglass return checks")
	quit()
