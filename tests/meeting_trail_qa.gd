extends SceneTree

func verify()->int:
	var api=load("res://trial_runtime.gd")
	var t=api.new(null)
	var m=t.meeting
	t.free()
	var a:={"zone":0,"id":9,"name":"Echo","p":Vector3(142,0,-192)}
	var b:={"zone":0,"id":19,"name":"Echo","p":Vector3(-3,0,300)}
	var me:={"p":Vector3.ZERO,"hp":100}
	m.offer(a,9,1)
	if m.available(2): return 1
	m.offer(a,5,1)
	if m.choose(false,45001): return 2
	m.offer(a,5,46000)
	if not m.target.is_empty() or not m.choose(false,46001): return 3
	m.offer(b,5,46002)
	if m.target.p!=a.p or m.target.has("id"): return 4
	me.p=a.p
	m.sync(true,me,48000)
	me.p=Vector3.ZERO
	m.sync(true,me,51500)
	if m.arrived_at>=0: return 5
	me.p=a.p
	m.sync(true,me,54000)
	m.sync(true,me,58000)
	if not m.target.is_empty(): return 6
	if not m.choose(false,58001) or m.target.p!=b.p: return 7
	m.sync(false,me,58002)
	if not m.target.is_empty() or m.available(58003): return 8
	m.choose(true,58004)
	m.sync(false,me,58005)
	if m.objective().p!=m.HOME: return 9
	for phase in ["wilds","frontier","lobby"]:
		var goal:Dictionary=api.Wayfinder.resolve("return",{"phase":phase,"realm":true},me)
		if goal.get("line","").is_empty(): return 10
	me.p=m.HOME
	me.hp=0
	m.sync(true,me,59000)
	if m.arrived_at>=0: return 11
	m.clear()
	print("PASS: self/expired signal ignored, voluntary pin, duplicate names, departure, arrival, area changes and downed state")
	return 0

func _initialize():
	if not "--isolated-local-qa" in OS.get_cmdline_user_args(): quit(1);return
	quit(verify())
