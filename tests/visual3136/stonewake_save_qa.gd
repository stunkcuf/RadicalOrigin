extends SceneTree
const Store=preload("res://realm_store.gd")
const Release=preload("res://release_info.gd")
func _initialize():run.call_deferred()
func need(ok:bool,why:String)->bool:
	if not ok:
		push_error(why)
		quit(2)
	return ok
func canon(p:Dictionary):return JSON.parse_string(JSON.stringify(p))
func run():
	var args:=OS.get_cmdline_user_args()
	if not need(args.size()==3 and args[0]=="--isolated-local-qa" and OS.get_environment("XDG_DATA_HOME").contains("stonewake-recovery-") and Release.BUILD==int(args[1]),"wrong pack or home"):return
	var db:=Store.new()
	if not need(db.open("user://ledger.json"),"open"):return
	var keys:Dictionary={}
	var state:="user://expected.json"
	if args[2]=="0":
		if not need(db.profiles.is_empty() and not FileAccess.file_exists(state),"clean start"):return
		var a:=db.create("Aelia",3,3)
		var b:=db.create("Astra",0,1)
		if not need(db.record_heartwood([a.hash]) and db.record_tidal([b.hash]),"record victories"):return
		if not need(not db.transact(a.hash,"armor_1").is_empty() and not db.transact(b.hash,"armor_2").is_empty(),"craft"):return
		var fixture:=db.profiles.duplicate(true)
		fixture[a.hash].story=[1051,1051,1051,0,0,0,0,0]
		fixture[a.hash].witness_trail=8
		if not need(Store.atomic_json("user://ledger.json",{"version":16,"profiles":fixture}) and db.open("user://ledger.json"),"v16 fixture"):return
		if not need(not db.transact(a.hash,"threefold_accord_0").is_empty(),"accept accord into v17"):return
		keys={"a":a.key,"b":b.key,"pa":canon(db.resume(a.key).profile),"pb":canon(db.resume(b.key).profile),"n":0}
	else:keys=Store.read_json(state)
	if not need(db.disk_version==17 and db.profiles.size()==2 and keys.n==int(args[2]),"profile count, format or step"):return
	var a:=db.resume(keys.a)
	var b:=db.resume(keys.b)
	if not need(canon(a.profile)==keys.pa and canon(b.profile)==keys.pb,"acknowledged profiles changed"):return
	if not need(not db.transact(a.hash,"gather_dawnleaf").is_empty(),"earn new supplies"):return
	keys.pa.supplies[0]+=1
	keys.n+=1
	var cold:=Store.new()
	if not need(cold.open("user://ledger.json") and canon(cold.resume(keys.a).profile)==keys.pa and canon(cold.resume(keys.b).profile)==keys.pb,"cold readback changed other progress"):return
	if not need(Store.atomic_json(state,keys),"expectations"):return
	print("PASS build ",Release.BUILD," v17 step ",keys.n," exact profiles and one new award")
	quit()
