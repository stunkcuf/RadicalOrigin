extends SceneTree

# No accounts or network. Exercise the same tracking model with moving peers.
func verify()->int:
	if not "--isolated-local-qa" in OS.get_cmdline_user_args(): return 1
	var model=load("res://travel_partner.gd").new()
	var roster:Dictionary={91:{"name":"Twin"},7:{"name":"Twin"}}
	model.sync(roster,7)
	if model.peer!=91: return 2
	roster[16]={"name":"Twin"}
	model.sync(roster,7)
	if model.peer!=91: return 3
	for id in [0,16,91]:
		model.cycle(roster,7)
		if model.peer!=id: return 4
	model.choose(16,roster,7)
	model.choose(7,roster,7)
	model.choose(23,roster,7)
	if model.peer!=16: return 5
	roster.erase(16)
	model.sync(roster,7)
	if model.peer: return 6
	model.choose(91,roster,7)
	model.choose(91,roster,7)
	model.sync(roster,7)
	if model.peer: return 7
	model.reset()
	model.sync(roster,7)
	if model.peer!=91: return 8
	for i in range(32):
		var heading:=Vector3.FORWARD.rotated(Vector3.UP,i*TAU/32.)
		var pos:=Vector3(-4071,0,12049)
		var yaw:float=model.facing(pos,pos+heading*863.,0.)
		if heading.dot(Vector3.FORWARD.rotated(Vector3.UP,yaw))<.99999: return 9
	if model.facing(Vector3.ZERO,Vector3.ZERO,1.5)!=1.5 or model.metres(2400.)!="2.4 km": return 10
	print("PASS: duplicate names, stable cycling, unpin, departure, reset, 32 headings and kilometre scale")
	return 0

func _initialize():
	var result:=verify()
	if result: push_error("Partner test "+str(result))
	quit(result)
