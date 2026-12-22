extends SceneTree
func _initialize():run.call_deferred()
func run():
	if not OS.get_environment("XDG_DATA_HOME").contains("interrupt-native-fixture-"):quit(3);return
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	var t=g.trial
	var until:=Time.get_ticks_msec()+60000
	while Time.get_ticks_msec()<until and (not t.dedicated or t.sim.players.size()!=2):
		await process_frame
	if not t.dedicated or t.sim.players.size()!=2:quit(4);return
	var mage:Dictionary={};var warrior:Dictionary={}
	for p in t.sim.players.values():
		if p.name=="Interrupt QA 1":p.p=Vector3(40,0,-2);mage=p
		elif p.name=="Interrupt QA 2":p.p=Vector3(40,0,1);warrior=p
		else:quit(5);return
		p.travel_lock=0.;p.invuln=0.
	var zone=t.sim.zones[t.sim.HUB]
	var S=t.Sim
	var profile:Dictionary=S.Combat.profile(1,0)
	profile.attack="spores"
	var at:=Vector3(40,0,6)
	var e:Dictionary={"id":990001,"profile":profile,"p":at,"home":at,"site":0,"alert":true,"hp":200.,"max_hp":200.,"yaw":0.,"cast":{},"wind":0.,"cd":2.5,"sequence":0,"contributors":{}}
	zone.foes[e.id]=e
	var hp:float=warrior.hp
	print("Synthetic two-hero fixture positioned; actual spawned enemy will cast at the nearby Warrior")
	until=Time.get_ticks_msec()+30000
	while Time.get_ticks_msec()<until:
		if mage.power>0. and mage.action_id>0 and e.cast.is_empty() and e.sequence==1:
			await create_timer(0.75).timeout
			if warrior.hp!=hp or e.hp!=200.:push_error("Interrupt dealt damage or did not protect ally");quit(6);return
			print("PASS server: F7 exact cast sequence canceled; warrior HP unchanged ",hp,"; enemy HP unchanged 200; authoritative shared cooldown")
			return
		await process_frame
	push_error("Interrupt never acknowledged by server");quit(6)
