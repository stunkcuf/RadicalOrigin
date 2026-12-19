extends SceneTree
const Sense=preload("res://trail_sense.gd")
const Veins=preload("res://wilderness_veins.gd")

func fail(message:String):
	push_error(message)
	quit(1)

func _initialize():
	if not "--isolated-local-qa" in OS.get_cmdline_user_args() or not OS.get_environment("XDG_DATA_HOME").contains("sense-test-"):
		fail("Isolated test only")
		return
	var origin:=Vector3.ZERO
	var herb:=Vector2i(0,-1)
	var vein:=Veins.cell(Vector3(45,0,4))
	var stock:=[0,0,0]
	var resource:=Sense.find(origin,{"foes":{}},{herb:false},{vein:false},{},{},stock)
	if resource.is_empty() or resource.title!="Sunresin signs" or resource.direction!="northeast" or resource.band!="on the horizon":
		fail("Nearby independent resource was not described approximately")
		return
	if resource.has("metres") or resource.detail.contains(" m"):
		fail("Sense exposed an exact GPS distance")
		return
	var loot:={41:{"p":Vector3(-34,0,1),"kind":1}}
	var personal:=Sense.find(origin,{"foes":{}},{herb:false},{vein:false},{},loot,stock)
	if personal.title!="Sunresin salvage" or personal.direction!="west" or personal.p!=loot[41].p:
		fail("Personal earned salvage did not take useful priority")
		return
	var full:=[0,99,0]
	var hidden:=Sense.find(origin,{"foes":{}},{herb:false},{},{},{},full)
	if not hidden.is_empty():
		fail("Full resource pouch still advertised a gathering detour")
		return
	var foe={"p":Vector3(0,0,-44),"home":Vector3(0,0,-44),"hp":120.,"max_hp":120.,"profile":{"id":"forest","role":"Rootguard"}}
	var danger:=Sense.find(origin,{"foes":{7:foe}},{},{},{},{},stock)
	if danger.title!="Rootguard" or danger.direction!="north" or not danger.detail.contains("fight or detour"):
		fail("Nearby creature cue was not optional and readable")
		return
	print("PASS: nearby salvage, gathering and creature opportunities use broad direction bands without exact GPS pins")
	quit()
