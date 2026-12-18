extends RefCounted
## Echo Vault: an isolated, repeatable offline encounter. Only claimed rewards persist.
const ENTRY=Vector3(4.4,0,35.0)
const EXIT=Vector3(0,0,45)
const CHEST=Vector3(0,0,-47)
const PYLONS=[Vector3(-7,0,-15),Vector3(7,0,-15)]
const DOORS=[-4.0,-26.0]
const COLOR=Color("#69e2d4")
const BRASS=Color("#b39156")
const STONE=Color("#30444d")
const DARK=Color("#172d36")
var g:Node3D
var active:=false
var entrance:Node3D
var doors:Array[Node3D]=[]
var pylons:Array[Node3D]=[]
var lit:Array[bool]=[false,false]
var treasure:Node3D
var treasure_mark:Label3D
var stage:=0
var pending:=false

func _init(game:Node3D): g=game

func clear():
	active=false
	entrance=null
	doors.clear()
	pylons.clear()
	lit.assign([false,false])
	treasure=null
	treasure_mark=null
	stage=0
	pending=false

func near_entrance()->bool:
	return is_instance_valid(entrance) and g.hero.position.distance_to(ENTRY)<2.7

func spawn_entrance(index:int):
	if index!=0: return
	entrance=g.node(g.world,ENTRY)
	arch(entrance,2.1)
	var seal:Node3D=g.ring(entrance,Vector3(0,1.75,0),1.25,COLOR)
	seal.rotation.x=PI/2
	g.cylinder(entrance,Vector3(0,.09,0),1.5,1.9,.18,STONE)
	g.ring(entrance,Vector3(0,.23,0),1.44,COLOR)
	var plate:Label3D=g.floating(entrance,Vector3(0,3.65,0),"ECHO VAULT • Lv.2",COLOR)
	plate.visibility_range_end=23
	plate.pixel_size=.0048

func arch(root:Node3D,span:float):
	for side in [-1,1]:
		g.box(root,Vector3(side*span*.5,1.5,0),Vector3(.42,3,.72),STONE)
		g.box(root,Vector3(side*span*.5,1.65,.39),Vector3(.13,2.25,.08),BRASS)
		g.box(root,Vector3(side*span*.5,.20,0),Vector3(.75,.40,1.0),DARK)
		g.cylinder(root,Vector3(side*span*.5,3.18,0),.08,.34,.62,COLOR,true)
	g.box(root,Vector3(0,2.94,0),Vector3(span+.68,.36,.8),BRASS)

func entrance_menu():
	var v:VBoxContainer=g.menu("Echo Vault","Tidewatch Refuge • Abandoned relic-engine • Level 2+",690,true)
	g.label(v,"Beneath the refuge, a sealed reservoir still echoes with the memories of its custodians. Clear the flooded approach, awaken two relay pylons, and confront the guardian.",19)
	g.label(v,"Solo delve • 3 chambers • repeatable. The expedition resets on retreat; campaign progress stays intact.",16,Color("#bbcbd3"))
	g.label(v,"First completion: Vaultforged Sigil, 80 gold, 120 XP",17,g.GOLD)
	g.label(v,"Completed expeditions: %d"%clears(),16,COLOR)
	var b:Button=g.button(v,"Enter Echo Vault",func():
		if near_entrance() and int(g.state.level)>=2:
			g.remove_overlay();g.save_game();g.make_delve())
	b.disabled=int(g.state.level)<2 or not near_entrance()
	if int(g.state.level)<2: g.label(v,"Reach level 2 to unlock the vault.",15,g.GOLD)
	elif not near_entrance(): g.label(v,"Find the teal arch on Tidewatch’s east lane (D on the map).",15,COLOR)
	g.button(v,"Return to game",g.close_menu)

func clears()->int: return int(g.state.get("echo_vault_clears",0))

func build():
	active=true
	var env:WorldEnvironment
	for child in g.world.get_children():
		if child is WorldEnvironment: env=child
		if child is DirectionalLight3D:
			child.light_energy=.72
			child.light_color=Color("#b7e2df")
	if env!=null:
		env.environment.background_mode=Environment.BG_COLOR
		env.environment.background_color=Color("#10262c")
		env.environment.ambient_light_color=Color("#8ebfc6")
		env.environment.ambient_light_energy=.55
		env.environment.fog_light_color=Color("#1a4148")
		env.environment.fog_density=.011
	var root:Node3D=g.node(g.world,Vector3.ZERO)
	var floor:MeshInstance3D=g.box(root,Vector3(0,-.25,0),Vector3(28,.5,104),STONE)
	g.ground_surface(floor,STONE,Color("#567078"),1.15,true)
	for side in [-1,1]:
		g.box(root,Vector3(side*14,1.9,0),Vector3(1.2,3.8,104),DARK)
		g.box(root,Vector3(side*13.32,2.65,0),Vector3(.13,.13,103),BRASS)
		g.box(root,Vector3(side*11.6,.014,0),Vector3(1.25,.026,103),Color("#234f57"))
		g.box(root,Vector3(side*10.82,.045,0),Vector3(.13,.07,103),COLOR,true)
		for z in range(-48,49,8):
			g.box(root,Vector3(side*13,1.2,z),Vector3(1.45,2.4,1.1),STONE)
			g.box(root,Vector3(side*12.22,1.25,z),Vector3(.10,1.55,.23),COLOR,true)
		for z in [34,13,-15,-40]:
			var lamp:OmniLight3D=OmniLight3D.new()
			root.add_child(lamp)
			lamp.position=Vector3(side*9,3,z)
			lamp.light_color=COLOR
			lamp.light_energy=1.25
			lamp.omni_range=15
	for z in [-51,51]:
		g.box(root,Vector3(0,2,z),Vector3(28,4,1),DARK)
	for i in range(2):
		var z:float=DOORS[i]
		# The open passage matches permits(); partitions are low enough to keep the orbit camera readable.
		for side in [-1,1]:
			g.box(root,Vector3(side*8.55,1.45,z),Vector3(10.9,2.9,1),STONE)
			g.box(root,Vector3(side*8.55,2.98,z),Vector3(10.9,.18,1.12),BRASS)
		var frame:Node3D=g.node(root,Vector3(0,0,z))
		arch(frame,5.7)
		var barrier:Node3D=g.node(frame,Vector3.ZERO)
		for x in range(-2,3):
			g.box(barrier,Vector3(x*1.06,1.47,0),Vector3(.20,2.84,.25),Color("#df9c56"),true)
		g.box(barrier,Vector3(0,.27,0),Vector3(5.6,.20,.35),BRASS)
		doors.append(barrier)
	for z in [34,8,-15,-39]:
		g.ring(root,Vector3(0,.09,z),3.5,BRASS)
		g.ring(root,Vector3(0,.10,z),2.9,COLOR)
		for side in [-1,1]:
			var obelisk:Node3D=g.node(root,Vector3(side*9,0,z))
			g.cylinder(obelisk,Vector3(0,.27,0),.92,1.12,.54,DARK)
			g.cylinder(obelisk,Vector3(0,1.3,0),.42,.78,1.7,STONE)
			var gem:Node3D=g.box(obelisk,Vector3(0,2.25,0),Vector3(.52,.52,.52),COLOR,true)
			gem.rotation=Vector3(.7,.5,.7)
			g.obstacles.append(Vector3(side*9,1.05,z))
	var exit_arch:Node3D=g.node(root,EXIT)
	arch(exit_arch,3)
	g.ring(exit_arch,Vector3(0,.08,0),1.7,COLOR)
	g.floating(exit_arch,Vector3(0,3.8,0),"TIDEWATCH • EXIT",COLOR)
	for i in range(2):
		var p:Node3D=g.node(root,PYLONS[i])
		g.cylinder(p,Vector3(0,.18,0),.92,1.05,.36,BRASS)
		g.cylinder(p,Vector3(0,1,0),.38,.68,1.5,STONE)
		var gem:Node3D=g.box(p,Vector3(0,1.94,0),Vector3(.64,.64,.64),Color("#e29458"),true)
		gem.name="Signal"
		gem.rotation=Vector3(.6,.9,.7)
		g.floating(p,Vector3(0,2.95,0),"RELAY "+("I" if i==0 else "II"),COLOR)
		pylons.append(p)
	treasure=g.node(root,CHEST)
	g.box(treasure,Vector3(0,.26,0),Vector3(1.8,.52,1.0),DARK)
	g.box(treasure,Vector3(0,.68,0),Vector3(1.8,.36,1.0),BRASS)
	for side in [-1,1]: g.box(treasure,Vector3(side*.64,.49,.52),Vector3(.18,.70,.10),COLOR,true)
	treasure_mark=g.floating(treasure,Vector3(0,1.6,0),"SEALED CACHE",Color("#8daab2"))
	spawn_wave()

func permits(p:Vector3,old:Vector3)->bool:
	if absf(p.x)>12.7 or p.z< -50 or p.z>50: return false
	for i in range(2):
		var z:float=DOORS[i]
		if stage<i+1 and p.z<z+.55: return false
		if absf(p.z-z)<.85 and absf(p.x)>2.38: return false
		if (old.z-z)*(p.z-z)<0:
			var crossing:=old.lerp(p,(z-old.z)/(p.z-old.z))
			if absf(crossing.x)>2.38: return false
	return true

func spawn_wave():
	match stage:
		0:
			for i in range(3):
				g.spawn_enemy(g.EnemyCombat.profile(0,i),Vector3((i-1)*5,0,9-i*3),142,"Vaultbound • "+["Raker","Drowned","Raker"][i],false,-1,-1,i)
		1:
			for i in range(2):
				g.spawn_enemy(g.EnemyCombat.profile(2,i),Vector3(-4+i*8,0,-16),185,"Relay sentinel",false,-1,-1,i)
		2:
			var profile={"id":"vault","role":"Custodian","attack":"vault_pulse","speed":2.45,"plate":4.7,"ring":1.45,"variant":0}
			g.spawn_enemy(profile,Vector3(0,0,-39),560,"Tidebound Custodian",false,-1,-1,0)

func defeated():
	if g.enemies.is_empty():
		if stage==0 or stage==2: pending=true
		elif stage==1: g.say("Sentinels disabled • activate both relay pylons",4)

func update(_dt:float):
	if not active or not pending: return
	pending=false
	if stage==0:
		stage=1
		doors[0].hide()
		spawn_wave()
		g.say("Approach cleared • relay gallery unlocked",4)
	elif stage==2:
		stage=3
		treasure_mark.text="?  VAULT CACHE"
		treasure_mark.modulate=g.GOLD
		g.ring(treasure,Vector3(0,.09,0),1.5,g.GOLD)
		g.say("Custodian defeated! Claim the gold ? cache at the far altar.",5)
		g.tone(740,.25)

func summary()->String:
	match stage:
		0: return "Defeat vaultbound • %d left"%g.enemies.size()
		1: return "Defeat sentinels • %d left"%g.enemies.size() if not g.enemies.is_empty() else "Activate relays • %d / 2"%[int(lit[0])+int(lit[1])]
		2: return "Defeat the Custodian"
		3: return "✓ Claim the vault cache"
		_: return "✓ Expedition complete"

func chamber()->String:
	return ["Flooded approach","Relay gallery","Custodian sanctum","Vault cache","Return to Tidewatch"][mini(stage,4)]

func objective()->Vector3:
	match stage:
		0,2: return g.enemies[0].n.position if not g.enemies.is_empty() else CHEST
		1:
			if not g.enemies.is_empty(): return g.enemies[0].n.position
			return PYLONS[0] if not lit[0] else PYLONS[1]
		3: return CHEST
		_: return EXIT

func distance()->String:
	var delta:Vector3=objective()-g.hero.position
	var direction:="N" if delta.z<0 else "S"
	if absf(delta.x)>absf(delta.z): direction="E" if delta.x>0 else "W"
	return "%dm %s  •  M map"%[int(delta.length()),direction]

func prompt()->String:
	var p:Vector3=g.hero.position
	if p.distance_to(EXIT)<3: return "E   Return to Tidewatch"
	if stage==1:
		for i in range(2):
			if p.distance_to(PYLONS[i])<2.7:
				return "Defeat the relay sentinels first" if not g.enemies.is_empty() else "Relay active" if lit[i] else "E   Activate relay "+str(i+1)
	if p.distance_to(CHEST)<3:
		return "E   Claim vault cache" if stage==3 else "Vault cache claimed" if stage==4 else "Defeat the Custodian"
	return ""

func interact():
	var p:Vector3=g.hero.position
	if p.distance_to(EXIT)<3:
		if stage==4: leave()
		else:
			var v:VBoxContainer=g.menu("Leave Echo Vault?","Unclaimed expedition progress will reset. Campaign progress is preserved.",620,true)
			g.button(v,"Return to Tidewatch",leave)
			g.button(v,"Keep exploring",g.close_menu)
		return
	if stage==1 and g.enemies.is_empty():
		for i in range(2):
			if p.distance_to(PYLONS[i])>=2.7 or lit[i]: continue
			lit[i]=true
			pylons[i].get_node("Signal").material_override=g.material(COLOR,true)
			g.ring(pylons[i],Vector3(0,.08,0),1.16,COLOR)
			g.tone(640,.22)
			if lit[0] and lit[1]:
				stage=2
				doors[1].hide()
				spawn_wave()
				g.say("Both relays aligned • Custodian sanctum open",4)
			else: g.say("Relay aligned • activate the other relay",3)
			return
	if stage==3 and p.distance_to(CHEST)<3:
		var v:VBoxContainer=g.menu("Vault cache","The Tidebound Custodian has fallen.",620,true)
		g.label(v,"80 gold • 120 XP • Vaultforged Sigil" if clears()==0 else "35 gold • 70 XP",19,g.GOLD)
		g.button(v,"Claim vault reward",claim)
		g.button(v,"Return to game",g.close_menu)
		return
	g.say("Move closer to the marked objective.",2)

func claim():
	if not active or stage!=3 or g.hero.position.distance_to(CHEST)>=3: return
	var first:=clears()==0
	stage=4
	g.state.echo_vault_clears=clears()+1
	g.state.gold+=80 if first else 35
	var salvaged:=false
	if first:
		var bag:Array=g.state.get("inventory",[])
		if bag.size()<50:
			bag.append({"name":"Vaultforged Sigil","slot":"Focus","power":6,"quality":"Rare"})
			g.state.inventory=bag
		else:
			g.state.gold+=18
			salvaged=true
	g.award_xp(120 if first else 70)
	g.save_game()
	treasure_mark.text="CACHE CLAIMED"
	treasure_mark.modulate=COLOR
	g.close_menu()
	g.say("Vault reward claimed"+(" • full pack, sigil salvaged for 18g" if salvaged else "")+" • return to Tidewatch",5)

func leave():
	g.remove_overlay()
	g.make_region(0,true)
	g.hero.position=ENTRY+Vector3(0,0,2.2)
	g.nav=g.hero.position
	g.cam.position=g.hero.position+Vector3(1.35,g.camera_pitch,g.camera_dist)
	g.cam.look_at(g.hero.position+Vector3(.30,1.3,-2))
	g.say("Returned to Tidewatch • campaign progress preserved",4)

func details_menu(screen:String):
	var v:VBoxContainer=g.menu("Echo Vault • "+chamber(),"Tidewatch expedition • Solo delve",790,true,screen)
	g.label(v,summary(),22,COLOR if stage<3 else g.GOLD)
	g.label(v,distance(),16)
	var stages=["Flooded approach: clear the vaultbound.","Relay gallery: defeat sentinels and activate both pylons.","Custodian sanctum: evade telegraphed attacks and defeat the guardian.","Vault cache: claim the reward at the far altar.","Exit: return via the southern arch."]
	for i in range(stages.size()):
		g.label(v,("✓  " if i<stage else "◆  " if i==stage else "◇  ")+stages[i],16,COLOR if i==stage else Color("#afc3cb"))
	g.label(v,"Expeditions completed: %d • Retreat resets unclaimed progress."%clears(),15,g.GOLD)
	g.button(v,"Local map",g.waystone_menu)
	g.button(v,"Return to game",g.close_menu)

func map_menu():
	var v:VBoxContainer=g.menu("Echo Vault • Local map","Three chambers • north is up",830,true,"atlas")
	var body:=HBoxContainer.new()
	v.add_child(body)
	var local:Control=g.LocalMap.new()
	local.game=g
	body.add_child(local)
	var right:=VBoxContainer.new()
	right.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	body.add_child(right)
	g.label(right,chamber(),22,COLOR)
	g.label(right,summary(),18,g.GOLD)
	g.label(right,distance(),16)
	g.label(right,"Gold ? = reward cache\nTeal diamond = relay or exit\nRed dot = hostile\nWhite arrow = you\nOrange wall = sealed gate",16)
	g.label(right,"Return through the southern entry arch to leave.",16)
	g.button(v,"Return to game",g.close_menu)
