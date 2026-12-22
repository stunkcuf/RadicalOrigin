extends SceneTree
const Plan=preload("res://party_quest_plan.gd")
const Log=preload("res://adventure_log.gd")
var n:=0
var failures:=0
func check(ok:bool,label:String):
	n+=1
	if not ok:failures+=1;push_error(label)
func _initialize():
	for mode in Plan.KINDS:
		for i in range(Plan.KINDS[mode][1]):
			var msg:=Plan.message(mode,i)
			var parsed:=Plan.parse(msg)
			check(parsed=={"mode":mode,"index":i},"exact round trip")
			check(Plan.parse(msg+" ").is_empty(),"noncanonical suffix")
			var row:=Log.row(mode,i,"Personal title","Personal clue","","Available")
			check(Plan.match_row([[],[row],[]],parsed)==row,"available exact")
			check(Plan.match_row([[row],[],[]],parsed)==row,"active exact")
			check(Plan.match_row([[],[],[row]],parsed).is_empty(),"never history")
			row.status="Explore"
			check(Plan.match_row([[],[row],[]],parsed).is_empty(),"fog stays hidden")
			row.status="Available";row.button=""
			check(Plan.match_row([[],[row],[]],parsed).is_empty(),"disabled")
		check(Plan.message(mode,-1).is_empty() and Plan.message(mode,Plan.KINDS[mode][1]).is_empty(),"index range")
	for bad in ["Quest plan: Lumen Commission / 01","Quest plan: Lumen Commission / +1","Quest plan: Lumen Commission / 2","Quest plan: story / 1","Quest plan: Story chapter / 7","Quest plan: Lumen Commission / 1 / 1","Quest plan: Lumen Commission / nope","Quest plan: Lumen Commission / 999999999999"]:
		check(Plan.parse(bad).is_empty(),"reject "+bad)
	var party:={"gid":7,"members":{2:{},3:{}}}
	var e:={"kind":0,"channel":3,"id":3,"party":7,"received":100,"name":"Friend","text":Plan.message("commission",0)}
	check(not Plan.offer(e,party,2,100).is_empty(),"authored group plan")
	check(Plan.offer(e,party,3,100).is_empty(),"self echo doesn't offer")
	check(Plan.offer(e,party,4,100).is_empty(),"not a member")
	check(Plan.offer(e,party,2,300100).is_empty(),"expiry")
	check(Plan.offer(e,party,2,99).is_empty(),"future")
	check(Plan.offer(e,{"gid":8,"members":party.members},2,100).is_empty(),"wrong group")
	check(Plan.offer(e,{"gid":7,"members":{2:{},4:{}}},2,100).is_empty(),"former member")
	check(Plan.same_members(party,{"gid":7,"members":{3:{"hp":1},2:{"hp":4}}}),"same roster different order and hp")
	check(not Plan.same_members(party,{"gid":7,"members":{2:{},4:{}}}),"roster changed")
	e.channel=1
	check(Plan.offer(e,party,2,100).is_empty(),"realm chat doesn't create plan")
	var c:=Log.row("contract",0,"Current contract","","","In progress")
	check(Plan.match_row([[c],[],[]],{"mode":"contract","index":1}).is_empty(),"can't replace conflicting repeatable job")
	print("Quest plan checks ",n," failures ",failures)
	quit(2 if failures else 0)
