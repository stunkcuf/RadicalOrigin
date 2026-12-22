extends SceneTree
var checks:=0
var failures:=0
func _initialize():run.call_deferred()
func check(ok:bool,reason:String):
	checks+=1
	if not ok:failures+=1;push_error(reason)
func run():
	var args:=OS.get_cmdline_user_args()
	if not OS.get_environment("XDG_DATA_HOME").contains("party-support-isolated"):quit(3);return
	if "--mount" in args:
		var bridge=load("res://release_bridge.gd").new()
		DirAccess.make_dir_recursive_absolute(bridge.CACHE)
		var flow:String=bridge.install_flow();bridge.free()
		if flow.is_empty() or not ProjectSettings.load_resource_pack(args[args.find("--mount")+1],true) or not ProjectSettings.load_resource_pack(flow,true):quit(4);return
	var W=load("res://realm_wayfinder.gd")
	var Sim=load("res://trial_sim.gd")
	var x:={"id":2,"hp":100,"p":Vector3.ZERO,"routes":15}
	var ally:={"id":3,"hp":0,"p":Vector3(2,0,0)}
	var members:={2:{"name":"Aster","zone":0,"role":2,"hp":20},3:{"name":"Briar","zone":0,"role":3,"hp":0}}
	var v:={"gid":10,"members":members}
	var f:={"realm":true,"phase":"outpost","players":{2:x,3:ally,4:{"id":4,"hp":0,"p":Vector3(1,0,0)}},"world_counts":[2,0,0,0,0],"field_open":true,"reservoir_state":0}
	check(W.party_member(v,2,10,3)==members[3],"accepted member")
	for bad in [0,2,4,99999999]:
		check(W.party_member(v,2,10,bad).is_empty(),"nonmember/self denied")
	check(W.party_member(v,2,11,3).is_empty(),"wrong group denied")
	check(W.party_member(v,9,10,3).is_empty(),"not in own group denied")
	var q:Dictionary=W.party_support(f,x,v,2,10,3,true)
	check(q.p==ally.p and q.dynamic and q.line.begins_with("F6"),"selected exact target despite closer outsider")
	q=W.party_support(f,x,v,2,10,3,false)
	check(q.line=="Reach downed ally","blocked rescue no press hint")
	f.players.erase(3)
	check(W.party_support(f,x,v,2,10,3,false).p==null,"missing same-zone row")
	f.players[3]={"id":4,"hp":0,"p":Vector3(7,0,0)}
	check(W.party_support(f,x,v,2,10,3,false).p==null,"mismatched row")
	f.players[3]=ally
	for wanted in [1,2,3,4]:
		members[3].zone=wanted
		q=W.party_support(f,x,v,2,10,3,false)
		check(not q.get("dynamic",false) and q.p!=ally.p and q.p!=null,"remote zone gate, not member position "+str(wanted))
		check(q.detail.contains(Sim.Party.ZONES[wanted]),"broad zone name")
	members[3].zone=0
	members[2].zone=3
	check(W.party_support(f,x,v,2,10,3,true).p==null,"own stale zone no position")
	f.phase="frontier"
	q=W.party_support(f,x,v,2,10,3,false)
	check(q.p==Sim.Frontier.CAMP,"return camp first")
	f.phase="outpost";members[2].zone=0
	for field in ["hub_fault","award_state"]:
		f[field]=true if field=="hub_fault" else 2
		check(W.party_support(f,x,v,2,10,3,true).p==null,"storage pause")
		f.erase(field)
	x.hp=0
	check(W.party_support(f,x,v,2,10,3,true).p==null,"self down")
	x.hp=100
	members.erase(3)
	check(W.party_support(f,x,v,2,10,3,true).is_empty(),"member left")
	print("Party support route checks: ",checks," failures: ",failures)
	quit(0 if failures==0 else 2)
