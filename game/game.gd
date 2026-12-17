extends Node3D
const L = preload("res://lore.gd")
const SAVE = "user://radical_origin_campaign.json"
const GOLD = Color("#f3c68b")
const INK = Color("#101b2b")
var world: Node3D
var hero: Node3D
var cam: Camera3D
var ui: CanvasLayer
var hud: Control
var overlay: Control
var hud_title: Label
var hud_quest: Label
var hud_status: Label
var hud_hint: Label
var hud_health: ProgressBar
var hud_energy: ProgressBar
var hud_skills: Label
var map_label:Label
var state: Dictionary = {}
var stats: Array = [10,10,10,10,10,10]
var faction := 0
var sub := 0
var build := "Warrior"
var hero_name := "Reincarnate"
var hp := 100.0
var energy := 100.0
var enemies: Array[Dictionary] = []
var shards: Array[Node3D] = []
var obstacles: Array[Vector3] = []
var motes: Array[Dictionary] = []
var effects: Array[Dictionary] = []
var nav := Vector3.ZERO
var gate: Node3D
var guide: Node3D
var beam: Node3D
var active := false
var cooldown := 0.0
var power_cd := 0.0
var heal_cd := 0.0
var dash_cd := 0.0
var invuln := 0.0
var clock := 0.0
var message := ""
var message_time := 0.0
var sfx: AudioStreamPlayer
var mat_cache: Dictionary = {}
var rng := RandomNumberGenerator.new()
var status := "menu"
var create_name: LineEdit
var stat_labels: Array[Label] = []
var budget_label: Label
var launch: Button
var clan_select: OptionButton
var sub_select: OptionButton
var volume := 0.55

func _ready():
	rng.seed = 1001
	ui = CanvasLayer.new()
	add_child(ui)
	sfx = AudioStreamPlayer.new()
	add_child(sfx)
	preview()
	main_menu()
	if "--self-test" in OS.get_cmdline_user_args():
		call_deferred("self_test")

func material(c: Color, glow := false) -> StandardMaterial3D:
	var id := str(c)+str(glow)
	if mat_cache.has(id):
		return mat_cache[id]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.8
	if glow:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = 1.25
	mat_cache[id] = m
	return m

func mesh(parent: Node3D, shape: Mesh, p: Vector3, c: Color, glow := false) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = shape
	n.material_override = material(c, glow)
	parent.add_child(n)
	n.position = p
	return n

func box(parent: Node3D, p: Vector3, size: Vector3,c: Color, glow := false) -> MeshInstance3D:
	var a := BoxMesh.new()
	a.size = size
	return mesh(parent,a,p,c,glow)

func ball(parent: Node3D, p: Vector3, r: float, c: Color, glow := false) -> MeshInstance3D:
	var a := SphereMesh.new()
	a.radius = r
	a.height = r*2
	a.radial_segments = 10
	a.rings = 5
	return mesh(parent,a,p,c,glow)

func cylinder(parent: Node3D,p: Vector3,r1: float,r2: float,h: float,c: Color,glow := false) -> MeshInstance3D:
	var a := CylinderMesh.new()
	a.top_radius = r1
	a.bottom_radius = r2
	a.height = h
	a.radial_segments = 8
	return mesh(parent,a,p,c,glow)

func ring(parent: Node3D,p: Vector3,r: float,c: Color) -> MeshInstance3D:
	var a := TorusMesh.new()
	a.inner_radius = r-0.07
	a.outer_radius = r+0.07
	a.rings = 24
	a.ring_segments = 8
	return mesh(parent,a,p,c,true)

func node(parent: Node3D,p: Vector3) -> Node3D:
	var n := Node3D.new()
	parent.add_child(n)
	n.position = p
	return n

func floating(parent: Node3D,p: Vector3,txt: String,c := Color.WHITE) -> Label3D:
	var a := Label3D.new()
	parent.add_child(a)
	a.position=p
	a.text=txt
	a.font_size=42
	a.pixel_size=0.012
	a.modulate=c
	a.outline_size=8
	a.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	return a

func clear_world():
	if is_instance_valid(world):
		remove_child(world)
		world.queue_free()
	world = Node3D.new()
	add_child(world)
	enemies.clear()
	shards.clear()
	obstacles.clear()
	motes.clear()
	effects.clear()

func atmosphere(color: Color):
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode=Environment.BG_COLOR
	e.background_color=color
	e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color=Color("#b3c9de")
	e.ambient_light_energy=0.72
	e.fog_enabled=true
	e.fog_light_color=color
	e.fog_density=0.012
	env.environment=e
	world.add_child(env)
	var light := DirectionalLight3D.new()
	world.add_child(light)
	light.rotation_degrees=Vector3(-46,-37,0)
	light.light_color=Color("#ffe3b6")
	light.light_energy=1.35
	light.shadow_enabled=true
	cam=Camera3D.new()
	world.add_child(cam)
	cam.current=true
	cam.fov=54
	cam.far=220

func preview():
	clear_world()
	atmosphere(Color("#536c83"))
	terrain(0)
	hero = actor(Vector3(0,0,14),Color("#8cd6e6"),false)
	cam.position=Vector3(12,12,27)
	cam.look_at(Vector3(0,2,-13))

func terrain(index: int):
	var r: Dictionary=L.REGIONS[index]
	var c:=Color(r.color)
	box(world,Vector3(0,-0.65,0),Vector3(57,1.2,64),c.darkened(.18))
	box(world,Vector3(0,-1.0,0),Vector3(180,.4,180),Color("#274e68"))
	# A winding causeway and distinct ruins, trees and alien architecture.
	for j in range(-29,30,3):
		box(world,Vector3(sin(j*.12)*2,-.008,j),Vector3(5,.12,3.05),c.lightened(.14))
	for i in range(105):
		var x:=rng.randf_range(-27,27)
		var z:=rng.randf_range(-30,30)
		if abs(x)<7 or Vector2(x,z).distance_to(Vector2(0,16))<6 or Vector2(x,z).distance_to(Vector2(-8,8))<3.5 or Vector2(x,z).distance_to(Vector2(8,-2))<3.5: continue
		var n:=node(world,Vector3(x,0,z))
		var h:=rng.randf_range(1.2,4.4)
		if index==1 or index==4:
			cylinder(n,Vector3(0,h*.48,0),.12,.28,h,Color("#433f40"))
			for k in range(3):
				cylinder(n,Vector3(0,h*.65+k*.66,0),0,1.5-k*.27,2.15,c.darkened(.22+k*.04))
			obstacles.append(Vector3(x,.65,z))
		elif index==2 or index==6:
			box(n,Vector3(0,h*.5,0),Vector3(1.15,h,1.15),c.darkened(.36))
			box(n,Vector3(.6,h*.55,0),Vector3(.08,h*.82,.18),Color("#8ce3f6"),true)
			obstacles.append(Vector3(x,.9,z))
		else:
			var rock:=ball(n,Vector3(0,h*.28,0),h*.55,c.darkened(rng.randf_range(.15,.5)))
			rock.scale=Vector3(1,.65,.7)
			rock.rotation.y=rng.randf_range(0,6.28)
			obstacles.append(Vector3(x,h*.52,z))
	# Ruin fragments, glowing ground vegetation, coastline.
	for i in range(90):
		var x:=rng.randf_range(-26,26)
		var z:=rng.randf_range(-29,29)
		if abs(x)<3: continue
		var n:=cylinder(world,Vector3(x,.1,z),0,.18,rng.randf_range(.25,.65),c.lightened(.3))
		n.rotation.z=.2
	for side in [-1,1]:
		for j in range(5):
			var x: float = side*(10+j*2)
			var z: float = -17+sin(j)*3
			box(world,Vector3(x,1.8,z),Vector3(1.3,3.6,1.3),c.darkened(.3))
			box(world,Vector3(x,3.65,z),Vector3(1.6,.4,1.6),c.lightened(.2))
			obstacles.append(Vector3(x,.95,z))
	# The central light remains a landmark from each province.
	var landmark:=node(world,Vector3(0,0,-41))
	for i in range(4):
		cylinder(landmark,Vector3(0,.5+i*.7,0),5-i*.95,5.4-i*.95,.7,c.darkened(.48))
	cylinder(landmark,Vector3(0,8,0),.4,1.2,12,Color("#87e9ea"),true)
	beam=cylinder(landmark,Vector3(0,39,0),.45,.8,65,Color("#b9faff"),true)
	for i in range(3):
		ring(landmark,Vector3(0,3+i*2,0),3.4+i*.45,Color("#8bdadf"))
	for i in range(38):
		var p:=Vector3(rng.randf_range(-26,26),rng.randf_range(.6,7),rng.randf_range(-30,30))
		var a:=ball(world,p,.045,Color("#e4eac0"),true)
		motes.append({"n":a,"p":p,"phase":rng.randf_range(0,6.28)})

func actor(p:Vector3,c:Color,hostile:bool,boss:=false) -> Node3D:
	var n:=node(world,p)
	var size_factor:=1.6 if boss else 1.0
	n.scale=Vector3.ONE*size_factor
	cylinder(n,Vector3(0,.08,0),.68,.68,.06,Color("#252f38"))
	ring(n,Vector3(0,.12,0),.62,Color("#e88e81") if hostile else c)
	# Layered armor, helmet, shoulders, belt, weapon and limbs.
	cylinder(n,Vector3(0,1.05,0),.44,.30,.75,c.darkened(.25))
	box(n,Vector3(0,.66,0),Vector3(.66,.15,.42),Color("#b2966a"))
	ball(n,Vector3(0,1.65,0),.30,c.lightened(.1))
	box(n,Vector3(0,1.68,-.235),Vector3(.38,.10,.12),Color("#ee9c7b") if hostile else Color("#b8f4fa"),true)
	for side in [-1,1]:
		ball(n,Vector3(side*.46,1.26,0),.23,c)
		var arm:=box(n,Vector3(side*.52,.99,-.01),Vector3(.22,.48,.24),c.darkened(.35))
		arm.rotation.z=side*.18
		box(n,Vector3(side*.20,.36,0),Vector3(.26,.58,.26),c.darkened(.48))
		box(n,Vector3(side*.20,.12,-.12),Vector3(.30,.23,.46),c.darkened(.6))
	if hostile:
		for side in [-1,1]:
			var horn:=cylinder(n,Vector3(side*.28,1.99,0),0,.15,.55,c.lightened(.28))
			horn.rotation.z=-side*.34
	else:
		var cape:=box(n,Vector3(0,.75,.26),Vector3(.67,.91,.07),c.darkened(.48))
		cape.rotation.x=.13
	box(n,Vector3(.67,1.04,-.42),Vector3(.12,1.22,.14),Color("#c8dae1"),true).rotation.x=.45
	return n

func make_region(index: int):
	clear_world()
	rng.seed=2011+index
	var r: Dictionary=L.REGIONS[index]
	atmosphere(Color(r.fog))
	terrain(index)
	hero=actor(Vector3(0,0,21),Color(L.FACTIONS[faction][4]),false)
	nav=hero.position
	guide=actor(Vector3(-4,0,17),GOLD,false)
	floating(guide,Vector3(0,2.45,0),r.npc,GOLD)
	gate=node(world,Vector3(0,0,-27))
	for side in [-1,1]:
		box(gate,Vector3(side*2,2,0),Vector3(.8,4,.8),Color("#28384a"))
		box(gate,Vector3(side*2,2,0.44),Vector3(.16,3,.12),Color("#8ce2de"),true)
	box(gate,Vector3(0,4,0),Vector3(4.8,.6,1.1),Color("#28384a"))
	ring(gate,Vector3(0,.15,0),2.4,GOLD)
	floating(gate,Vector3(0,5,0),"SANCTUM PATH" if index<6 else "THE CORE",GOLD)
	var coords: Array = [Vector3(-8,0,8),Vector3(8,0,-2),Vector3(0,0,-17)]
	for i in range(3):
		if i in state.get("collected",[]): continue
		var s:=node(world,coords[i])
		s.set_meta("fragment_id",i)
		cylinder(s,Vector3(0,.15,0),.53,.75,.3,Color("#3b5365"))
		var crystal:=box(s,Vector3(0,.85,0),Vector3(.55,.55,.55),Color("#eac982"),true)
		crystal.rotation=Vector3(.7,.5,.7)
		ring(s,Vector3(0,.18,0),.8,GOLD)
		floating(s,Vector3(0,1.8,0),"✦",GOLD)
		shards.append(s)
	var total:int=r.count
	for i in range(int(state.get("kills",0)),total):
		var angle:float=float(i)*TAU/maxi(total,1)
		var p:=Vector3(sin(angle)*10,0,-5+cos(angle)*10)
		if index==6: p=Vector3(0,0,-11)
		var e:=actor(p,Color("#ac5967") if index!=2 else Color("#d0784c"),true,index==6)
		var health:=42.0+index*8.0 if index!=6 else 270.0
		floating(e,Vector3(0,2.3,0),r.enemy,Color("#ffb5a6"))
		enemies.append({"n":e,"hp":health,"max":health,"cd":rng.randf_range(.3,1),"origin":p,"wind":0.0})
	hp=max_hp()
	energy=100
	cooldown=0
	power_cd=0
	heal_cd=0
	dash_cd=0
	invuln=0
	cam.position=hero.position+Vector3(0,13,17)
	cam.look_at(hero.position+Vector3(0,0,-3))
	active=true
	status="play"
	show_hud()
	say(r.intro,12)
	save_game()

func max_hp()->float:
	return 95.0+float(stats[2]-8)*9+float(state.get("level",1)-1)*9

func spend()->int:
	var value:=0
	for s in stats: value+=L.COST[int(s)-8]
	return value

func say(s:String,t:=4.0):
	message=s
	message_time=t

func tone(freq:float,duration:=.14):
	if volume<=0: return
	var n:=int(22050*duration)
	var data:=PackedByteArray()
	data.resize(n*2)
	for i in range(n):
		var t:=float(i)/22050
		var v:=sin(t*TAU*freq)*exp(-t*18)*18000*volume
		data.encode_s16(i*2,int(v))
	var a:=AudioStreamWAV.new()
	a.format=AudioStreamWAV.FORMAT_16_BITS
	a.mix_rate=22050
	a.data=data
	sfx.stream=a
	sfx.play()

func _process(dt):
	clock+=dt
	if not is_instance_valid(world): return
	for m in motes:
		m.n.position=m.p+Vector3(sin(clock*.5+m.phase)*.35,sin(clock+m.phase)*.24,cos(clock*.45+m.phase)*.3)
	if not active: return
	cooldown=maxf(0,cooldown-dt)
	power_cd=maxf(0,power_cd-dt)
	heal_cd=maxf(0,heal_cd-dt)
	dash_cd=maxf(0,dash_cd-dt)
	invuln=maxf(0,invuln-dt)
	message_time=maxf(0,message_time-dt)
	energy=minf(100,energy+dt*9)
	var dir:=Vector3(float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT))-float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)),0,float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN))-float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)))
	if dir.length()>0:
		dir=dir.normalized()
		hero.rotation.y=atan2(-dir.x,-dir.z)
		var p:Vector3=hero.position+dir*dt*(5.1+float(stats[1]-8)*.18)
		hero.position=safe_position(p,hero.position)
		nav=hero.position
	var camera_goal:=hero.position+Vector3(0,13,17)
	cam.position=cam.position.lerp(camera_goal, minf(1,dt*6))
	cam.look_at(hero.position+Vector3(0,0,-3))
	if Input.is_physical_key_pressed(KEY_SPACE) and cooldown<=0: attack(false)
	for s in shards:
		s.rotation.y+=dt*.8
	for i in range(enemies.size()-1,-1,-1):
		var e:=enemies[i]
		var a:Node3D=e.n
		var d:=hero.position-a.position
		var distance:=d.length()
		e.cd=maxf(0,e.cd-dt)
		if e.wind>0:
			e.wind-=dt
			if e.wind<=0 and distance<2.65 and invuln<=0:
				hp-=maxf(4,9+int(state.region)*1.5-float(stats[2]-8)*.4)
				if int(state.region)==6: hp-=8
				tone(92)
				say("Hit! Dodge out of the red attack ring.",1.5)
			if e.wind<=0: a.scale=Vector3.ONE*(1.6 if int(state.region)==6 else 1.0)
		elif distance<1.9 and e.cd<=0:
			e.wind=.65
			e.cd=2.0
			a.scale=Vector3(1.15,.86,1.15)*(1.6 if int(state.region)==6 else 1.0)
			flash(a.position,2.4,Color("#e85d5d"),.65)
		elif distance<12 and distance>1.6:
			a.rotation.y=atan2(-d.x,-d.z)
			a.position+=d.normalized()*dt*(1.9+int(state.region)*.14)
		elif distance>=12 and a.position.distance_to(e.origin)>.3:
			a.position=a.position.move_toward(e.origin,dt*1.3)
	for i in range(effects.size()-1,-1,-1):
		var e:=effects[i]
		e.t-=dt
		if e.t<=0:
			e.n.queue_free()
			effects.remove_at(i)
	if hp<=0:
		die()
		return
	update_hud()

func safe_position(p:Vector3,old:Vector3)->Vector3:
	p.x=clampf(p.x,-26,26)
	p.z=clampf(p.z,-29,29)
	for ob in obstacles:
		if Vector2(p.x-ob.x,p.z-ob.z).length()<ob.y+.28:
			return old
	return p

func flash(p:Vector3,r:float,c:Color,t:=.22):
	var a:=ring(world,p+Vector3(0,.18,0),r,c)
	effects.append({"n":a,"t":t})

func attack(power:bool):
	if not active or cooldown>0: return
	if power and (energy<25 or power_cd>0):
		say("Resonance is recharging.",1.4)
		return
	var reach:=3.2
	var damage:=16.0+float(stats[0]-8)*2.0+float(state.level-1)*3
	var combat_style:=build
	if build=="Custom":
		var highest:float=maxf(maxf(stats[0],stats[1]),maxf(stats[3],stats[4]))
		combat_style="Mage" if highest==stats[3] else "Cleric" if highest==stats[4] else "Rogue" if highest==stats[1] else "Warrior"
	if combat_style=="Mage":
		reach=8.2
		damage=15+float(stats[3]-8)*2.2+float(state.level-1)*3
	elif combat_style=="Rogue":
		reach=4.3
		damage=15+float(stats[1]-8)*2.1+float(state.level-1)*3
	elif combat_style=="Cleric":
		reach=5.3
		damage=15+float(stats[4]-8)*2.1+float(state.level-1)*3
	damage+=float(state.get("weapon",0))*5.0
	if power:
		energy-=25
		power_cd=3.4
		damage*=1.65
		reach=maxf(reach,5.4)+1.3
	cooldown=.46 if combat_style=="Rogue" else .62
	var best:=-1
	var nearest:=reach
	for i in range(enemies.size()):
		var d:=hero.position.distance_to(enemies[i].n.position)
		if d<nearest:
			nearest=d
			best=i
	flash(hero.position,reach,Color("#83e5ec") if power else GOLD)
	tone(350 if power else 200)
	if best<0: return
	var target:Node3D=enemies[best].n
	var d:=target.position-hero.position
	hero.rotation.y=atan2(-d.x,-d.z)
	for i in range(enemies.size()-1,-1,-1):
		var e:=enemies[i]
		if i==best or (power and hero.position.distance_to(e.n.position)<reach):
			e.hp-=damage
			var label:=floating(world,e.n.position+Vector3(0,2.7,0),str(int(damage)),GOLD)
			effects.append({"n":label,"t":.55})
			if e.hp<=0:
				e.n.queue_free()
				enemies.remove_at(i)
				state.kills=int(state.kills)+1
				state.xp=int(state.xp)+20+int(state.region)*5
				state.gold=int(state.gold)+9+int((stats[5]-8)/2.0)
				if state.xp>=int(state.level)*100:
					state.xp-=int(state.level)*100
					state.level+=1
					hp=max_hp()
					say("Level %d! Health restored."%state.level,3)
				save_game()

func interact():
	if not active: return
	for i in range(shards.size()-1,-1,-1):
		var s:=shards[i]
		if hero.position.distance_to(s.position)<2.8:
			state.found+=1
			state.collected.append(s.get_meta("fragment_id"))
			s.queue_free()
			shards.remove_at(i)
			tone(740,.23)
			say("Memory recovered • %d / 3"%state.found)
			save_game()
			return
	if hero.position.distance_to(guide.position)<3.8:
		hp=max_hp()
		energy=100
		guide_menu()
		return
	if hero.position.distance_to(gate.position)<4.5:
		if state.found<3 or not enemies.is_empty():
			say("The path is sealed. Recover all fragments and defeat the guardians.")
			return
		if state.region==6:
			ending_menu()
		else:
			state.relics.append(L.REGIONS[state.region].reward)
			state.region+=1
			state.collected=[]
			state.found=0
			state.kills=0
			make_region(state.region)
		return
	say("Move closer to a marked object or guide.",2)

func _unhandled_input(event):
	if not active: return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_ESCAPE: pause_menu()
			KEY_E: interact()
			KEY_1: attack(false)
			KEY_2: attack(true)
			KEY_3:
				if heal_cd<=0 and energy>=20:
					energy-=20
					hp=minf(max_hp(),hp+26+float(stats[4]-8)*4)
					heal_cd=7
					flash(hero.position,1.4,Color("#95f3a8"),.5)
					tone(620,.25)
				else: say("Recovery is recharging.",1.5)
			KEY_SHIFT:
				if dash_cd<=0:
					var direction:Vector3=-hero.basis.z
					for i in range(10):
						hero.position=safe_position(hero.position+direction*.38,hero.position)
					dash_cd=1.4
					invuln=.85
					flash(hero.position,1.1,Color("#b3f4ff"))
			KEY_I: journal()
			KEY_M: journal()
	if event is InputEventMouseButton and event.pressed:
		if event.button_index==MOUSE_BUTTON_LEFT: attack(false)
		elif event.button_index==MOUSE_BUTTON_RIGHT: attack(true)

func save_game():
	if state.is_empty(): return
	var f:=FileAccess.open(SAVE+".tmp",FileAccess.WRITE)
	if f==null:
		say("Could not save progress.")
		return
	f.store_string(JSON.stringify(state))
	f.close()
	if DirAccess.rename_absolute(SAVE+".tmp",SAVE)!=OK:
		say("Could not replace save file.")

func read_save()->Dictionary:
	if not FileAccess.file_exists(SAVE): return {}
	var data: Variant=JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	if not data is Dictionary: return {}
	for k in ["name","faction","sub","build","stats","region","found","collected","kills","level","xp","gold","relics","ending"]:
		if not data.has(k): return {}
	if not data.stats is Array or data.stats.size()!=6 or not data.relics is Array or not data.collected is Array: return {}
	for v in data.stats:
		if not (v is float or v is int) or v<8 or v>15 or int(v)!=v: return {}
	if int(data.region)<0 or int(data.region)>=L.REGIONS.size() or int(data.faction)<0 or int(data.faction)>=5 or int(data.sub)<0 or int(data.sub)>1: return {}
	if int(data.found)<0 or int(data.found)>3 or int(data.kills)<0 or int(data.kills)>L.REGIONS[int(data.region)].count or int(data.level)<1: return {}
	if data.collected.size()!=int(data.found): return {}
	for v in data.collected:
		if int(v)<0 or int(v)>2: return {}
	var total_points:=0
	for v in data.stats: total_points+=L.COST[int(v)-8]
	if total_points!=27: return {}
	if not L.PRESETS.has(data.build) and data.build!="Custom": return {}
	for k in ["faction","sub","region","found","kills","level","xp","gold","ending"]:
		data[k]=int(data[k])
	return data

func start_new():
	hero_name=create_name.text.strip_edges()
	if hero_name.is_empty() or spend()!=27: return
	state={"name":hero_name,"faction":faction,"sub":sub,"build":build,"stats":stats.duplicate(),"region":0,"found":0,"collected":[],"kills":0,"level":1,"xp":0,"gold":0,"relics":[],"ending":-1}
	remove_overlay()
	make_region(0)

func resume_save():
	state=read_save()
	if state.is_empty():
		main_menu()
		return
	stats=state.stats.duplicate()
	faction=state.faction
	sub=state.sub
	build=state.build
	hero_name=state.name
	remove_overlay()
	make_region(state.region)
	if state.ending>=0: show_ending(state.ending)

func remove_overlay():
	if is_instance_valid(overlay):
		ui.remove_child(overlay)
		overlay.queue_free()
		overlay=null

func theme_for()->Theme:
	var t:=Theme.new()
	t.default_font_size=20
	for mode in ["normal","hover","pressed","focus","disabled"]:
		var style:=StyleBoxFlat.new()
		style.bg_color=Color("#203348") if mode=="normal" else Color("#375267") if mode!="disabled" else Color("#192330")
		style.set_corner_radius_all(5)
		style.set_border_width_all(1)
		style.border_color=Color("#678b97") if mode!="disabled" else Color("#36404b")
		style.content_margin_left=16
		style.content_margin_right=16
		style.content_margin_top=8
		style.content_margin_bottom=8
		t.set_stylebox(mode,"Button",style)
		t.set_stylebox(mode,"OptionButton",style)
	t.set_color("font_color","Label",Color("#e9eef1"))
	return t

func label(parent:Node,txt:String,sz:=20,c:=Color.WHITE)->Label:
	var a:=Label.new()
	a.text=txt
	a.add_theme_font_size_override("font_size",sz)
	a.add_theme_color_override("font_color",c)
	a.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(a)
	return a

func button(parent:Node,txt:String,fn:Callable)->Button:
	var b:=Button.new()
	b.text=txt
	b.pressed.connect(fn)
	parent.add_child(b)
	return b

func menu(title:String,subtitle:String,width:=650)->VBoxContainer:
	active=false
	remove_overlay()
	overlay=Control.new()
	ui.add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.theme=theme_for()
	var dim:=ColorRect.new()
	overlay.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color=Color(0.025,.055,.09,.70)
	var center:=CenterContainer.new()
	overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel:=PanelContainer.new()
	center.add_child(panel)
	panel.custom_minimum_size.x=width
	var sb:=StyleBoxFlat.new()
	sb.bg_color=Color("#101d2d")
	sb.border_color=Color("#597785")
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(10)
	sb.content_margin_left=32
	sb.content_margin_right=32
	sb.content_margin_top=22
	sb.content_margin_bottom=22
	panel.add_theme_stylebox_override("panel",sb)
	var v:=VBoxContainer.new()
	panel.add_child(v)
	v.add_theme_constant_override("separation",9)
	label(v,title,36,GOLD)
	label(v,subtitle,18,Color("#a1becb"))
	var line:=HSeparator.new()
	v.add_child(line)
	return v

func main_menu():
	status="menu"
	if is_instance_valid(hud): hud.hide()
	var v:=menu("RADICAL ORIGINS","ELDRYTH  /  A NEW LIFE BEYOND THE LIGHT",690)
	label(v,"Awaken in another dimension. Recover the memories of the Eternal Order, unite the five factions and decide the fate of the light.",21)
	var cont:=button(v,"Continue campaign",resume_save)
	cont.disabled=read_save().is_empty()
	button(v,"New reincarnation",creation)
	button(v,"Controls & settings",settings)
	button(v,"Quit game",func(): get_tree().quit())
	label(v,"Offline campaign • Keyboard and mouse",15,Color("#a1becb"))

func creation():
	status="creation"
	var v:=menu("Forge your destiny","Character flaws shape the story. Spend exactly 27 points.",810)
	create_name=LineEdit.new()
	create_name.placeholder_text="Character name"
	create_name.text="Reincarnate"
	create_name.max_length=28
	v.add_child(create_name)
	var row:=HBoxContainer.new()
	v.add_child(row)
	clan_select=OptionButton.new()
	row.add_child(clan_select)
	clan_select.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	for f in L.FACTIONS: clan_select.add_item(f[0]+" — "+f[1])
	clan_select.select(faction)
	sub_select=OptionButton.new()
	row.add_child(sub_select)
	sub_select.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	set_subs()
	clan_select.item_selected.connect(func(i): faction=i;sub=0;set_subs())
	sub_select.item_selected.connect(func(i): sub=i)
	var preset:=HBoxContainer.new()
	v.add_child(preset)
	for k in ["Warrior","Mage","Rogue","Cleric","Custom"]:
		var b:=button(preset,k,func():
			build=k
			if L.PRESETS.has(k): stats=L.PRESETS[k].duplicate()
			else: stats=[8,8,8,8,8,8]
			refresh_creation())
		b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	stats=L.PRESETS["Warrior"].duplicate()
	build="Warrior"
	stat_labels.clear()
	var grid:=GridContainer.new()
	grid.columns=2
	grid.add_theme_constant_override("h_separation",16)
	v.add_child(grid)
	for i in range(6):
		var hr:=HBoxContainer.new()
		grid.add_child(hr)
		var tl:=label(hr,L.STATS[i],17)
		tl.custom_minimum_size.x=126
		button(hr,"−",func():
			if stats[i]>8: stats[i]-=1;refresh_creation())
		var val:=label(hr,str(stats[i]),20,GOLD)
		val.custom_minimum_size.x=50
		val.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		stat_labels.append(val)
		button(hr,"+",func():
			if stats[i]<15 and spend()-L.COST[stats[i]-8]+L.COST[stats[i]-7]<=27: stats[i]+=1;refresh_creation())
	budget_label=label(v,"",18,GOLD)
	launch=button(v,"Awaken on the Shattered Shores",func():
		if not read_save().is_empty():
			var old_name:=create_name.text
			if old_name.strip_edges().is_empty(): return
			confirm_new(old_name)
		else: start_new())
	create_name.text_changed.connect(func(_t): refresh_creation())
	button(v,"Back",main_menu)
	refresh_creation()

func set_subs():
	sub_select.clear()
	sub_select.add_item(L.FACTIONS[faction][2])
	sub_select.add_item(L.FACTIONS[faction][3])
	sub_select.select(sub)

func refresh_creation():
	for i in range(6): stat_labels[i].text=str(stats[i])
	budget_label.text="%s  •  Points spent: %d / 27  •  Modifiers and skills scale with your stats"%[build,spend()]
	launch.disabled=spend()!=27 or create_name.text.strip_edges().is_empty()

func confirm_new(new_name:String):
	hero_name=new_name.strip_edges()
	var v:=menu("Start a new life?","This replaces the existing local campaign save.")
	button(v,"Replace save and awaken",func():
		state={"name":hero_name,"faction":faction,"sub":sub,"build":build,"stats":stats.duplicate(),"region":0,"found":0,"collected":[],"kills":0,"level":1,"xp":0,"gold":0,"relics":[],"ending":-1}
		remove_overlay()
		make_region(0))
	button(v,"Cancel",main_menu)

func show_hud():
	if is_instance_valid(hud):
		ui.remove_child(hud)
		hud.queue_free()
	hud=Control.new()
	ui.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var top:=VBoxContainer.new()
	hud.add_child(top)
	top.position=Vector2(24,20)
	top.custom_minimum_size.x=550
	top.mouse_filter=Control.MOUSE_FILTER_IGNORE
	hud_title=label(top,"",27,GOLD)
	hud_status=label(top,"",18)
	hud_health=ProgressBar.new()
	hud_health.custom_minimum_size=Vector2(300,19)
	top.add_child(hud_health)
	hud_health.show_percentage=false
	hud_energy=ProgressBar.new()
	hud_energy.custom_minimum_size=Vector2(300,12)
	top.add_child(hud_energy)
	hud_energy.show_percentage=false
	for pair in [[hud_health,Color("#cb6769")],[hud_energy,Color("#64c1da")]]:
		var bg:=StyleBoxFlat.new()
		bg.bg_color=Color("#223043")
		pair[0].add_theme_stylebox_override("background",bg)
		var fg:=StyleBoxFlat.new()
		fg.bg_color=pair[1]
		pair[0].add_theme_stylebox_override("fill",fg)
	var quest:=PanelContainer.new()
	hud.add_child(quest)
	quest.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	quest.offset_left=-355
	quest.offset_right=-20
	quest.offset_top=20
	quest.offset_bottom=150
	quest.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var style:=StyleBoxFlat.new()
	style.bg_color=Color(0.035,.075,.13,.86)
	style.content_margin_left=15
	style.content_margin_right=15
	style.content_margin_top=12
	style.content_margin_bottom=12
	style.set_corner_radius_all(6)
	quest.add_theme_stylebox_override("panel",style)
	hud_quest=label(quest,"",17)
	hud_quest.mouse_filter=Control.MOUSE_FILTER_IGNORE
	map_label=label(hud,"",16,Color("#e4e7d9"))
	map_label.position=Vector2(22,145)
	map_label.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var bottom:=VBoxContainer.new()
	hud.add_child(bottom)
	bottom.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.offset_top=-145
	bottom.offset_bottom=-12
	bottom.offset_left=22
	bottom.offset_right=-22
	bottom.mouse_filter=Control.MOUSE_FILTER_IGNORE
	hud_hint=label(bottom,"",20,GOLD)
	hud_hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	hud_hint.custom_minimum_size.y=66
	hud_skills=label(bottom,"",18)
	hud_skills.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	label(bottom,"WASD  Move   •   E  Interact   •   I / M  Journal & map   •   Esc  Pause",15,Color("#d3e4ed")).horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	update_hud()

func update_hud():
	if not is_instance_valid(hud_title): return
	var r:Dictionary=L.REGIONS[state.region]
	hud_title.text=r.name
	hud_status.text="%s  •  L%d %s  •  HP %d/%d  •  %d gold"%[hero_name,state.level,build,int(hp),int(max_hp()),state.gold]
	hud_health.max_value=max_hp()
	hud_health.value=hp
	hud_energy.value=energy
	hud_quest.text="%s\n%s\n\nFragments   %d / 3\nGuardians    %d / %d\n%s"%[r.subtitle,r.quest,state.found,state.kills,r.count,"Path unlocked • travel north" if state.found==3 and state.kills==r.count else "Follow the golden markers"]
	var next_pos:=gate.position
	var nearest_distance:=999.0
	for s in shards:
		var dist:=hero.position.distance_to(s.position)
		if dist<nearest_distance: nearest_distance=dist;next_pos=s.position
	if shards.is_empty() and not enemies.is_empty():
		for en in enemies:
			var dist:=hero.position.distance_to(en.n.position)
			if dist<nearest_distance: nearest_distance=dist;next_pos=en.n.position
	var delta:=next_pos-hero.position
	var bearing:="N" if abs(delta.z)>abs(delta.x) and delta.z<0 else "S" if abs(delta.z)>abs(delta.x) else "E" if delta.x>0 else "W"
	map_label.text="Next objective: %s  •  %dm"%[bearing,int(delta.length())]
	var prompt:=""
	for s in shards:
		if hero.position.distance_to(s.position)<2.8: prompt="E — Recover memory fragment"
	if hero.position.distance_to(guide.position)<3.8: prompt="E — Speak with "+r.npc+" and recover health"
	if hero.position.distance_to(gate.position)<4.5: prompt="E — Approach the path"
	hud_hint.text=message if message_time>0 else prompt
	hud_skills.text="[1 / LMB] Strike   [2 / RMB] Resonance %s   [3] Recovery %s   [Shift] Dodge %s"%[str(int(ceil(power_cd)))+"s" if power_cd>0 else "Ready",str(int(ceil(heal_cd)))+"s" if heal_cd>0 else "Ready",str(int(ceil(dash_cd)))+"s" if dash_cd>0 else "Ready"]

func close_menu():
	remove_overlay()
	active=true
	status="play"

func pause_menu():
	status="pause"
	var v:=menu("Campaign paused","Your progress saves after fragments, victories and travel.")
	button(v,"Resume",close_menu)
	button(v,"Journal & world route",journal)
	button(v,"Controls & settings",settings)
	button(v,"Save and return to title",func(): save_game();preview();main_menu())
	button(v,"Save and quit",func(): save_game();get_tree().quit())

func settings():
	var during:=not state.is_empty() and is_instance_valid(hud) and hud.visible
	var v:=menu("Controls & settings","Keyboard and mouse")
	label(v,"WASD / arrows — Move\nLeft click / 1 / Space — Strike\nRight click / 2 — Resonance power\n3 — Recover health   Shift — Dodge\nE — Interact   I / M — Journal & route   Esc — Pause",19)
	label(v,"Sound effects volume",17)
	var slider:=HSlider.new()
	v.add_child(slider)
	slider.min_value=0
	slider.max_value=1
	slider.step=.05
	slider.value=volume
	slider.value_changed.connect(func(x): volume=x;tone(350))
	button(v,"Toggle fullscreen",func():
		var mode:=DisplayServer.window_get_mode()
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if mode==DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN))
	button(v,"Back",pause_menu if during else main_menu)

func journal():
	var v:=menu("Eldryth • Campaign journal","%s  /  %s  /  %s"%[hero_name,L.FACTIONS[faction][0],L.FACTIONS[faction][2+sub]],780)
	var route:=GridContainer.new()
	route.columns=2
	v.add_child(route)
	for i in range(L.REGIONS.size()):
		label(route,("✓ " if i<state.region else "◆ " if i==state.region else "◇ ")+L.REGIONS[i].name,18,GOLD if i==state.region else Color("#d2e0e5"))
	var attrs: PackedStringArray=[]
	for i in range(6): attrs.append("%s %d"%[L.STATS[i].left(3),stats[i]])
	label(v,"Attributes: "+"   ".join(attrs),17)
	label(v,"Relics: "+(", ".join(state.relics) if not state.relics.is_empty() else "None yet"),17)
	label(v,"Level %d   •   XP %d / %d   •   Gold %d"%[state.level,state.xp,state.level*100,state.gold],18)
	button(v,"Return to game",close_menu)

func die():
	var v:=menu("Your light flickers","Reincarnation is not the end. Return to the region entrance; recovered fragments and defeated guardians remain.")
	button(v,"Reawaken",func(): remove_overlay();make_region(state.region))
	button(v,"Return to title",func(): save_game();preview();main_menu())

func guide_menu():
	var r:Dictionary=L.REGIONS[state.region]
	var v:=menu(r.npc,r.intro,800)
	label(v,"Health and resonance restored. "+r.quest,19)
	var tier:int=state.get("weapon",0)
	var price:int=30+tier*20
	var upgrade:=button(v,"Refine weapon • %d gold (+5 damage)"%price,func():
		if state.gold>=price and tier<8:
			state.gold-=price
			state.weapon=tier+1
			save_game()
			guide_menu())
	upgrade.disabled=state.gold<price or tier>=8
	label(v,"Gold: %d  •  Weapon rank: %d / 8"%[state.gold,tier],17,GOLD)
	button(v,"Continue",close_menu)

func ending_menu():
	var v:=menu("The fate of the light","The Eternal Order has fallen. Decide what reincarnation means for Eldryth.",790)
	for i in range(3):
		button(v,["Restore the light","Destroy the light","Reforge the light"][i],func(): show_ending(i))
	button(v,"Not yet",close_menu)

func show_ending(choice:int):
	state.ending=choice
	save_game()
	var v:=menu("A new origin",L.ENDINGS[choice],790)
	label(v,"CAMPAIGN COMPLETE",27,GOLD)
	label(v,"%s of %s • Level %d\nSeven regions explored. The five factions now face a future shaped by your choice."%[hero_name,L.FACTIONS[faction][0],state.level],21)
	button(v,"Return to title",func(): preview();main_menu())
	button(v,"Return to Sanctum Prime",close_menu)

func self_test():
	creation()
	assert(stat_labels.size()==6 and not launch.disabled)
	var original:=""
	if FileAccess.file_exists(SAVE): original=FileAccess.get_file_as_string(SAVE)
	for k in L.PRESETS:
		stats=L.PRESETS[k].duplicate()
		assert(spend()==27)
	stats=L.PRESETS["Warrior"].duplicate()
	state={"name":"QA","faction":0,"sub":0,"build":"Warrior","stats":stats.duplicate(),"region":0,"found":0,"collected":[],"kills":0,"level":1,"xp":0,"gold":0,"relics":[],"ending":-1}
	remove_overlay()
	for i in range(7):
		assert(state.region==i)
		make_region(i)
		assert(enemies.size()==L.REGIONS[i].count)
		assert(shards.size()==3)
		# Exercise collection and damage through normal game actions.
		while not shards.is_empty():
			hero.position=shards[0].position
			interact()
		while not enemies.is_empty():
			hero.position=enemies[0].n.position
			cooldown=0
			attack(false)
		assert(state.found==3 and state.kills==L.REGIONS[i].count)
		assert(read_save().kills==state.kills)
		hero.position=gate.position
		interact()
	show_ending(2)
	assert(read_save().ending==2 and read_save().relics.size()==6)
	if original.is_empty():
		DirAccess.remove_absolute(SAVE)
	else:
		var f:=FileAccess.open(SAVE,FileAccess.WRITE)
		f.store_string(original)
		f.close()
	print("PASS: presets, 7 regions, combat, collection, travel, save/load, ending")
	get_tree().quit()
