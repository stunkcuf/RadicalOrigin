extends Node3D
const L = preload("res://lore.gd")
const Progression = preload("res://progression.gd")
const Crafting = preload("res://crafting.gd")
const FieldHUD = preload("res://field_hud.gd")
const RegionArt = preload("res://region_art.gd")
const FactionArt = preload("res://faction_art.gd")
const EnemyArt = preload("res://enemy_art.gd")
const EnemyCombat = preload("res://enemy_combat.gd")
const CreatureFeedback = preload("res://creature_feedback.gd")
const FieldContracts = preload("res://field_contracts.gd")
const ContractRuntime = preload("res://contract_runtime.gd")
const RegionProgress = preload("res://region_progress.gd")
const WaystoneArt = preload("res://waystone_art.gd")
const PlayerActions = preload("res://player_actions.gd")
const SkillFX = preload("res://skill_fx.gd")
const LocalMap = preload("res://local_map.gd")
const HuntRuntime = preload("res://hunt_runtime.gd")
const ClassMastery = preload("res://class_mastery.gd")
const DelveRuntime = preload("res://delve_runtime.gd")
const Restoration = preload("res://restoration.gd")
const Title=preload("res://eldryth_title.gd")
var legacy_saves:=false
const TrialRuntime = preload("res://trial_runtime.gd")
const TrialSim = preload("res://trial_sim.gd")
const SAVE = "user://radical_origin_campaign.json"
const Land=TrialSim.Land
const Reach=preload("res://reach_art.gd")
const Plaza=preload("res://realm_outpost.gd")
var continent:Node3D
var personal_map:=TrialRuntime.World.Survey.new()
var previous_square:=Vector2i(-1,-1)
var previous_rank:=-1

func survey_journey():
	var p:=outdoor_point()
	var square:=Vector2i(floori(p.x/6.),floori(p.z/6.))
	var rank:=int(int(state.level)>=2)+int(int(state.level)>=5 or not state.get("cleared_regions",[]).is_empty())
	if square==previous_square and rank==previous_rank: return
	previous_square=square
	previous_rank=rank
	personal_map.observe({1:{"p":p,"hp":hp,"insight":rank}})


var save_path:=SAVE
const GOLD = Color("#f3c68b")
const INK = Color("#101b2b")
const Feedback=preload("res://hero_feedback.gd")
var world: Node3D
var hero: Node3D
var cam: Camera3D
var ui: CanvasLayer
var hud: Control
var overlay: Control
var field_hud: Control
const CAMERA_SETTINGS="user://eldryth_camera.json"
const BADGE_SETTINGS="user://eldryth_badges.json"
var show_earned_badges:=true
var invert_horizontal:=false
var invert_vertical:=false
var camera_yaw:=0.0
var camera_drag_button:=0
var camera_drag_cursor:=Vector2.ZERO
var overlay_can_resume:=false
var overlay_screen:=""
var player_action:="strike_a"
var basic_variant:=false
var camera_dist:=8.2
var camera_pitch:=3.9
var locked_target: Node3D
var attacking:=0.0
var attack_anim_duration:=.36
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
var citizens: Array[Dictionary]=[]
var guide_plate:Label3D
var target_marker:Node3D
const SAFE_EDGE=22.0
const FRIENDLY=Color("#9eeeb1")
const HOSTILE=Color("#ff776f")
var caches: Array[Node3D]=[]
var resource_nodes:Array[Dictionary]=[]
var contracts:=ContractRuntime.new(self)
var hunts:=HuntRuntime.new(self)
var masteries:=ClassMastery.new(self)
var delve:=DelveRuntime.new(self)
var restoration:=Restoration.new(self)
var trial:Node
var tonic_cd:=0.0
var region_width:=48.0
var region_length:=54.0
var scene_cache:Dictionary={}
var weather_time:=0.0
const GEAR_SLOTS=["Weapon","Armor","Focus"]
var effects: Array[Dictionary] = []
var nav := Vector3.ZERO
var waystone: Node3D
var gate: Node3D
var guide: Node3D
var beam: Node3D
var active := false
var cooldown := 0.0
var power_cd := 0.0
var heal_cd := 0.0
var dash_cd := 0.0
var signature_cd := 0.0
var ward_time := 0.0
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
	# QA never touches the actual campaign, even if somebody runs the tests
	# from the editor with their normal user-data directory.
	if "--self-test" in OS.get_cmdline_user_args(): save_path="user://radical_origin_qa.json"
	elif "--atlas-layout-test" in OS.get_cmdline_user_args(): save_path="user://radical_origin_atlas_qa.json"
	elif "--interaction-test" in OS.get_cmdline_user_args(): save_path="user://radical_origin_interaction_qa.json"
	rng.seed = 1001
	trial=TrialRuntime.new(self)
	trial.name="TrialRuntime"
	add_child(trial)
	# A dedicated process owns no camera, preview, UI, audio or campaign state.
	legacy_saves=false # Old local data remains intact. Only the shared realm is player-facing.
	if "--eldryth-secure" in OS.get_cmdline_user_args() or "--eldryth-host" in OS.get_cmdline_user_args():
		var problem:String=trial.Secure.launch(trial) if "--eldryth-secure" in OS.get_cmdline_user_args() else trial.Entry.launch(trial)
		if not problem.is_empty():
			push_error(problem)
			get_tree().quit(2)
		return
	# Release automation validates the native authority without constructing
	# client camera, UI, audio or campaign presentation. The complete exported
	# client still runs --self-test separately.
	if "--authority-self-test" in OS.get_cmdline_user_args():
		call_deferred("authority_self_test")
		return
	load_camera_settings()
	load_badge_settings()
	var realm_args:PackedStringArray=[]
	var realm_qa:PackedStringArray=[]
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--realm-server="): realm_args=arg.get_slice("=",1).split(",")
		elif arg.begins_with("--realm-qa="): realm_qa=arg.get_slice("=",1).split(",")
	if not realm_args.is_empty():
		trial.start_dedicated.call_deferred(int(realm_args[0]),realm_args[1] if realm_args.size()>1 else "127.0.0.1",int(realm_qa[0]) if realm_qa.size()>0 else 0,int(realm_qa[1]) if realm_qa.size()>1 else 0,realm_qa.size()>2 and realm_qa[2]=="split",realm_qa.size()>2 and realm_qa[2]=="atlas",realm_qa.size()>2 and realm_qa[2]=="frontier",realm_qa.size()>2 and realm_qa[2]=="reservoir",realm_qa.size()>2 and realm_qa[2]=="social",realm_qa.size()>2 and realm_qa[2]=="capacity")
		return
	ui = CanvasLayer.new()
	add_child(ui)
	sfx = AudioStreamPlayer.new()
	add_child(sfx)
	preview()
	main_menu()
	if "--self-test" in OS.get_cmdline_user_args():
		call_deferred("self_test")
	elif "--atlas-layout-test" in OS.get_cmdline_user_args():
		call_deferred("atlas_layout_qa")
	elif "--interaction-test" in OS.get_cmdline_user_args():
		call_deferred("interaction_qa")
	else:
		for arg in OS.get_cmdline_user_args():
			if arg.begins_with("--trial-net-host=") or arg.begins_with("--trial-net-client="):
				var args:=arg.get_slice("=",1).split(",")
				trial.start_network_test.call_deferred("host" if arg.begins_with("--trial-net-host=") else "client",int(args[0]),int(args[1]) if args.size()>1 else 2,int(args[2]) if args.size()>2 else -1)
			elif arg.begins_with("--realm-net-client="):
				var args:=arg.get_slice("=",1).split(",")
				if args.size() in [4,5]: trial.start_realm_test.call_deferred(int(args[0]),int(args[1]),int(args[2]),int(args[3]),args.size()==5 and args[4]=="split",args.size()==5 and args[4]=="atlas",args.size()==5 and args[4]=="frontier",args.size()==5 and args[4]=="reservoir",args.size()==5 and args[4]=="social")
			elif arg.begins_with("--realm-capacity-client="):
				var args:=arg.get_slice("=",1).split(",")
				if args.size()==2: trial.start_capacity_test.call_deferred(int(args[0]),int(args[1]))
			elif arg.begins_with("--realm-probe="):
				var args:=arg.get_slice("=",1).split(",")
				if args.size()==2: trial.start_realm_probe.call_deferred(int(args[0]),args[1])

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
		m.emission_energy_multiplier = .68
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
	a.font_size=40
	a.pixel_size=0.0065
	a.visibility_range_end=28.0
	a.visibility_range_end_margin=5.0
	a.modulate=c
	a.outline_size=5
	a.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	return a

func clear_world(crossing:=false):
	if not crossing: stop_camera_drag()
	contracts.clear()
	delve.clear()
	restoration.clear()
	hunts.clear()
	if not crossing: masteries.reset()
	waystone=null
	if crossing:
		for child in world.get_children():
			if child in [hero,cam,continent] or child is WorldEnvironment or child is DirectionalLight3D: continue
			world.remove_child(child)
			child.queue_free()
	else:
		if is_instance_valid(world):
			if is_instance_valid(continent) and continent.get_parent()==world:
				continent.reparent(self,false)
				continent.hide()
			remove_child(world)
			world.queue_free()
		world = Node3D.new()
		add_child(world)
	enemies.clear()
	locked_target=null
	shards.clear()
	obstacles.clear()
	motes.clear()
	citizens.clear()
	caches.clear()
	resource_nodes.clear()
	effects.clear()

func atmosphere(index:int):
	var palette:=RegionArt.palette(index)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode=Environment.BG_SKY
	var sky:=Sky.new()
	var sky_mat:=ProceduralSkyMaterial.new()
	sky_mat.sky_top_color=Color(palette.sky)
	sky_mat.sky_horizon_color=Color(palette.horizon)
	sky_mat.ground_horizon_color=Color(palette.horizon)
	sky_mat.ground_bottom_color=Color(palette.shade)
	sky_mat.sun_angle_max=18
	sky.sky_material=sky_mat
	e.sky=sky
	e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color=Color("#b3c9de")
	e.ambient_light_energy=0.43
	e.fog_enabled=true
	e.fog_light_color=Color(palette.mist)
	e.fog_density=palette.density*.65
	e.fog_sky_affect=.15
	env.environment=e
	world.add_child(env)
	var light := DirectionalLight3D.new()
	world.add_child(light)
	light.rotation_degrees=Vector3(-46,-37,0)
	light.light_color=Color(palette.sun)
	light.light_energy=0.82
	light.shadow_enabled=true
	cam=Camera3D.new()
	world.add_child(cam)
	cam.current=true
	cam.fov=64
	cam.far=220

func preview():
	if not legacy_saves:
		Title.stage(self)
		return
	clear_world()
	atmosphere(0)
	terrain(0)
	hero = actor(Vector3(0,0,14),Color("#8cd6e6"),false)
	cam.position=Vector3(12,12,27)
	cam.look_at(Vector3(0,2,-13))

func ground_surface(n:MeshInstance3D,c:Color,accent:Color,detail:=1.0,paving:=false):
	var m:=ShaderMaterial.new()
	m.shader=preload("res://terrain_surface.gdshader")
	m.set_shader_parameter("base_color",c)
	m.set_shader_parameter("accent",accent)
	m.set_shader_parameter("detail_scale",detail)
	m.set_shader_parameter("paving",paving)
	n.material_override=m

func stone(parent:Node3D,p:Vector3,r:float,c:Color,scale_vec:Vector3)->MeshInstance3D:
	var sphere:=SphereMesh.new()
	sphere.radius=r
	sphere.height=r*2
	sphere.radial_segments=7
	sphere.rings=3
	var a:=mesh(parent,sphere,p,c)
	a.scale=scale_vec
	a.rotation=Vector3(rng.randf_range(-.22,.22),rng.randf_range(0,TAU),rng.randf_range(-.25,.25))
	return a

func tree(parent:Node3D,h:float,c:Color):
	var bark:=Color("#44392e")
	cylinder(parent,Vector3(0,h*.43,0),.14,.32,h*.91,bark)
	for i in range(5):
		var angle:=i*TAU/5+.4
		var d:=Vector3(cos(angle),0,sin(angle))
		var branch:=cylinder(parent,d*.45+Vector3(0,h*.66,0),.05,.10,1.3,bark)
		branch.rotation.z=sin(angle)*.65
		branch.rotation.x=cos(angle)*.65
		var foliage:=stone(parent,d*.75+Vector3(0,h*.77+rng.randf_range(-.2,.3),0),h*.36,c.lightened(rng.randf_range(-.1,.19)),Vector3(1,.64,1))
		foliage.rotation.y=angle
	stone(parent,Vector3(0,h,0),h*.38,c,Vector3(.85,.8,.85))
	for i in range(3):
		var angle:=i*TAU/3
		var root:=box(parent,Vector3(cos(angle)*.38,.09,sin(angle)*.38),Vector3(.18,.18,.72),bark)
		root.rotation.y=-angle

func ruins(parent:Node3D,p:Vector3,c:Color,height:float):
	var n:=node(parent,p)
	box(n,Vector3(0,.18,0),Vector3(2.1,.36,2.1),c.darkened(.22))
	box(n,Vector3(0,.44,0),Vector3(1.7,.22,1.7),c)
	cylinder(n,Vector3(0,height*.5+.5,0),.49,.61,height,c)
	for j in range(4):
		var a:=j*PI*.5
		box(n,Vector3(sin(a)*.51,height*.5+.5,cos(a)*.51),Vector3(.13,height,.13),c.darkened(.2))
	box(n,Vector3(0,height+.5,0),Vector3(1.4,.25,1.4),c.lightened(.15))
	obstacles.append(Vector3(p.x,1,p.z))
	return n

func prop(name:String,parent:Node3D,p:Vector3,scale_factor:=1.0,angle:=0.0)->Node3D:
	var path:="res://assets/props/"+name+".glb"
	if not scene_cache.has(path): scene_cache[path]=load(path)
	var model:Node3D=scene_cache[path].instantiate()
	parent.add_child(model)
	model.position=p
	model.scale=Vector3.ONE*scale_factor
	model.rotation.y=angle
	return model

func local_hub(index:int, hero_model:String):
	obstacles.append_array(continent.get_node("Town"+str(index)).get_meta("colliders"))
	var people:int=FactionArt.REGION_PEOPLE[index]
	# Residents have roles and fixed stations. Only the guard patrols.
	var models_available:Array=["Knight","Rogue_Hooded","Barbarian","Mage"]
	models_available.erase(hero_model)
	var locations:Array=[Vector3(-8,0,39),Vector3(8,0,40),Vector3(-5,0,26),Vector3(8,0,30),Vector3(8,0,44)]
	var roles:Array=["Innkeeper","Quartermaster","Gate Guard","Cartographer","Artisan"]
	for i in range(roles.size()):
		var p:Vector3=locations[i]
		var npc:Node3D=licensed_actor(p,models_available[i%models_available.size()],0.98) if people==0 else FactionArt.create(self,p,people,"Warrior",i%2,i)
		npc.set_meta("people",people)
		npc.rotation.y=PI if i==2 else (-PI/2 if p.x<0 else PI/2)
		var title:String=roles[i]
		var label_node:=floating(npc,Vector3(0,3.14 if people==4 else 2.70,0),title,FRIENDLY)
		label_node.visibility_range_end=23
		label_node.visibility_range_end_margin=2
		var patrol:=i==2
		citizens.append({"n":npc,"home":p,"phase":0.0,"title":title,"patrol":patrol,"role":i,"plate":label_node})
	# Original workbench, anvil and heated crucible give the artisan a recognizable station.
	var bench:=node(world,Vector3(10,0,44))
	for x in [-.75,.75]:
		for z in [-.38,.38]:
			box(bench,Vector3(x,.45,z),Vector3(.18,.9,.18),Color("#644936"))
	box(bench,Vector3(0,.95,0),Vector3(1.9,.25,1.05),Color("#986b44"))
	box(bench,Vector3(-.52,1.18,0),Vector3(.65,.25,.45),Color("#465762"))
	box(bench,Vector3(-.78,1.24,0),Vector3(.45,.12,.3),Color("#788c95"))
	cylinder(bench,Vector3(.55,1.17,0),.22,.31,.28,Color("#343943"))
	ball(bench,Vector3(.55,1.35,0),.17,Color("#ff9b4b"),true)
	obstacles.append(Vector3(10,1.1,44))
	for i in range(2):
		var p:=Vector3(-31.0 if i==0 else 31.0,0,0 if i==0 else -31.0)
		var box_node:=node(world,p)
		prop("relic_chest",box_node,Vector3.ZERO,0.8)
		floating(box_node,Vector3(0,1.5,0),"✦",GOLD)
		box_node.set_meta("cache_id",i)
		if not i in state.get("caches",[]): caches.append(box_node)
		else: box_node.hide()

func terrain(index: int,overland:=false):
	var c:=RegionArt.color(index,"ground")
	if not overland:
		var ground:=box(world,Vector3(0,-.52,0),Vector3(102,1,120),c.darkened(.18))
		ground_surface(ground,c,RegionArt.color(index,"shade"),1.0)
		var water:=PlaneMesh.new()
		water.size=Vector2(250,250)
		water.subdivide_width=60
		water.subdivide_depth=60
		var sea:=mesh(world,water,Vector3(0,-.62,0),Color("#274e68"))
		var wm:=ShaderMaterial.new()
		wm.shader=preload("res://water_surface.gdshader")
		sea.material_override=wm
		# Irregular weathered causeway, bordered by worn stone.
		for j in range(-54,23,2):
			var road:=box(world,Vector3(0,.006,j),Vector3(4.5,.08,2.06),c.lightened(.1))
			ground_surface(road,RegionArt.color(index,"paving"),RegionArt.color(index,"trim").lightened(.26),1.7,true)
			road.rotation.y=0
			for side in [-1,1]:
				if rng.randf()<.7:
					stone(world,Vector3(side*2.45,.12,j),.23,c.darkened(.25),Vector3(1.3,.7,.9))
		RegionArt.vista(self,index)
	else:
		# Preserve the original seeded ecology and gathering sites.
		for j in range(-54,23,2):
			for side in [-1,1]: rng.randf()
	# Protect quest, cache and enemy spawn points from impassable scenery.
	var reserved:Array[Vector2]=[Vector2(-31,0),Vector2(31,-31),Vector2(0,-33)]
	var total:int=L.REGIONS[index].count
	for i in range(total):
		var angle:float=float(i)*TAU/maxi(total,1)
		reserved.append(Vector2(sin(angle)*19,-12+cos(angle)*22))
	for i in range(180):
		var x:=rng.randf_range(-47,47)
		var z:=rng.randf_range(-53,53)
		if abs(x)<6 or z>23 or Vector2(absf(x),z).distance_to(Vector2(18,18))<5 or Vector2(absf(x),z).distance_to(Vector2(19,-9))<5 or Vector2(absf(x),z).distance_to(Vector2(23,-32))<5: continue
		var site:=Vector2(x,z)
		if reserved.any(func(q): return q.distance_to(site)<4.6): continue
		var clear_of_contract:=true
		for field_site in FieldContracts.sites(index):
			if site.distance_to(Vector2(field_site.p.x,field_site.p.z))<FieldContracts.reserve_radius(index):
				clear_of_contract=false
				break
		if not clear_of_contract: continue
		var n:=node(world,Vector3(x,0,z))
		var h:=rng.randf_range(1.4,4.8)
		RegionArt.ecology(self,index,n,h,i,n.position)
	# Ground foliage, beach reeds, crystals and small debris.
	for i in range(200):
		var x:=rng.randf_range(-47,47)
		var z:=rng.randf_range(-53,53)
		if abs(x)<3.6: continue
		if index==2 or index==6:
			var chip:=box(world,Vector3(x,.08,z),Vector3(.28,.13,.42),c.darkened(.45))
			chip.rotation.y=rng.randf_range(0,TAU)
		else:
			for j in range(3):
				var h:=rng.randf_range(.23,.62)
				var b:=cylinder(world,Vector3(x+j*.07,h*.45,z+j*.1),0,.055,h,c.lightened(rng.randf_range(-.18,.13)))
				b.rotation.z=rng.randf_range(-.30,.30)
	# Broken ceremonial archways and a lived-in encampment near the wayfarer.
	var masonry:=c.darkened(.36)
	for side in [-1,1]:
		for j in range(3):
			var x:float=side*(8+j*4)
			var z:float=-40+sin(j)*2
			prop("ruin_pillar",world,Vector3(x,0,z),1.2+j*.15,0)
			obstacles.append(Vector3(x,1.1,z))
		for k in range(3):
			var bx:float=side*(6+k*.75)
			box(world,Vector3(bx,.24,19),Vector3(.64,.48,.65),Color("#544433"))
			box(world,Vector3(bx,.25,19.34),Vector3(.55,.32,.045),Color("#8d7353"))
	var camp:=node(world,Vector3(-6,0,20))
	for j in range(5):
		var a:=j*TAU/5
		stone(camp,Vector3(cos(a)*.64,.13,sin(a)*.64),.20,masonry,Vector3.ONE)
	var fire:=cylinder(camp,Vector3(0,.42,0),0,.3,.8,Color("#ffaf5d"),true)
	var lamp:=OmniLight3D.new()
	camp.add_child(lamp)
	lamp.position=Vector3(0,1.5,0)
	lamp.light_color=Color("#ffc487")
	lamp.light_energy=1.8
	lamp.omni_range=7
	for i in range(48):
		var p:=Vector3(rng.randf_range(-26,26),rng.randf_range(.6,7),rng.randf_range(-47,47))
		var a:=ball(world,p,.025,Color("#e4eac0"),true)
		motes.append({"n":a,"p":p,"phase":rng.randf_range(0,6.28)})

func licensed_actor(p:Vector3,model_name:String,scale_factor:=1.0)->Node3D:
	var n:=node(world,p)
	n.scale=Vector3.ONE*scale_factor
	var path:="res://assets/characters/"+model_name+".glb"
	if not scene_cache.has(path): scene_cache[path]=load(path)
	var model:Node3D=scene_cache[path].instantiate()
	n.add_child(model)
	model.rotation.y=PI
	model.scale=Vector3.ONE*1.02
	var hide_parts:Array=["1H_Sword_Offhand","Badge_Shield","Rectangle_Shield","Spike_Shield","2H_Sword","Spellbook_open","1H_Wand","Knife_Offhand","1H_Crossbow","2H_Crossbow","Throwable","1H_Axe_Offhand","2H_Axe","Mug"]
	for part in hide_parts:
		var obj:=model.find_child(part,true,false)
		if is_instance_valid(obj) and obj is Node3D: obj.hide()
	var ap:=model.find_child("AnimationPlayer",true,false) as AnimationPlayer
	if ap!=null:
		for anim_name in ["Idle","Running_A","Walking_A"]:
			if ap.has_animation(anim_name): ap.get_animation(anim_name).loop_mode=Animation.LOOP_LINEAR
		n.set_meta("anim",ap)
		play_actor(n,"Idle")
	return n

func play_actor(n:Node3D,animation:String,duration:=0.):
	if not is_instance_valid(n): return
	if n.has_meta("anim"):
		var ap:AnimationPlayer=n.get_meta("anim")
		if ap.has_animation(animation):
			if duration>0.:
				ap.stop(true)
				ap.play(animation,.06,ap.get_animation(animation).length/maxf(.1,duration))
				ap.seek(0.,true)
			elif ap.current_animation!=animation: ap.play(animation,.12)

func actor(p:Vector3,c:Color,hostile:bool,boss:=false) -> Node3D:
	var n:=node(world,p)
	var size_factor:=1.6 if boss else 1.0
	n.scale=Vector3.ONE*size_factor
	var dark:=Color("#24313a") if not hostile else Color("#42282d")
	var trim:=Color("#c2a47a") if not hostile else Color("#ab746a")
	var armor:=c.darkened(.28)
	var rig:=node(n,Vector3.ZERO)
	rig.name="Rig"
	# Body silhouette: layered cuirass, tassets, visor, shoulder pauldrons.
	cylinder(rig,Vector3(0,1.11,0),.39,.23,.67,dark)
	var chest:=cylinder(rig,Vector3(0,1.28,-.025),.37,.27,.50,armor)
	chest.scale.z=.72
	box(rig,Vector3(0,1.26,-.25),Vector3(.29,.30,.08),trim)
	box(rig,Vector3(0,.90,0),Vector3(.56,.11,.4),trim)
	box(rig,Vector3(0,.88,-.24),Vector3(.18,.15,.09),c.lightened(.2))
	cylinder(rig,Vector3(0,1.62,0),.13,.16,.20,dark)
	var head:=ball(rig,Vector3(0,1.84,0),.25,armor.lightened(.05))
	head.scale=Vector3(.83,1.14,.9)
	box(rig,Vector3(0,1.82,-.205),Vector3(.34,.07,.06),Color("#ff9786") if hostile else Color("#b4fbff"),true)
	box(rig,Vector3(0,1.97,.02),Vector3(.13,.14,.35),trim)
	for side in [-1,1]:
		var arm:=node(rig,Vector3(side*.43,1.48,0))
		arm.name="ArmL" if side==-1 else "ArmR"
		var shoulder:=ball(arm,Vector3(0,-.04,0),.25,armor)
		shoulder.scale=Vector3(1,.66,1)
		box(arm,Vector3(0,-.19,0),Vector3(.18,.36,.23),dark)
		cylinder(arm,Vector3(0,-.43,0),.15,.12,.29,armor)
		box(arm,Vector3(0,-.59,-.01),Vector3(.19,.17,.19),dark)
		var leg:=node(rig,Vector3(side*.19,.78,0))
		leg.name="LegL" if side==-1 else "LegR"
		cylinder(leg,Vector3(0,-.17,0),.145,.12,.35,dark)
		ball(leg,Vector3(0,-.34,-.015),.15,armor)
		box(leg,Vector3(0,-.49,0),Vector3(.21,.31,.25),armor)
		box(leg,Vector3(0,-.68,-.055),Vector3(.24,.18,.36),dark)
		box(rig,Vector3(side*.29,.76,0),Vector3(.20,.21,.42),armor)
	# Distinct silhouettes: player cape, opponents' helmet horns and boss crown.
	if hostile:
		for side in [-1,1]:
			var horn:=cylinder(rig,Vector3(side*.21,2.07,0),0,.11,.38,trim)
			horn.rotation.z=-side*.35
	else:
		var cape:=box(rig,Vector3(0,.97,.25),Vector3(.66,.96,.045),c.darkened(.5))
		cape.rotation.x=-.13
		box(rig,Vector3(0,1.45,.23),Vector3(.52,.10,.06),trim)
	var right:=rig.get_node("ArmR") as Node3D
	var weapon:=node(right,Vector3(0,-.58,-.13))
	weapon.rotation.x=.40
	cylinder(weapon,Vector3(0,-.15,0),.07,.07,.32,Color("#574b3c"))
	box(weapon,Vector3(0,.045,0),Vector3(.32,.08,.09),trim)
	var blade:=box(weapon,Vector3(0,.50,0),Vector3(.13,.9,.045),Color("#c3d9df"))
	box(weapon,Vector3(0,.49,-.04),Vector3(.045,.86,.03),c.lightened(.55),true)
	cylinder(weapon,Vector3(0,.98,0),0,.065,.18,Color("#d1e2e2"))
	if boss:
		for j in range(4):
			var a:=j*TAU/4
			cylinder(rig,Vector3(cos(a)*.23,2.1,sin(a)*.23),0,.07,.45,trim)
	return n

func start_action(kind:String,duration:float):
	player_action=kind
	attack_anim_duration=duration
	attacking=duration
	if is_instance_valid(hero) and hero.has_meta("anim"):
		var ap:AnimationPlayer=hero.get_meta("anim")
		var clip:String=PlayerActions.clip(kind)
		if ap.has_animation(clip):
			ap.stop(true)
			ap.play(clip,.06,ap.get_animation(clip).length/maxf(.1,duration))
			ap.seek(0.0,true)

func animate_actor(n:Node3D,moving:bool,swinging:bool):
	if n.has_meta("anim"):
		if n==hero and swinging and attacking>0: return
		play_actor(n,"Running_A" if moving else "Idle")
		return
	var rig:=n.get_node_or_null("Rig") as Node3D
	if not is_instance_valid(rig): return
	var right:=rig.get_node("ArmR") as Node3D
	if n.has_meta("authored_people"):
		preload("res://player_gait.gd").pose(n,rig,clock)
	else:
		var step:=sin(clock*9)*.55 if moving else 0.0
		rig.position.y=abs(sin(clock*9))*.045 if moving else sin(clock*2)*.018
		(rig.get_node("LegL") as Node3D).rotation.x=step
		(rig.get_node("LegR") as Node3D).rotation.x=-step
		var left:=rig.get_node("ArmL") as Node3D
		left.rotation=Vector3(-step*.65,0,0)
		right.rotation=Vector3(step*.65,0,0)
		rig.rotation=Vector3.ZERO
	if swinging:
		if n==hero:
			var phase:=clampf(1.0-attacking/maxf(.1,attack_anim_duration),0.0,1.0)
			PlayerActions.pose(rig,player_action,phase)
		else: right.rotation.x=-1.65

func mount_land(index:int):
	if not is_instance_valid(continent):
		var scene:=world
		continent=node(scene,Vector3.ZERO)
		continent.name="Windreach"
		world=continent
		Plaza.create(self,true)
		world=node(continent,TrialSim.VERGE)
		TrialRuntime.Wilds.create(self)
		world=scene
	elif continent.get_parent()!=world:
		continent.reparent(world,false)
		continent.show()
	continent.position= -Land.SITES[index]

func in_wilderness()->bool:
	return not delve.active and (absf(hero.position.x)>50 or absf(hero.position.z)>58)

func outdoor_point()->Vector3:
	return Land.SITES[int(state.region)]+hero.position

func clear_sightline(eye:Vector3)->Vector3:
	var focus:=hero.position+Vector3.UP*1.25
	for j in range(1,7):
		var ratio:=j/6.
		var sample:=focus.lerp(eye,ratio)
		var surface:=Reach.height_at(sample+Land.SITES[state.region])
		eye.y+=maxf(0.,surface+.65-sample.y)/ratio
	return eye

func place_outdoors(point:Vector3,yaw:float):
	var p:=Land.bound(point)
	hero.position=p-Land.SITES[int(state.region)]
	hero.position.y=Reach.height_at(p)
	nav=hero.position
	camera_yaw=yaw
	cam.position=clear_sightline(hero.position+Vector3(1.35,camera_pitch,camera_dist).rotated(Vector3.UP,yaw))
	cam.look_at(hero.position+Vector3(.30,1.4,-1.7).rotated(Vector3.UP,yaw))

func overland_step():
	var p:=outdoor_point()
	var current:=int(state.region)
	hero.position.y=Reach.height_at(p)
	var next:=Land.Sites.nearby(p)
	if next<0 or next==current: return
	RegionProgress.discover(state,next)
	if not RegionProgress.move_to(state,next): return
	# Rebase the existing hero and camera together. Do not run the spawn,
	# heal or cooldown reset path when walking across a watershed.
	var offset:Vector3=Land.SITES[current]-Land.SITES[next]
	hero.position+=offset
	cam.position+=offset
	make_region(next,false,true)
	if Land.apron(p)>12: say("Entering "+Land.NAMES[next],2.8)
	else: message_time=0

func make_region(index: int,arrival:=false,crossing:=false,defer_save:=false):
	RegionProgress.initialize(state)
	RegionProgress.discover(state,index)
	if not crossing:
		personal_map=TrialRuntime.World.Survey.new()
		previous_rank= -1
		if state.has("exploration"): personal_map.restore(state.exploration)
	clear_world(crossing)
	rng.seed=2011+index
	var r: Dictionary=L.REGIONS[index]
	if not crossing: atmosphere(index)
	mount_land(index)
	terrain(index,true)
	var spawn:=WaystoneArt.ARRIVAL if arrival else Vector3(0,0,43)
	var hero_models:Dictionary={"Warrior":"Knight","Mage":"Mage","Rogue":"Rogue_Hooded","Cleric":"Mage","Custom":"Knight"}
	var character_model:String=hero_models.get(build,"Knight")
	if not crossing:
		hero=licensed_actor(spawn,character_model,1.08) if faction==0 else FactionArt.create(self,spawn,faction,Progression.signature_class(build,stats),sub)
		hero.set_meta("people",faction)
		Feedback.mark_local(hero)
	local_hub(index,character_model)
	waystone=WaystoneArt.create(self,index)
	contracts.spawn(index,character_model)
	nav=hero.position
	if not crossing: ring(hero,Vector3(0,.09,0),.81 if faction==2 else .72,Color("#7df5ff"))
	# Regional guide is distinct from the player and wears a gold quest marker.
	var local_people:int=FactionArt.REGION_PEOPLE[index]
	guide=actor(Vector3(-2.7,0,39.8),Color("#9ba88a"),false) if local_people==0 else FactionArt.create(self,Vector3(-2.7,0,39.8),local_people,"Cleric",1,5)
	guide.set_meta("people",local_people)
	guide.rotation.y=PI+.5
	guide_plate=floating(guide,Vector3(0,3.14 if local_people==4 else 2.8,0),"!  "+r.npc,Color("#ffd56b"))
	guide_plate.visibility_range_end=28
	guide_plate.pixel_size=.0048
	if guide_seen(): guide_plate.text=r.npc
	var quest_marker:=node(guide,Vector3(0,3.70,0))
	var quest_gem:=box(quest_marker,Vector3.ZERO,Vector3(.16,.28,.16),GOLD,true)
	quest_gem.rotation.z=PI/4
	target_marker=ring(world,Vector3(0,-5,0),.9,HOSTILE)
	target_marker.hide()
	# Memory shrines conclude a story locally. They never control travel.
	gate=node(world,Vector3([0,-31,27,-24,32,-37,0][index],0,-51))
	var glow:=RegionArt.color(index,"light")
	cylinder(gate,Vector3.UP*.24,1.5,2,.48,Color("#394257"))
	for side in [-1,1]:
		var stone:=cylinder(gate,Vector3(side*1.4,1.7,0),.1,.54,3.8,Color("#435467"))
		stone.rotation.z=-side*.24
	RegionArt.gem(self,gate,Vector3.UP*2.7,.77,2.5,glow)
	ring(gate,Vector3.UP*.51,1.5,glow)
	floating(gate,Vector3(0,4.5,0),"Memory shrine" if index<6 else "THE CORE",GOLD).visibility_range_end=26
	var coords: Array = [Vector3(-18,0,18),Vector3(19,0,-9),Vector3(-23,0,-32)]
	if index%2==1:
		for k in range(coords.size()): coords[k].x=-coords[k].x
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
	for i in range(total):
		if i in state.defeated: continue
		var angle:float=float(i)*TAU/maxi(total,1)
		var p:=Vector3(sin(angle)*19,0,-12+cos(angle)*22)
		if index==6: p=Vector3(0,0,-33)
		var profile:=EnemyCombat.profile(index,i)
		# Fixed local threats. Advancing a weapon still helps on a return trip.
		var health:float=[148.,196.,238.,288.,340.,396.,1020.][index]
		var enemy_name:String=r.enemy if index==6 else r.enemy+" • "+profile.role
		spawn_enemy(profile,p,health,enemy_name,false,i)
	var resource_positions:=resource_sites(index)
	spawn_resources(index,resource_positions)
	hunts.spawn(index)
	delve.spawn_entrance(index)
	restoration.spawn(index,resource_positions)
	if not crossing:
		reset_region_player()
		say("Speak to the marked guide" if not guide_seen() else "Explore freely  •  M for the map",4)
	if not defer_save: save_game()

func make_delve():
	clear_world()
	guide=null
	gate=null
	guide_plate=null
	atmosphere(0)
	var models={"Warrior":"Knight","Mage":"Mage","Rogue":"Rogue_Hooded","Cleric":"Mage","Custom":"Knight"}
	var spawn:=Vector3(0,0,40)
	hero=licensed_actor(spawn,models.get(build,"Knight"),1.08) if faction==0 else FactionArt.create(self,spawn,faction,Progression.signature_class(build,stats),sub)
	hero.set_meta("people",faction)
	Feedback.mark_local(hero)
	nav=hero.position
	ring(hero,Vector3(0,.09,0),.81 if faction==2 else .72,Color("#7df5ff"))
	target_marker=ring(world,Vector3(0,-5,0),.9,HOSTILE)
	target_marker.hide()
	delve.build()
	reset_region_player()
	say("Echo Vault • clear the flooded approach",4)

func reset_region_player():
	hp=max_hp()
	hero.set_meta("shown_hp",Vector2(hp,hp))
	energy=100
	tonic_cd=0
	cooldown=0
	power_cd=0
	heal_cd=0
	dash_cd=0
	signature_cd=0
	ward_time=0
	invuln=0
	camera_yaw=0
	attacking=0.0
	player_action="strike_a"
	basic_variant=false
	cam.position=hero.position+Vector3(1.35,camera_pitch,camera_dist)
	cam.look_at(hero.position+Vector3(.30,1.3,-2.0))
	active=true
	status="play"
	show_hud()

func spawn_enemy(profile:Dictionary,p:Vector3,health:float,enemy_name:String,contract_foe:=false,campaign_id:=-1,hunt_id:=-1,delve_id:=-1)->Dictionary:
	var e:=EnemyArt.create(self,p,profile)
	e.rotation.y=PI
	var plate:=floating(e,Vector3(0,profile.plate,0),enemy_name,HOSTILE)
	plate.pixel_size=.0043
	plate.visibility_range_end=23.0
	e.set_meta("enemy_name",enemy_name)
	e.set_meta("contract_foe",contract_foe)
	var record:Dictionary={"n":e,"hp":health,"max":health,"cd":rng.randf_range(.3,1),"origin":p,
		"wind":0.0,"cast":{},"warning":null,"profile":profile,"sequence":0,"strike":0.0,"returning":false,"contract_foe":contract_foe,"campaign_id":campaign_id,"hunt_id":hunt_id,"delve_id":delve_id}
	enemies.append(record)
	return record

func valid_resource_site(p:Vector3,prior:Array[Vector3],index:int)->bool:
	if abs(p.x)<5 or abs(p.x)>40 or p.z< -44 or p.z>18: return false
	for field_site in FieldContracts.sites(index):
		if p.distance_to(field_site.p)<FieldContracts.reserve_radius(index): return false
	for ob in obstacles:
		if Vector2(p.x-ob.x,p.z-ob.z).length()<ob.y+1.75: return false
	for q in prior:
		if p.distance_to(q)<6: return false
	var objectives:Array=[Vector3(-31,0,0),Vector3(31,0,-31),Vector3(-18,0,18),Vector3(19,0,-9),Vector3(-23,0,-32)]
	if index%2==1:
		objectives=[Vector3(-31,0,0),Vector3(31,0,-31),Vector3(18,0,18),Vector3(-19,0,-9),Vector3(23,0,-32)]
	for q in objectives:
		if p.distance_to(q)<4.5: return false
	for j in range(L.REGIONS[index].count):
		var a:=float(j)*TAU/float(L.REGIONS[index].count)
		var q:=Vector3(sin(a)*19,0,-12+cos(a)*22) if index!=6 else Vector3(0,0,-33)
		if p.distance_to(q)<4.5: return false
	return true

func resource_sites(index:int)->Array[Vector3]:
	# Every site keeps its identity after a reload; its location depends only on terrain and region.
	var result:Array[Vector3]=[]
	var seed_rng:=RandomNumberGenerator.new()
	seed_rng.seed=8199+index*7919
	for id in range(Crafting.NODE_COUNT):
		var side:=1.0 if id%2==0 else -1.0
		var z:=14.0-float(id/3)*16.0
		var found:=false
		for attempt in range(400):
			var p:=Vector3(side*seed_rng.randf_range(6,30),0,clampf(z+seed_rng.randf_range(-8,8),-43,18))
			if attempt>70: p=Vector3(seed_rng.randf_range(-40,40),0,seed_rng.randf_range(-44,18))
			if valid_resource_site(p,result,index):
				result.append(p)
				found=true
				break
		if not found:
			push_error("Resource site generation failed for region %d, site %d"%[index,id])
			break
	return result

func resource_color(kind:String)->Color:
	return Color("#e8a56a") if kind=="ore" else Color("#8de3a3") if kind=="herb" else Color("#b6a1ff")

func spawn_resources(index:int,positions:Array[Vector3]):
	var taken:=Crafting.gathered(state,index)
	for id in range(positions.size()):
		if id in taken: continue
		var kind:=Crafting.kind(id)
		var col:=resource_color(kind)
		var n:=node(world,positions[id])
		# Small original resource silhouettes, distinguishable without text.
		if kind=="ore":
			var rock:=ball(n,Vector3(0,.35,0),.55,Color("#4f5960"))
			rock.scale=Vector3(1.4,.67,1.0)
			for j in range(4):
				var vein:=box(n,Vector3(cos(j*1.7)*.37,.54,sin(j*1.7)*.29),Vector3(.23,.13,.24),col)
				vein.rotation=Vector3(.4,j*.9,.3)
		elif kind=="herb":
			for j in range(5):
				var d:=Vector3(cos(j*TAU/5),0,sin(j*TAU/5))
				cylinder(n,Vector3(d.x*.23,.28,d.z*.23),.035,.055,.56,Color("#456d36"))
				var leaf:=ball(n,Vector3(d.x*.35,.43,d.z*.35),.24,col)
				leaf.scale=Vector3(1.25,.40,.75)
				leaf.rotation.y=j*TAU/5
				ball(n,Vector3(d.x*.23,.63,d.z*.23),.115,Color("#f5d59a"))
		else:
			var base:=ball(n,Vector3(0,.16,0),.48,Color("#34334d"))
			base.scale.y=.4
			for j in range(3):
				var d:=Vector3(cos(j*TAU/3)*.28,.45,sin(j*TAU/3)*.28)
				var gem:=box(n,d,Vector3(.26,.65+float(j)*.12,.26),col,true)
				gem.rotation=Vector3(.16*j,j*.7,.22*(j-1))
		ring(n,Vector3(0,.06,0),.75,col)
		var plate:=floating(n,Vector3(0,1.18,0),Crafting.MATERIAL_NAMES[kind],col)
		plate.visibility_range_end=12
		plate.visibility_range_end_margin=2
		resource_nodes.append({"n":n,"id":id,"kind":kind})

func gather_resource(i:int)->bool:
	if not active or i<0 or i>=resource_nodes.size(): return false
	var r:=resource_nodes[i]
	if hero.position.distance_to(r.n.position)>2.6: return false
	if not Crafting.gather(state,int(state.region),int(r.id)): return false
	r.n.queue_free()
	resource_nodes.remove_at(i)
	start_action("gather",.58)
	say("Gathered 2 × "+Crafting.MATERIAL_NAMES[r.kind],2.7)
	award_xp(7)
	tone(485,.2)
	save_game()
	return true

func material_summary()->String:
	return "  •  ".join(["Ore %d"%Crafting.count(state,"ore"),"Dawnleaf %d"%Crafting.count(state,"herb"),"Quartz %d"%Crafting.count(state,"crystal"),"Tonics %d"%Crafting.tonic_count(state)])

func craft_at_workshop(id:String)->bool:
	# Only a nearby artisan can perform a recipe, including direct UI callbacks.
	var near:=false
	for c in citizens:
		if c.role==4 and hero.position.distance_to(c.n.position)<3.0: near=true
	if not near: return false
	if not Crafting.craft(state,id,int(state.region)): return false
	say("Crafted "+Crafting.recipe(id,int(state.region)).name,3)
	award_xp(15 if id!="tonic" else 8)
	save_game()
	tone(620,.23)
	return true

func workshop_menu():
	var discount:=Crafting.restoration_discount(state,int(state.region))
	var v:=menu("Artisan • crafting","Restored depot: 2 gold off each recipe at this workshop." if discount>0 else "Gather materials in the wilderness and craft gear suited to this region.",840,true)
	label(v,material_summary()+"  •  %d gold"%state.gold,18,GOLD)
	for bp in Crafting.BLUEPRINTS:
		var recipe:=Crafting.recipe(bp.id,int(state.region),discount)
		var parts:PackedStringArray=[]
		for k in recipe.cost: parts.append("%d %s"%[recipe.cost[k],Crafting.MATERIAL_NAMES[k]])
		var row:=HBoxContainer.new()
		v.add_child(row)
		var details:=VBoxContainer.new()
		details.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		row.add_child(details)
		label(details,recipe.name+("    +%d %s"%[recipe.power,recipe.slot] if recipe.slot!="" else "    Restores 55 health"),19,Color("#d3b8f6"))
		label(details,", ".join(parts)+"  •  %d gold"%recipe.fee,14,Color("#a5b9c5"))
		var reason:=Crafting.blocked_reason(state,recipe)
		var b:=button(row,"Craft" if reason.is_empty() else reason,func():
			if craft_at_workshop(bp.id): workshop_menu())
		b.custom_minimum_size.x=155
		b.disabled=not reason.is_empty()
	button(v,"Equipment & pack",gear_menu)
	button(v,"Settlement restoration",restoration.menu)
	button(v,"Return",close_menu)

func claim_survey()->bool:
	var near:=false
	for c in citizens:
		if c.role==3 and hero.position.distance_to(c.n.position)<3.0: near=true
	if not near or not Crafting.claim_survey(state,int(state.region)): return false
	say("Survey complete • gold and XP",3)
	award_xp(45+int(state.region)*10)
	save_game()
	return true

func cartographer_menu():
	var done:=Crafting.survey_done(state,int(state.region))
	var ready:=Crafting.survey_ready(state,int(state.region))
	var v:=menu("Cartographer • Wilderness survey","Optional fieldwork: discover an ore deposit, a Dawnleaf plant, and an Echo Quartz cluster in this region.",760,true)
	var seen:=Crafting.gathered(state,int(state.region))
	for kind in Crafting.MATERIALS:
		var discovered:=false
		for id in seen:
			if Crafting.kind(int(id))==kind: discovered=true
		label(v,("✓  " if discovered else "◇  ")+Crafting.MATERIAL_NAMES[kind],18,FRIENDLY if discovered else Color.WHITE)
	label(v,"Reward: %d gold and %d XP. You keep the materials."%[18+int(state.region)*5,45+int(state.region)*10],17,GOLD)
	var b:=button(v,"Survey completed" if done else "Claim survey reward" if ready else "Discover all three resources",func():
		if claim_survey(): cartographer_menu())
	b.disabled=done or not ready
	if hunts.available(): button(v,"Wilderness hunts",hunts.menu)
	button(v,"Settlement restoration",restoration.menu)
	button(v,"Campaign journal",journal)
	button(v,"Return",close_menu)

func use_tonic():
	if not active or tonic_cd>0: return
	if Crafting.tonic_count(state)<=0:
		say("No tonics • craft more at the artisan",2)
		return
	if hp>=max_hp():
		say("Already at full health",1.6)
		return
	state.tonics=Crafting.tonic_count(state)-1
	hp=minf(max_hp(),hp+55)
	tonic_cd=12
	start_action("tonic",.60)
	SkillFX.restoration(self,hero.position,"tonic")
	tone(680,.2)
	say("Dawnleaf tonic • health restored",2)
	save_game()

func gear_bonus(slot:String)->float:
	var equipped:Dictionary=state.get("equipped",{})
	return float(equipped.get(slot,{}).get("power",0))

func max_hp()->float:
	return 95.0+float(stats[2]-8)*9+float(state.get("level",1)-1)*9+gear_bonus("Armor")*3+10*talent_rank("ward")

func talent_rank(id:String)->int:
	return Progression.rank(state,id)

func signature()->Dictionary:
	return Progression.SIGNATURES[Progression.signature_class(build,stats)]

func award_xp(amount:int):
	var old_level:int=int(state.level)
	var levels:=Progression.add_xp(state,amount)
	if levels>0:
		hp=max_hp()
		energy=100
		var unlocks:PackedStringArray=[]
		if old_level<2 and state.level>=2: unlocks.append("4")
		if old_level<3 and state.level>=3: unlocks.append("6")
		if old_level<5 and state.level>=5: unlocks.append("7")
		say("Level %d! New ability %s • K details"%[state.level,", ".join(unlocks)] if not unlocks.is_empty() else "Level %d! Talent point available (K)"%state.level,4)
		tone(780,.32)

func talents_menu():
	var v:=menu("Soul talents","Earn one point with every level. Choose how your reincarnate grows.",800,true,"talents")
	label(v,"Available points: %d   •   Level %d"%[Progression.points(state),state.level],18,GOLD)
	var sig:=signature()
	label(v,"%s • %s"%[sig.name,"Unlocked (4)" if state.level>=2 else "Unlocks at level 2"],19,GOLD)
	label(v,sig.description,16)
	for t in Progression.TALENTS:
		var row:=HBoxContainer.new()
		v.add_child(row)
		var title:=label(row,"%s   %d / %d  —  %s"%[t.name,talent_rank(t.id),t.cap,t.description],15)
		title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		var learn:=button(row,"+ Train",func():
			if Progression.train(state,t.id):
				hp=minf(hp,max_hp())
				save_game()
				talents_menu())
		learn.disabled=Progression.points(state)==0 or talent_rank(t.id)>=int(t.cap)
	button(v,"Class abilities • levels 2, 3 and 5",masteries.menu)
	button(v,"Return to game",close_menu)

func gain_gear():
	var bag:Array=state.get("inventory",[])
	var slot:String=GEAR_SLOTS[(int(state.kills)+int(state.region))%GEAR_SLOTS.size()]
	var prefix:Array=["Shoreforged","Gaian","Relayspun","Duskweave","Astral","Mitpal","Prime"]
	var quality:="Rare" if state.kills==L.REGIONS[state.region].count else "Uncommon" if state.kills%3==0 else "Common"
	var power:int=2+int(state.region)*3+(3 if quality=="Rare" else 1 if quality=="Uncommon" else 0)
	var item:Dictionary={"name":prefix[state.region]+" "+({"Weapon":"Edge","Armor":"Guard","Focus":"Sigil"}[slot]),"slot":slot,"power":power,"quality":quality}
	if bag.size()>=50:
		state.gold+=power*3
		say("Pack full • salvaged item into gold",3)
	else:
		bag.append(item)
		state.inventory=bag
		say("Loot: "+item.name+" • "+quality,3)

func gear_menu():
	var v:=menu("Equipment & pack","Choose equipment to shape your build. Items remain in the pack when you swap.",790,true,"pack")
	var e:Dictionary=state.get("equipped",{})
	for slot in GEAR_SLOTS:
		var item:Dictionary=e.get(slot,{})
		label(v,slot+"  •  "+str(item.get("name","Unassigned"))+"  •  +"+str(item.get("power",0)),17,GOLD)
	var bag:Array=state.get("inventory",[])
	label(v,material_summary(),15,Color("#a5d2b5"))
	if bag.is_empty(): label(v,"Collect equipment from defeated guardians and exploration caches.",18)
	var scroll:=ScrollContainer.new()
	scroll.custom_minimum_size=Vector2(0,230)
	v.add_child(scroll)
	var list:=VBoxContainer.new()
	list.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	for i in range(bag.size()-1,-1,-1):
		var item:Dictionary=bag[i]
		var row:=HBoxContainer.new()
		list.add_child(row)
		var l:=label(row,"%s  |  %s  |  +%d"%[item.name,item.quality,item.power],16,Color("#d3b8f6") if item.quality=="Crafted" else Color("#b6d9ff") if item.quality=="Rare" else Color("#acd4ad") if item.quality=="Uncommon" else Color.WHITE)
		l.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		button(row,"Equip",func():
			var current:Dictionary=state.get("equipped",{})
			var previous:Dictionary=current.get(item.slot,{})
			current[item.slot]=item
			bag.remove_at(i)
			if not previous.is_empty(): bag.append(previous)
			state.equipped=current
			state.inventory=bag
			hp=minf(hp,max_hp())
			save_game()
			gear_menu())
		button(row,"Sell",func():
			bag.remove_at(i)
			state.inventory=bag
			state.gold+=int(item.power)*3
			save_game()
			gear_menu())
	button(v,"Return",close_menu)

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

# Original short mineral strike and shimmering collection chime.
# PCM generated here, no imported recording or external license.
func gather_sound():
	if volume<=0: return
	var rate:=22050
	var count:=int(rate*.82)
	var data:=PackedByteArray()
	data.resize(count*2)
	for i in range(count):
		var t:=float(i)/rate
		var impact:=(sin(TAU*185.*t)+.5*sin(TAU*1183.*t))*exp(-t*36.)*.36
		var delay:=maxf(0.,t-.18)
		var chime:=(sin(TAU*660.*delay)+.65*sin(TAU*990.*delay)+.3*sin(TAU*1320.*delay))*exp(-delay*7.)*.28 if t>=.18 else 0.
		data.encode_s16(i*2,int(clampf((impact+chime)*volume,-1.,1.)*28000.))
	var a:=AudioStreamWAV.new()
	a.format=AudioStreamWAV.FORMAT_16_BITS
	a.mix_rate=rate
	a.data=data
	sfx.stream=a
	sfx.play()

func _process(dt):
	clock+=dt
	if is_instance_valid(trial) and trial.running: return
	if not is_instance_valid(world): return
	for m in motes:
		m.n.position=m.p+Vector3(sin(clock*.5+m.phase)*.35,sin(clock+m.phase)*.24,cos(clock*.45+m.phase)*.3)
	if is_instance_valid(waystone):
		waystone.get_node("Orbit").rotation.y=clock*.55
		waystone.get_node("Core").position.y=2.55+sin(clock*1.4)*.10
	if not active:
		if status=="menu" and world.has_node("Meridian"):
			world.get_node("Meridian").rotation.z=clock*.036
		return
	for citizen in citizens:
		if not citizen.patrol: continue
		var q:Vector3=citizen.home+Vector3(sin(clock*.28)*1.3,0,1.2+cos(clock*.28)*1.2)
		var npc:Node3D=citizen.n
		var v:Vector3=q-npc.position
		if v.length()>.1: npc.rotation.y=atan2(-v.x,-v.z)
		npc.position=npc.position.move_toward(q,dt*1.4)
		animate_actor(npc,v.length()>.10,false)
	cooldown=maxf(0,cooldown-dt)
	power_cd=maxf(0,power_cd-dt)
	heal_cd=maxf(0,heal_cd-dt)
	dash_cd=maxf(0,dash_cd-dt)
	tonic_cd=maxf(0,tonic_cd-dt)
	signature_cd=maxf(0,signature_cd-dt)
	ward_time=maxf(0,ward_time-dt)
	invuln=maxf(0,invuln-dt)
	message_time=maxf(0,message_time-dt)
	energy=minf(100,energy+dt*(9+3*talent_rank("flow")))
	var dir:=Vector3(float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT))-float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)),0,float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN))-float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)))
	if dir.length()>0:
		dir=dir.normalized().rotated(Vector3.UP,camera_yaw)
		hero.rotation.y=lerp_angle(hero.rotation.y,atan2(-dir.x,-dir.z),minf(1,dt*14))
	var velocity:=dir*(5.1+float(stats[1]-8)*.18)*(1+.06*talent_rank("stride"))
	if not delve.active: velocity=Land.Wild.River.velocity(outdoor_point(),velocity)
	if velocity.length_squared()>.0001:
		hero.position=safe_position(hero.position+velocity*dt,hero.position)
		nav=hero.position
	if not delve.active:
		overland_step()
		survey_journey()
	if hero.position.z<=SAFE_EDGE and message.begins_with("Safe settlement"): message_time=0
	if is_instance_valid(locked_target) and (hero.position.distance_to(locked_target.position)>27.0 or hero.position.z>SAFE_EDGE):
		locked_target=null
	var offset:=Vector3(1.35,camera_pitch,camera_dist).rotated(Vector3.UP,camera_yaw)
	var desired_camera:Vector3=hero.position+offset
	if delve.active and (absf(desired_camera.x)>12.65 or absf(desired_camera.z)>49):
		desired_camera.x=clampf(desired_camera.x,-12.65,12.65)
		desired_camera.z=clampf(desired_camera.z,-49,49)
		desired_camera.y=maxf(desired_camera.y,5.1)
	if not delve.active:
		desired_camera=clear_sightline(desired_camera)
	cam.position=cam.position.lerp(desired_camera,minf(1,dt*8))
	cam.look_at(hero.position+Vector3(.30,1.4,-1.7).rotated(Vector3.UP,camera_yaw))
	attacking=maxf(0,attacking-dt)
	animate_actor(hero,dir.length()>0,attacking>0)
	if Input.is_physical_key_pressed(KEY_SPACE) and cooldown<=0: attack(false)
	for s in shards:
		s.rotation.y+=dt*.8
	contracts.update(dt)
	delve.update(dt)
	masteries.update(dt)
	for e in enemies:
		update_enemy(e,dt)
	if is_instance_valid(target_marker):
		target_marker.visible=is_instance_valid(locked_target)
		if target_marker.visible:
			target_marker.position=locked_target.position+Vector3(0,.10,0)
			var radius:float=locked_target.get_meta("target_radius",.9)
			target_marker.scale=Vector3(radius/.9,.65,radius/.9)
	for i in range(effects.size()-1,-1,-1):
		var e:=effects[i]
		e.t-=dt
		if e.t<=0:
			e.n.queue_free()
			effects.remove_at(i)
	Feedback.sample(self,hero,Vector2(hp,max_hp()),false)
	if hp<=0:
		die()
		return
	update_hud()

# Combat warnings are committed at cast start and cannot home in or change shape.
func begin_enemy_cast(e:Dictionary,kind:String):
	cancel_enemy_cast(e)
	var a:Node3D=e.n
	var enraged:bool=e.profile.id in ["warden","vault"] and e.hp<=e.max*.5
	e.cast=EnemyCombat.cast(kind,a.position,hero.position,enraged)
	e.wind=e.cast.duration
	e.warning=EnemyCombat.warning(self,e.cast)
	e.sequence=int(e.sequence)+1
	e.cd=e.wind+float(e.cast.recover)*(.80 if enraged else 1.0)
	a.rotation.y=atan2(-e.cast.dir.x,-e.cast.dir.z)
	EnemyArt.animate(a,clock,"wind",.0)
	CreatureFeedback.warn(self,a)

func cancel_enemy_cast(e:Dictionary):
	if is_instance_valid(e.get("warning")):
		var marker:MeshInstance3D=e.warning
		marker.hide()
		marker.queue_free()
	e.warning=null
	e.wind=0.0
	e.cast={}

func cast_impact(data:Dictionary):
	if data.shape=="circle":
		flash(data.center,float(data.radius),Color("#ffad73"),.24)
	else:
		var ray:=box(world,data.center+Vector3(0,.30,0),Vector3(float(data.width)*.24,.29,float(data.length)),Color("#ff875f"),true)
		ray.rotation.y=atan2(-data.dir.x,-data.dir.z)
		effects.append({"n":ray,"t":.23})

func advance_enemy_cast(e:Dictionary,dt:float):
	if e.cast.is_empty(): return
	e.wind=maxf(0,float(e.wind)-dt)
	var data:Dictionary=e.cast
	var progress:float=1.0-float(e.wind)/float(data.duration)
	EnemyCombat.warning_progress(e.warning,progress)
	EnemyArt.animate(e.n,clock,"wind",progress)
	if e.wind>0: return
	# The hit test uses exactly the same frozen origin, dimensions and heading as the warning.
	if hero.position.z<=SAFE_EDGE and EnemyCombat.contains(data,hero.position):
		if invuln>0:
			say("Dodged "+str(data.name),1.25)
		else:
			var boss:bool=e.profile.id=="warden"
			var base:=maxf(3,9+int(state.region)*1.5-float(stats[2]-8)*.4-gear_bonus("Armor")*.18)+(12 if boss else 5 if e.profile.id=="vault" else 0)
			hp=maxf(0,hp-masteries.incoming(base*float(data.damage)*(1.0-.05*talent_rank("ward"))*(.35 if ward_time>0 else 1.0)))
			tone(92)
			say(str(data.name)+" hit • move out of the warning",1.6)
	cast_impact(data)
	if data.get("dash",false):
		# Leap down the declared lane; obstacles and the safe boundary may stop the creature.
		var a:Node3D=e.n
		var travel:=minf(float(data.length)-.8,data.origin.distance_to(data.target))
		for j in range(int(ceil(travel/.35))):
			var next:Vector3=a.position+data.dir*minf(.35,travel-float(j)*.35)
			if next.z>SAFE_EDGE-2 or next.distance_to(e.origin)>18.0: break
			var safe:=safe_position(next,a.position)
			if safe==a.position: break
			a.position=safe
	cancel_enemy_cast(e)
	e.strike=.25
	EnemyArt.animate(e.n,clock,"strike")

func enemy_move(e:Dictionary,target:Vector3,amount:float)->bool:
	var a:Node3D=e.n
	var direction:=target-a.position
	direction.y=0
	var distance:=direction.length()
	if distance<.035: return false
	direction=direction.normalized()
	var step:=minf(distance,amount)
	# Local steering avoids scenery and stops enemies at the settlement boundary.
	for angle in [0.0,.48,-.48,.95,-.95,1.42,-1.42]:
		var heading:=direction.rotated(Vector3.UP,float(angle))
		var candidate:Vector3=a.position+heading*step
		if candidate.z>SAFE_EDGE-2.0: continue
		if candidate.distance_to(e.origin)>18.0 and not e.returning: continue
		var safe:=safe_position(candidate,a.position)
		if safe.distance_squared_to(a.position)<.000001: continue
		a.position=safe
		a.rotation.y=atan2(-heading.x,-heading.z)
		return true
	return false

func patrol_hunter(e:Dictionary,dt:float):
	# Marked wilderness foes wander short loops only while unengaged. A
	# committed combat encounter still uses the usual leash and telegraphs.
	var step:int=int(e.get("patrol_step",0))
	var angle:=float(step)*PI*.5+float(e.hunt_id)*.87
	var target:Vector3=e.origin+Vector3(cos(angle)*2.4,0,sin(angle)*2.4)
	if e.n.position.distance_to(e.origin)>4.0: target=e.origin
	var moving:=enemy_move(e,target,minf(dt,.1)*float(e.profile.speed)*.35)
	if not moving or e.n.position.distance_to(target)<.25:
		e.patrol_step=(step+1)%4
	EnemyArt.animate(e.n,clock,"move" if moving else "idle")

func update_enemy(e:Dictionary,dt:float):
	var a:Node3D=e.n
	var distance:=hero.position.distance_to(a.position)
	e.cd=maxf(0,float(e.cd)-dt)
	e.strike=maxf(0,float(e.strike)-dt)
	var hunter:=int(e.get("hunt_id",-1))>=0
	if hunter and not e.get("hunt_engaged",false) and (hero.position.z>SAFE_EDGE or distance>=16.0):
		patrol_hunter(e,dt)
		return
	if hunter: e.hunt_engaged=true
	if hero.position.z>SAFE_EDGE or a.position.distance_to(e.origin)>17.8 or distance>19.0:
		e.returning=true
	if e.returning:
		cancel_enemy_cast(e)
		var moving:=enemy_move(e,e.origin,minf(dt,.10)*3.5) if a.position.distance_to(e.origin)>.20 else false
		if a.position.distance_to(e.origin)<=.20 and (hunter or hero.position.z<=SAFE_EDGE):
			e.returning=false
			if hunter: e.hunt_engaged=false
			e.cd=maxf(e.cd,.48)
		EnemyArt.animate(a,clock,"move" if moving else "idle")
		return
	if not e.cast.is_empty():
		advance_enemy_cast(e,dt)
		return
	if e.strike>0:
		EnemyArt.animate(a,clock,"strike")
		return
	var kind:=EnemyCombat.attack_for(e,distance)
	var attack_data:Dictionary=EnemyCombat.ATTACKS[kind]
	var attack_range:float=attack_data.range
	if e.cd<=0 and distance<=attack_range:
		begin_enemy_cast(e,kind)
		return
	var moving:=false
	if distance<16.0 and distance>attack_range*.80:
		moving=enemy_move(e,hero.position,float(e.profile.speed)*minf(dt,.10)*masteries.slow_factor(e))
	elif distance<2.3 and e.cd>.35 and e.profile.id in ["relay","astral"] and attack_range>7.0 and a.position.distance_to(e.origin)<13.0:
		var away:Vector3=(a.position-hero.position).normalized()
		moving=enemy_move(e,a.position+away*2,float(e.profile.speed)*.44*minf(dt,.10)*masteries.slow_factor(e))
	# If no movement, turn toward nearby player but keep the cast heading frozen while casting.
	if not moving and distance<16 and distance>.05:
		var d:=hero.position-a.position
		a.rotation.y=lerp_angle(a.rotation.y,atan2(-d.x,-d.z),minf(1.0,dt*8))
	EnemyArt.animate(a,clock,"move" if moving else "idle")

func safe_position(p:Vector3,old:Vector3)->Vector3:
	if delve.active:
		p.x=clampf(p.x,-region_width,region_width)
		p.z=clampf(p.z,-region_length,region_length)
		if not delve.permits(p,old): return old
	else:
		var base:Vector3=Land.SITES[int(state.region)]
		var bounded:=Land.bound(p+base)
		if bounded!=p+base: p=bounded-base
		if Land.Wild.Capital.enabled:
			var target_world:=p+base
			var permitted:=Land.Wild.Capital.walk(old+base,target_world,.28)
			if permitted!=target_world:p=permitted-base
	for ob in obstacles:
		if Vector2(p.x-ob.x,p.z-ob.z).length()<ob.y+.28:
			return old
	return p

func flash(p:Vector3,r:float,c:Color,t:=.22):
	var a:=ring(world,p+Vector3(0,.18,0),r,c)
	effects.append({"n":a,"t":t})

func attack(power:bool):
	if not active or cooldown>0: return
	if hero.position.z>SAFE_EDGE: return
	if power and (energy<25 or power_cd>0):
		say("Resonance is recharging.",1.4)
		return
	var reach:=3.2
	var damage:=16.0+float(stats[0]-8)*2.0+float(state.level-1)*3
	var combat_style:=Progression.signature_class(build,stats)
	if combat_style=="Mage":
		reach=8.2
		damage=15+float(stats[3]-8)*2.2+float(state.level-1)*3
	elif combat_style=="Rogue":
		reach=4.3
		damage=15+float(stats[1]-8)*2.1+float(state.level-1)*3
	elif combat_style=="Cleric":
		reach=5.3
		damage=15+float(stats[4]-8)*2.1+float(state.level-1)*3
	damage+=float(state.get("weapon",0))*5.0+gear_bonus("Weapon")*1.4
	if power: damage+=gear_bonus("Focus")*1.6
	damage*=1.0+.12*talent_rank("might")
	if power:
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
	if is_instance_valid(locked_target):
		for i in range(enemies.size()):
			if enemies[i].n==locked_target and hero.position.distance_to(locked_target.position)<reach: best=i
	if best<0:
		say("Target out of range",1.3)
		return
	if power:
		energy-=25
		power_cd=3.4
		start_action("resonance",.57)
		SkillFX.resonance(self,hero.position,reach)
	elif combat_style in ["Mage","Cleric"]:
		start_action("bolt",.48)
	else:
		basic_variant=not basic_variant
		start_action("strike_a" if basic_variant else "strike_b",.42 if combat_style=="Rogue" else .55)
	tone(350 if power else 200)
	var target:Node3D=enemies[best].n
	locked_target=target
	var d:=target.position-hero.position
	hero.rotation.y=atan2(-d.x,-d.z)
	if not power:
		if combat_style in ["Mage","Cleric"]:
			SkillFX.bolt(self,hero.position+Vector3(0,1.2,0),target.position+Vector3(0,1.2,0),Color("#96dcff") if combat_style=="Mage" else Color("#ffedb4"))
		else:
			SkillFX.slash(self,hero.position,hero.rotation.y,GOLD,not basic_variant)
	for i in range(enemies.size()-1,-1,-1):
		var e:=enemies[i]
		if i==best or (power and hero.position.distance_to(e.n.position)<reach):
			hit_enemy(i,damage,power)

func hit_enemy(i:int,damage:float,interrupt:bool):
	var e:=enemies[i]
	var before:float=e.hp
	damage=masteries.amplify(e,damage)
	masteries.on_hit(e,damage)
	e.hp-=damage
	if e.profile.id in ["warden","vault"] and before>float(e.max)*.5 and e.hp<=float(e.max)*.5 and e.hp>0:
		say(("Tidebound Custodian" if e.profile.id=="vault" else "The Eternal Warden")+" destabilized • attacks accelerate",3.0)
	if interrupt and not e.cast.is_empty():
		cancel_enemy_cast(e)
		e.cd=1.8
		say("Attack interrupted",1.5)
	Feedback.show_change(self,e.n,-roundi(minf(before,damage)),true)
	CreatureFeedback.hit(self,e.n)
	var burst:=ball(world,e.n.position+Vector3(0,minf(float(e.profile.plate)*.55,2.6),0),.12,Color("#ffe5b1"),true)
	effects.append({"n":burst,"t":.16})
	if e.hp<=0:
		cancel_enemy_cast(e)
		CreatureFeedback.defeat(self,e.n)
		if locked_target==e.n: locked_target=null
		e.n.queue_free()
		enemies.remove_at(i)
		if int(e.get("delve_id",-1))>=0:
			delve.defeated()
			return
		if e.get("contract_foe",false):
			contracts.enemy_defeated()
			return
		if int(e.get("hunt_id",-1))>=0:
			hunts.defeated(int(e.hunt_id))
			return
		if int(e.campaign_id) in state.defeated: return
		state.defeated.append(int(e.campaign_id))
		state.kills=state.defeated.size()
		state.gold=int(state.gold)+9+int((stats[5]-8)/2.0)
		gain_gear()
		award_xp(20+int(state.region)*5)
		save_game()

func use_signature():
	if not active or state.level<2:
		say("Signature ability unlocks at level 2",2)
		return
	var sig:=signature()
	if signature_cd>0 or energy<float(sig.cost):
		say("Signature ability is recharging",1.5)
		return
	var combat_style:=Progression.signature_class(build,stats)
	if combat_style=="Cleric":
		hp=minf(max_hp(),hp+45+float(stats[4])*3)
		ward_time=5
		start_action("sanctuary",.76)
		SkillFX.restoration(self,hero.position,"sanctuary")
	else:
		if hero.position.z>SAFE_EDGE: return
		var target:=selected_target()
		if target.is_empty() or hero.position.distance_to(target.n.position)>12:
			var nearest:=12.0
			for e in enemies:
				var d:float=hero.position.distance_to(e.n.position)
				if d<nearest: nearest=d;target=e
		if target.is_empty() or hero.position.distance_to(target.n.position)>12:
			say("No enemy in signature range",2)
			return
		var p:Vector3=target.n.position
		var primary:Node3D=target.n
		var center:Vector3=hero.position if combat_style=="Warrior" else p
		var radius:=5.0 if combat_style=="Warrior" else 3.6 if combat_style=="Mage" else .1
		if combat_style=="Warrior" and hero.position.distance_to(p)>radius:
			say("Earthshatter requires a nearby enemy",2)
			return
		if combat_style=="Rogue":
			var origin:Vector3=hero.position
			var direction:Vector3=(p-hero.position).normalized()
			for j in range(24):
				if hero.position.distance_to(p)<1.7: break
				var next:=hero.position+direction*.45
				if next.z>SAFE_EDGE: break
				hero.position=safe_position(next,hero.position)
			if hero.position.distance_to(p)>2.4:
				say("Shadowstep path blocked",2)
				return
			SkillFX.trail(self,origin,hero.position,Color("#bb8aff"),"shadowstep")
		hero.rotation.y=atan2(hero.position.x-p.x,hero.position.z-p.z)
		match combat_style:
			"Warrior":
				start_action("earthshatter",.72)
				SkillFX.earthshatter(self,center,radius)
			"Mage":
				start_action("astral",.72)
				SkillFX.astral(self,center,radius)
			"Rogue":
				start_action("shadowstep",.56)
				SkillFX.slash(self,hero.position,hero.rotation.y,Color("#be92ff"),true)
		var dmg:=45.0+int(state.level)*5+gear_bonus("Focus")*2+gear_bonus("Weapon")*2
		dmg*=1.0+.12*talent_rank("might")
		for i in range(enemies.size()-1,-1,-1):
			if enemies[i].n==primary or enemies[i].n.position.distance_to(center)<=radius:
				hit_enemy(i,dmg*(1.25 if combat_style=="Rogue" else 1.0),true)
	energy-=float(sig.cost)
	signature_cd=float(sig.cooldown)
	tone(540,.3)
	say(sig.name,2)


func guide_seen()->bool:
	return int(state.region) in state.get("guides_seen",[]) or state.found>0 or state.kills>0

func interact():
	if not active: return
	if delve.active: delve.interact();return
	if delve.near_entrance(): delve.entrance_menu();return
	if hero.position.distance_to(guide.position)<4.5:
		hp=max_hp()
		energy=100
		var seen:Array=state.get("guides_seen",[])
		if not int(state.region) in seen:
			seen.append(int(state.region))
			state.guides_seen=seen
			guide_plate.text=L.REGIONS[state.region].npc
			message_time=0
			save_game()
		guide_menu()
		return
	if restoration.interact(): return
	if near_waystone():
		waystone_menu()
		return
	if contracts.interact(): return
	for i in range(caches.size()-1,-1,-1):
		var cache:Node3D=caches[i]
		if hero.position.distance_to(cache.position)<3.0:
			var collected:Array=state.get("caches",[])
			collected.append(cache.get_meta("cache_id"))
			state.caches=collected
			state.gold+=25+int(state.region)*8
			gain_gear()
			award_xp(30)
			cache.hide()
			caches.remove_at(i)
			start_action("gather",.58)
			say("Exploration cache • gold and XP",3)
			tone(740,.23)
			save_game()
			return
	for i in range(resource_nodes.size()-1,-1,-1):
		if gather_resource(i): return
	for citizen in citizens:
		if hero.position.distance_to(citizen.n.position)<2.5:
			match int(citizen.role):
				0:
					hp=max_hp()
					energy=100
					say("Rested • health and energy restored",3)
				1:
					gear_menu()
				2:
					say("Beyond this gate, the corrupted roam. Retreat here for safety.",4)
				3:
					if hunts.status()=="ready": hunts.menu()
					else: cartographer_menu()
				4:
					workshop_menu()
			return
	for i in range(shards.size()-1,-1,-1):
		var s:=shards[i]
		if hero.position.distance_to(s.position)<2.8:
			state.found+=1
			state.collected.append(s.get_meta("fragment_id"))
			s.queue_free()
			shards.remove_at(i)
			tone(740,.23)
			start_action("interact",.54)
			say("Memory recovered • %d / 3"%state.found)
			award_xp(12+int(state.region)*3)
			save_game()
			return
	if hero.position.distance_to(gate.position)<4.5:
		if state.found<3 or state.kills<L.REGIONS[state.region].count:
			say("Recover the memories and defeat the guardians to claim this relic.")
			return
		travel_region()
		return
	say("Move closer to a marked object or guide.",2)

func near_waystone()->bool:
	return is_instance_valid(waystone) and is_instance_valid(hero) and hero.position.z>SAFE_EDGE and hero.position.distance_to(waystone.position)<4.5

func waystone_travel(index:int)->bool:
	# The atlas may be opened anywhere, but only a nearby safe hub device can
	# transport the player. No skipping locked frontier regions or combat escape.
	if not near_waystone() or not RegionProgress.unlocked(state,index) or index==int(state.region): return false
	if not RegionProgress.move_to(state,index): return false
	remove_overlay()
	make_region(index,true)
	say("Arrived at "+RegionArt.palette(index).settlement,4.0)
	return true

func travel_region():
	if hero.position.distance_to(gate.position)>=4.5 or state.found<3 or state.kills<L.REGIONS[state.region].count: return
	var index:int=int(state.region)
	if index==6 and not range(6).all(func(i):return RegionProgress.cleared(state,i)):
		say("The Core needs the six regional memories. You can explore in any order.",5)
		return
	var cleared:Array=state.get("cleared_regions",[])
	if not RegionProgress.cleared(state,index):
		cleared.append(index)
		state.cleared_regions=cleared
		state.gold+=35+index*15
		award_xp(65+index*20)
	if index==6:
		if not is_instance_valid(hunts.marker): hunts.spawn(index)
		save_game()
		if state.ending>=0: show_ending(state.ending)
		else: ending_menu()
		return
	var reward:String=L.REGIONS[index].reward
	if not reward in state.relics: state.relics.append(reward)
	if not is_instance_valid(hunts.marker): hunts.spawn(index)
	save_game()
	say("Memory restored  •  "+reward,4)

func use_recovery():
	if heal_cd<=0 and energy>=20:
		energy-=20
		hp=minf(max_hp(),hp+(26+float(stats[4]-8)*4)*(1+.15*talent_rank("mend")))
		heal_cd=7
		start_action("recovery",.66)
		SkillFX.restoration(self,hero.position,"recovery")
		tone(620,.25)
	else: say("Recovery is recharging.",1.5)

func dodge():
	if dash_cd<=0:
		var input_dir:=Vector3(float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT))-float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)),0,float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN))-float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)))
		var direction:Vector3=input_dir.normalized().rotated(Vector3.UP,camera_yaw) if input_dir.length_squared()>0 else -hero.basis.z
		hero.rotation.y=atan2(-direction.x,-direction.z)
		var origin:Vector3=hero.position
		for i in range(10):
			hero.position=safe_position(hero.position+direction*.38,hero.position)
		dash_cd=1.4*(1-.10*talent_rank("stride"))
		invuln=.85
		start_action("dodge",.42)
		SkillFX.trail(self,origin,hero.position,Color("#b3f4ff"),"dodge")

func select_next():
	var candidates:=enemies.filter(func(e): return hero.position.distance_to(e.n.position)<24.0 and hero.position.z<=SAFE_EDGE)
	candidates.sort_custom(func(a,b): return hero.position.distance_squared_to(a.n.position)<hero.position.distance_squared_to(b.n.position))
	if candidates.is_empty(): locked_target=null;return
	var idx:=-1
	for i in range(candidates.size()):
		if candidates[i].n==locked_target: idx=i
	locked_target=candidates[(idx+1)%candidates.size()].n

func selected_target()->Dictionary:
	if is_instance_valid(locked_target):
		for e in enemies:
			if e.n==locked_target: return e
	return {}

func load_badge_settings():
	var data:Variant=TrialRuntime.Store.read_json(BADGE_SETTINGS)
	show_earned_badges=not (data is Dictionary and data.get("visible") is bool and not data.visible)

func toggle_earned_badges():
	show_earned_badges=not show_earned_badges
	if not TrialRuntime.Store.atomic_json(BADGE_SETTINGS,{"visible":show_earned_badges}):
		show_earned_badges=not show_earned_badges

func load_camera_settings():
	var data:Variant=TrialRuntime.Store.read_json(CAMERA_SETTINGS)
	invert_horizontal=data is Dictionary and data.get("horizontal") is bool and data.horizontal
	invert_vertical=data is Dictionary and data.get("vertical") is bool and data.vertical

func camera_delta(motion:Vector2)->Vector2:
	# Godot looks along -Z. Raising the orbit arm aims the view DOWN.
	return Vector2(motion.x*(.009 if invert_horizontal else -.009),motion.y*(-.035 if invert_vertical else .035))

func camera_setting(row:HBoxContainer,horizontal:bool):
	var b:=Button.new()
	b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	row.add_child(b)
	var refresh:=func():
		var flipped:=invert_horizontal if horizontal else invert_vertical
		b.text=("Horizontal" if horizontal else "Vertical")+"   •   "+("Inverted" if flipped else "Normal")
	refresh.call()
	b.pressed.connect(func():
		if horizontal: invert_horizontal=not invert_horizontal
		else: invert_vertical=not invert_vertical
		refresh.call()
		if not TrialRuntime.Store.atomic_json(CAMERA_SETTINGS,{"horizontal":invert_horizontal,"vertical":invert_vertical}):
			b.text+=" (unsaved)")

func start_camera_drag(event:InputEventMouseButton):
	if not active or camera_drag_button!=0: return
	camera_drag_button=event.button_index
	camera_drag_cursor=event.position
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED

func stop_camera_drag(restore_cursor:=true):
	if camera_drag_button==0: return
	camera_drag_button=0
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	if restore_cursor and DisplayServer.get_name()!="headless":
		get_viewport().warp_mouse(camera_drag_cursor)

func _notification(what:int):
	if what==NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		stop_camera_drag(false)
		if is_instance_valid(trial): trial.release_drag(false)

func panel_binding(key:int)->String:
	match key:
		KEY_I,KEY_B: return "pack"
		KEY_M: return "atlas"
		KEY_K: return "talents"
		KEY_J: return "journal"
		KEY_L: return "contract"
	return ""

func select_panel(screen:String,toggle:=true)->bool:
	if not active and not overlay_can_resume: return false
	if not active and overlay_screen==screen and toggle:
		close_menu()
		return true
	match screen:
		"pack": gear_menu()
		"atlas": waystone_menu()
		"talents": talents_menu()
		"journal": journal()
		"contract":
			if delve.active: delve.details_menu("contract")
			else: contracts.menu()
		_: return false
	return true

func _input(event):
	if is_instance_valid(trial) and trial.reconnect_at>0:
		if event is InputEventKey and event.pressed and event.physical_keycode==KEY_ESCAPE:
			trial.cancel_rejoin()
			get_viewport().set_input_as_handled()
		return
	if is_instance_valid(trial) and trial.running:
		# Native LineEdit gets ordinary keys, IME and clipboard input;
		# only chat commands are intercepted before Godot GUI dispatch.
		if trial.chat_open and not trial.chat_command_event(event): return
		trial.input_event(event)
		get_viewport().set_input_as_handled()
		return
	# Release capture even if the mouse-up is consumed by a newly opened menu.
	if event is InputEventMouseButton and not event.pressed and event.button_index==camera_drag_button:
		stop_camera_drag()
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo:
		if not active and overlay_can_resume and event.physical_keycode==KEY_ESCAPE:
			close_menu()
			get_viewport().set_input_as_handled()
		elif active or overlay_can_resume:
			var panel_id:=panel_binding(event.physical_keycode)
			if not panel_id.is_empty() and select_panel(panel_id):
				get_viewport().set_input_as_handled()

func _unhandled_input(event):
	if not active: return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_ESCAPE: pause_menu()
			KEY_E: interact()
			KEY_1: attack(false)
			KEY_2: attack(true)
			KEY_3: use_recovery()
			KEY_4: use_signature()
			KEY_5: use_tonic()
			KEY_6: masteries.cast(0)
			KEY_7: masteries.cast(1)
			KEY_SHIFT: dodge()
			KEY_TAB: select_next()
	if event is InputEventMouseMotion and camera_drag_button!=0:
		var turn:=camera_delta(event.screen_relative)
		camera_yaw=wrapf(camera_yaw+turn.x,-PI,PI)
		camera_pitch=clampf(camera_pitch+turn.y,2.8,11)
	if event is InputEventMouseButton and event.pressed:
		if event.button_index in [MOUSE_BUTTON_RIGHT,MOUSE_BUTTON_MIDDLE]: start_camera_drag(event)
		elif event.button_index==MOUSE_BUTTON_WHEEL_UP: camera_dist=clampf(camera_dist-1,4.5,15)
		elif event.button_index==MOUSE_BUTTON_WHEEL_DOWN: camera_dist=clampf(camera_dist+1,4.5,15)
		elif event.button_index==MOUSE_BUTTON_LEFT:
			var slot:int=field_hud.hot_slot(event.position) if is_instance_valid(field_hud) and camera_drag_button==0 else -1
			match slot:
				0: attack(false)
				1: attack(true)
				2: use_recovery()
				3: use_signature()
				4: use_tonic()
				5: masteries.cast(0)
				6: masteries.cast(1)
				7: dodge()
				_: attack(false)

func save_game():
	if state.is_empty(): return
	RegionProgress.track(state)
	if is_instance_valid(hero) and not delve.active and hp>0 and is_instance_valid(continent) and continent.get_parent()==world:
		var p:=outdoor_point()
		survey_journey()
		state.exploration=personal_map.record()
		state.trail=[p.x,p.z,camera_yaw]
		state.settlement_layout=2
	else:
		state.erase("trail")
	var f:=FileAccess.open(save_path+".tmp",FileAccess.WRITE)
	if f==null:
		say("Could not save progress.")
		return
	f.store_string(JSON.stringify(state))
	f.close()
	if DirAccess.rename_absolute(save_path+".tmp",save_path)!=OK:
		say("Could not replace save file.")

func read_save()->Dictionary:
	if not FileAccess.file_exists(save_path): return {}
	var data: Variant=JSON.parse_string(FileAccess.get_file_as_string(save_path))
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
	# JSON numbers decode as floats. Normalize ID arrays so integer in-tests
	# reliably suppress already collected fragments, caches and paid rewards.
	for k in ["collected","caches","guides_seen","cleared_regions","survey_claimed"]:
		if not data.get(k,[]) is Array: continue
		if not data.has(k): continue
		var ids:Array=[]
		for id in data[k]:
			if (id is int or id is float) and int(id)==id: ids.append(int(id))
		data[k]=ids
	if data.has("echo_vault_clears"):
		var count:Variant=data.echo_vault_clears
		if not (count is int or count is float) or count<0 or count!=int(count): return {}
		data.echo_vault_clears=int(count)
	if data.has("exploration") and not TrialRuntime.World.Survey.new().restore(data.exploration): return {}
	if not RegionProgress.normalize_save(data) or not HuntRuntime.normalize_save(data) or not Restoration.normalize_save(data): return {}
	return data

func start_new():
	hero_name=create_name.text.strip_edges()
	if hero_name.is_empty() or spend()!=27: return
	state={"name":hero_name,"faction":faction,"sub":sub,"build":build,"stats":stats.duplicate(),"region":0,"found":0,"collected":[],"kills":0,"level":1,"xp":0,"gold":0,"relics":[],"ending":-1}
	remove_overlay()
	make_region(0,false,false,true)
	place_outdoors(Land.START,-2.37)
	hero.rotation.y=camera_yaw
	say("Find your own path through Eldryth",4)
	save_game()

func backup_legacy_save()->bool:
	# Preserve the exact pre-migration file. Older builds do not understand the
	# new non-linear route, so keep a rollback copy for the user.
	if not FileAccess.file_exists(save_path): return true
	var contents:=FileAccess.get_file_as_bytes(save_path)
	var raw:Variant=JSON.parse_string(contents.get_string_from_utf8())
	if not raw is Dictionary or raw.get("settlement_layout",0)==2: return true
	var version:=".pre-overland-" if raw.has("region_progress") else ".pre-waystones-"
	if raw.has("visited"): version=".pre-settlements-"
	var backup:String=save_path+version+contents.get_string_from_utf8().sha256_text().left(12)+".bak"
	if FileAccess.file_exists(backup): return FileAccess.get_file_as_bytes(backup)==contents
	var f:=FileAccess.open(backup,FileAccess.WRITE)
	if f==null: return false
	f.store_buffer(contents)
	f.close()
	return FileAccess.get_file_as_bytes(backup)==contents

func resume_save():
	state=read_save()
	if state.is_empty():
		main_menu()
		return
	if not backup_legacy_save():
		var v:=menu("Save migration paused","Could not make a backup of the older save. Your existing save has not been replaced.")
		button(v,"Return to title",main_menu)
		return
	stats=state.stats.duplicate()
	faction=state.faction
	sub=state.sub
	build=state.build
	hero_name=state.name
	remove_overlay()
	var trail:Variant=state.get("trail",[])
	make_region(state.region,false,false,true)
	if trail is Array and trail.size()==3 and trail.all(func(v):return (v is float or v is int) and is_finite(v)):
		var p:=Vector3(trail[0],0,trail[1])
		# Old town saves follow their settlement. Open-country coordinates
		# are already absolute and must not be translated on subsequent loads.
		if state.get("settlement_layout",0)!=2:
			var delta:Vector3=p-Land.Sites.OLD[state.region]
			if absf(delta.x)<=51 and absf(delta.z)<=58: p=Land.SITES[state.region]+delta
		if Land.bound(p)==p:
			place_outdoors(p,trail[2])
			say(Land.title(p),2)
	save_game()
	if state.ending>=0 and int(state.region)==6: show_ending(state.ending)

func remove_overlay():
	overlay_can_resume=false
	overlay_screen=""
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

func menu(title:String,subtitle:String,width:=650,can_resume:=false,screen_id:="")->VBoxContainer:
	stop_camera_drag()
	active=false
	remove_overlay()
	overlay_can_resume=can_resume
	overlay_screen=screen_id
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
	if not screen_id.is_empty():
		var tabs:=HBoxContainer.new()
		tabs.add_theme_constant_override("separation",6)
		v.add_child(tabs)
		for entry in [["pack","I  Pack"],["atlas","M  Map"],["talents","K  Talents"],["journal","J  Journal"],["contract","L  Contract"]]:
			var id:String=entry[0]
			var tab:=button(tabs,entry[1],func(): select_panel(id,false))
			tab.add_theme_font_size_override("font_size",14)
			tab.size_flags_horizontal=Control.SIZE_EXPAND_FILL
			tab.set_meta("panel_tab",id)
			tab.disabled=id==screen_id
	var line:=HSeparator.new()
	v.add_child(line)
	return v

func main_menu():
	status="menu"
	if is_instance_valid(hud): hud.hide()
	if not legacy_saves:
		Title.show(self)
		return
	var v:=menu("Saved games","Legacy characters on this device",690)
	label(v,"Awaken in another dimension. Recover the memories of the Eternal Order, unite the five factions and decide the fate of the light.",21)
	button(v,"Play local realm",trial.local_setup)
	var cont:=button(v,"Continue campaign",resume_save)
	cont.disabled=read_save().is_empty()
	button(v,"New reincarnation",creation)
	button(v,"Controls & settings",settings)
	button(v,"Quit game",func(): get_tree().quit())
	label(v,"Campaign and realm heroes progress separately",15,Color("#a1becb"))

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
	var heritage:=Label.new()
	heritage.text=FactionArt.DESCRIPTIONS[faction]
	heritage.add_theme_color_override("font_color",Color("#b5dbe5"))
	heritage.add_theme_font_size_override("font_size",14)
	v.add_child(heritage)
	clan_select.item_selected.connect(func(i): faction=i;sub=0;set_subs();heritage.text=FactionArt.DESCRIPTIONS[i])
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
	hud=FieldHUD.new()
	hud.game=self
	ui.add_child(hud)
	field_hud=hud

func context_prompt()->String:
	if delve.active: return delve.prompt()
	if delve.near_entrance(): return "E   Enter Echo Vault"
	if hero.position.distance_to(guide.position)<4.5: return "E   Speak to "+L.REGIONS[state.region].npc
	var restore_prompt:=restoration.prompt()
	if not restore_prompt.is_empty(): return restore_prompt
	if near_waystone(): return "E   Waystone travel"
	var contract_prompt:=contracts.prompt()
	if not contract_prompt.is_empty(): return contract_prompt
	for cache in caches:
		if hero.position.distance_to(cache.position)<3: return "E   Open relic cache"
	for r in resource_nodes:
		if hero.position.distance_to(r.n.position)<2.6: return "E   Gather "+Crafting.MATERIAL_NAMES[r.kind]
	for citizen in citizens:
		if hero.position.distance_to(citizen.n.position)<2.5:
			if citizen.role==3 and hunts.available(): return "E   Claim hunt reward" if hunts.status()=="ready" else "E   Cartographer • Hunts"
			return "E   "+citizen.title
	for s in shards:
		if hero.position.distance_to(s.position)<2.8: return "E   Recover fragment"
	if hero.position.distance_to(gate.position)<4.5: return "E   Memory shrine" if state.region!=6 else "E   The Core"
	return ""

func update_hud():
	if is_instance_valid(field_hud): field_hud.queue_redraw()

func close_menu():
	remove_overlay()
	active=true
	status="play"

func pause_menu():
	status="pause"
	var v:=menu("Echo Vault paused" if delve.active else "Campaign paused","Unclaimed expedition progress resets if you leave the game." if delve.active else "Your progress saves after fragments, victories and travel.",650,true)
	button(v,"Resume",close_menu)
	button(v,"Equipment & pack",gear_menu)
	button(v,"Soul talents",talents_menu)
	button(v,"Campaign journal",journal)
	button(v,"Waystone atlas",waystone_menu)
	button(v,"Controls & settings",settings)
	button(v,"Save and return to title",func(): save_game();preview();main_menu())
	button(v,"Save and quit",func(): save_game();get_tree().quit())

func settings():
	var during:=not state.is_empty() and is_instance_valid(hud) and hud.visible
	var v:=menu("Controls & settings","Keyboard and mouse",760,during)
	if not during and not legacy_saves:
		label(v,"WASD    Move       Right drag    Orbit       Wheel    Zoom\n1    Attack       2    Signature       3    Recover       Shift    Dodge\nE   Interact    M   Map    I   Bag    J   Next adventure    L   Story    T   Track\nG   Cycle ally    V   Face ally    P   Rally    Enter   Chat    Esc   Close\nU   Return to nearest discovered town (press twice, away from danger)\nF8   Copy local field report and save screenshot (share manually)",18)
	else:
		label(v,"WASD / arrows — Move\nRight mouse hold + drag — Orbit   Scroll — Zoom\nTab — Select target   1 / 2 — Attack or resonance (or hotbar)\n3 — Recover health   4 — Signature (Lv.2)   5 — Tonic\n6 — Class technique (Lv.3)   7 — Mastery (Lv.5)   Shift — Dodge\nE — Interact   I / B — Pack   M — Map & travel   K — Talents\nJ — Journal   L — Field contract   Esc — Close menu / pause",19)
	label(v,"Mouse look",17)
	var axes:=HBoxContainer.new()
	v.add_child(axes)
	axes.add_theme_constant_override("separation",10)
	camera_setting(axes,true)
	camera_setting(axes,false)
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
	if delve.active: delve.details_menu("journal");return
	var r:Dictionary=L.REGIONS[state.region]
	var v:=menu("Eldryth • Campaign journal","%s  /  %s  /  %s"%[hero_name,L.FACTIONS[faction][0],L.FACTIONS[faction][2+sub]],780,true,"journal")
	label(v,r.name,23,GOLD)
	if RegionProgress.cleared(state,int(state.region)):
		label(v,"Campaign cleared • revisit the wilds or use the Waystone.",18,FRIENDLY)
	elif state.found==3 and state.kills>=r.count:
		label(v,"Visit the memory shrine marked on your map.",18,FRIENDLY)
	else:
		label(v,r.quest,18)
		label(v,"Fragments  %d / 3     Guardians  %d / %d"%[state.found,state.kills,r.count],17,Color("#b8cbd8"))
	var attrs:PackedStringArray=[]
	for i in range(6): attrs.append("%s %d"%[L.STATS[i].left(3),stats[i]])
	label(v,"Attributes: "+"   ".join(attrs),15,Color("#b8cbd8"))
	label(v,"Relics: "+(", ".join(state.relics) if not state.relics.is_empty() else "None yet"),15,Color("#b8cbd8"))
	var line:=HSeparator.new()
	v.add_child(line)
	var q:=FieldContracts.job(int(state.region))
	var contract_status:String=contracts.status()
	label(v,q.title+"  •  "+contract_status.capitalize(),20,FieldContracts.COLOR)
	label(v,contracts.summary(),17,Color("#b8cbd8"))
	if contract_status=="active":
		label(v,q.hint,16)
	elif contract_status=="ready":
		label(v,"Objective complete • follow the gold ? map marker to claim your reward.",16,FieldContracts.TURN_IN_COLOR)
	button(v,"Field contract details",contracts.menu)
	if hunts.available(): button(v,"Wilderness hunts • "+hunts.summary(),hunts.menu)
	if restoration.status() in ["active","ready"]: button(v,"Reclamation • "+restoration.summary(),restoration.menu)
	button(v,"Waystone atlas",waystone_menu)
	button(v,"Return to game  [Esc]",close_menu)

func travel_label(index:int)->String:
	if index==int(state.region): return "Here"
	if not RegionProgress.unlocked(state,index): return "On foot"
	return "Travel"

func waystone_menu():
	if delve.active: delve.map_menu();return
	var near:=near_waystone()
	var v:=menu("Eldryth • Map & waystones","Choose a connected settlement. Travel is free." if near else "Walk anywhere. Waystones offer shortcuts to discovered regions.",1140,true,"atlas")
	var body:=HBoxContainer.new()
	body.add_theme_constant_override("separation",14)
	v.add_child(body)
	var local:=LocalMap.new()
	local.game=self
	body.add_child(local)
	var routes:=VBoxContainer.new()
	routes.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	routes.add_theme_constant_override("separation",5)
	body.add_child(routes)
	for i in range(L.REGIONS.size()):
		var row:=HBoxContainer.new()
		row.add_theme_constant_override("separation",10)
		routes.add_child(row)
		var route_icon:=label(row,"◆" if i==state.region else "●" if RegionProgress.unlocked(state,i) else "◇",20,WaystoneArt.COLOR if RegionProgress.unlocked(state,i) else Color("#647988"))
		route_icon.custom_minimum_size.x=23
		var details:=VBoxContainer.new()
		details.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		row.add_child(details)
		details.add_theme_constant_override("separation",0)
		var color:=GOLD if i==state.region else Color("#d5e5e9") if RegionProgress.unlocked(state,i) else Color("#8296a1")
		label(details,RegionArt.palette(i).settlement+"  /  "+L.REGIONS[i].name if RegionProgress.unlocked(state,i) else "Uncharted land",17,color)
		var info:=""
		if RegionProgress.unlocked(state,i):
			var r:=RegionProgress.record(state,i)
			var mission:String="Campaign cleared" if RegionProgress.cleared(state,i) else "%d/3 fragments • %d/%d guardians"%[r.collected.size(),r.defeated.size(),L.REGIONS[i].count]
			var side:String=FieldContracts.record(state,i).status
			var survey:String=" • Survey claimed" if Crafting.survey_done(state,i) else ""
			info=mission+"  |  Contract "+("claimed" if side=="done" else side)+survey
		else:
			info="Explore to reveal this place"
		label(details,info,13,Color("#a5bac5"))
		var b:=button(row,travel_label(i),func(): waystone_travel(i))
		b.custom_minimum_size.x=132
		b.set_meta("waystone_destination",i)
		if RegionProgress.unlocked(state,i): b.tooltip_text=RegionArt.palette(i).settlement+" • Restoration %d/3"%Restoration.record(state,i).tier
		b.disabled=not near or not RegionProgress.unlocked(state,i) or i==int(state.region)
	button(v,"Return to game",close_menu)

func die():
	if delve.active:
		var vault_menu:=menu("Your light flickers","Retry the expedition or return to Tidewatch. Claimed rewards and campaign progress are safe.")
		button(vault_menu,"Retry Echo Vault",func(): remove_overlay();make_delve())
		button(vault_menu,"Return to Tidewatch",delve.leave)
		return
	var v:=menu("Your light flickers","Reincarnation is not the end. Return to the region entrance; recovered fragments and defeated guardians remain.")
	button(v,"Reawaken",func(): remove_overlay();make_region(state.region))
	button(v,"Return to title",func(): save_game();preview();main_menu())

func guide_menu():
	var r:Dictionary=L.REGIONS[state.region]
	var v:=menu(r.npc,r.intro,800,true)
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
	if int(state.region)==0: button(v,"Echo Vault • solo delve (Lv.2)",delve.entrance_menu)
	button(v,"Continue",close_menu)

func ending_menu():
	var v:=menu("The fate of the light","The Eternal Order has fallen. Decide what reincarnation means for Eldryth.",790,true)
	for i in range(3):
		button(v,["Restore the light","Destroy the light","Reforge the light"][i],func(): show_ending(i))
	button(v,"Not yet",close_menu)

func show_ending(choice:int):
	state.ending=choice
	save_game()
	var v:=menu("A new origin",L.ENDINGS[choice],790,true)
	label(v,"CAMPAIGN COMPLETE",27,GOLD)
	label(v,"%s of %s • Level %d\nSeven regions explored. The five factions now face a future shaped by your choice."%[hero_name,L.FACTIONS[faction][0],state.level],21)
	button(v,"Return to title",func(): preview();main_menu())
	button(v,"Return to game",close_menu)

func encounter_geometry_qa():
	# Boundary tests for every attack use its own declared visual dimensions.
	for kind in EnemyCombat.ATTACKS:
		var origin:=Vector3(2,0,-3)
		var aim:=Vector3(5,0,-7)
		var data:=EnemyCombat.cast(kind,origin,aim)
		assert(data.duration>0 and EnemyCombat.contains(data,data.center))
		if data.shape=="circle":
			assert(EnemyCombat.contains(data,data.center+Vector3(float(data.radius)-.01,0,0)))
			assert(not EnemyCombat.contains(data,data.center+Vector3(float(data.radius)+.01,0,0)))
		else:
			var side:=Vector3(-data.dir.z,0,data.dir.x)
			assert(EnemyCombat.contains(data,data.center+side*(float(data.width)*.5-.01)))
			assert(not EnemyCombat.contains(data,data.center+side*(float(data.width)*.5+.01)))
			assert(not EnemyCombat.contains(data,data.origin-data.dir*.01))
			assert(not EnemyCombat.contains(data,data.origin+data.dir*(float(data.length)+.01)))

func encounter_region_qa(index:int):
	for e in enemies:
		assert(e.n.get_meta("encounter_species")==EnemyCombat.ROSTERS[index].id)
		assert(e.n.has_node("EncounterRig") and e.n.get_meta("encounter_limbs").size()>=2)
		EnemyArt.animate(e.n,clock,"move")
		EnemyArt.animate(e.n,clock,"strike")
	var e:Dictionary=enemies[0]
	var a:Node3D=e.n
	var original_health:float=e.hp
	var start_health:=max_hp()
	# Simulate real AI approach over successive ticks, including melee enemies out of reach.
	hero.position=a.position+Vector3(0,0,7.0)
	e.cd=0.0
	for tick in range(90):
		update_enemy(e,.05)
		if not e.cast.is_empty(): break
	assert(not e.cast.is_empty() and a.position.z<SAFE_EDGE-2.0 and a.position.distance_to(e.origin)<18.0)
	cancel_enemy_cast(e)
	a.position=e.origin
	e.sequence=0
	e.strike=0.0
	# Actual AI chooses and commits an attack after approach.
	hero.position=a.position+Vector3(0,0,1.2)
	e.cd=0.0
	update_enemy(e,.05)
	assert(not e.cast.is_empty() and e.cast.kind==e.profile.attack)
	var data:Dictionary=e.cast.duplicate()
	var warning:MeshInstance3D=e.warning
	assert(warning.is_visible() and warning.position.is_equal_approx(data.center+Vector3(0,.125,0)))
	var plane:=warning.mesh as PlaneMesh
	if data.shape=="circle": assert(plane.size.is_equal_approx(Vector2.ONE*float(data.radius)*2))
	else: assert(plane.size.is_equal_approx(Vector2(data.width,data.length)))
	hp=start_health
	hero.position=a.position+Vector3(13,0,0)
	assert(not EnemyCombat.contains(data,hero.position))
	advance_enemy_cast(e,float(data.duration)*.45)
	assert(e.cast.center==data.center and e.cast.dir==data.dir and hp==start_health)
	advance_enemy_cast(e,float(data.duration))
	assert(hp==start_health and e.cast.is_empty() and not warning.is_visible())
	a.position=e.origin
	# Standing in the locked warning deals damage; dodge immunity prevents the same hit.
	e.sequence=0
	hero.position=a.position+Vector3(0,0,1.2)
	invuln=0
	begin_enemy_cast(e,e.profile.attack)
	assert(EnemyCombat.contains(e.cast,hero.position))
	advance_enemy_cast(e,float(e.cast.duration)+.1)
	assert(hp<start_health and e.cast.is_empty())
	a.position=e.origin
	hp=start_health
	hero.position=a.position+Vector3(0,0,1.2)
	begin_enemy_cast(e,e.profile.attack)
	invuln=1.0
	advance_enemy_cast(e,float(e.cast.duration)+.1)
	assert(hp==start_health)
	a.position=e.origin
	invuln=0.0
	hero.position=a.position+Vector3(0,0,1.2)
	begin_enemy_cast(e,e.profile.attack)
	warning=e.warning
	hit_enemy(0,1.0,true)
	assert(e.cast.is_empty() and not warning.is_visible() and e.wind==0.0 and e.hp==original_health-1.0)
	e.hp=original_health
	# Safe settlement cancels the cast and leaves the player unharmed.
	begin_enemy_cast(e,e.profile.attack)
	warning=e.warning
	hero.position=Vector3(0,0,43)
	update_enemy(e,.1)
	assert(e.returning and e.cast.is_empty() and not warning.is_visible() and hp==start_health)
	e.returning=false
	a.position=e.origin
	if index==6:
		e.sequence=0
		assert(EnemyCombat.attack_for(e,2.0)=="warden_slam")
		assert(EnemyCombat.attack_for(e,9.0)=="warden_ray")
		e.sequence=1
		assert(EnemyCombat.attack_for(e,2.0)=="warden_ray")
		e.sequence=2
		assert(EnemyCombat.attack_for(e,2.0)=="warden_nova")
		e.hp=e.max*.49
		hero.position=a.position+Vector3(0,0,4)
		begin_enemy_cast(e,"warden_ray")
		assert(e.cast.duration<float(EnemyCombat.ATTACKS.warden_ray.wind) and e.cast.damage>float(EnemyCombat.ATTACKS.warden_ray.damage))
		var locked:Dictionary=e.cast.duplicate()
		hero.position=a.position+Vector3(0,0,-5)
		advance_enemy_cast(e,float(locked.duration))
		assert(hp==start_health)
		e.hp=original_health
	# Test obstacle steering by putting a temporary obstacle just ahead of the enemy.
	var goal:Vector3=a.position+Vector3(1.2,0,0)
	obstacles.append(Vector3(a.position.x+.75,.32,a.position.z))
	var old:Vector3=a.position
	var moved:=enemy_move(e,goal,.35)
	assert(not moved or (a.position.distance_to(old)<=.36 and Vector2(a.position.x-obstacles[-1].x,a.position.z-obstacles[-1].z).length()>=obstacles[-1].y+.28))
	obstacles.pop_back()
	a.position=e.origin
	# Exercise the actual dodge action, not just its hit-test immunity flag.
	hero.position=Vector3(0,0,13)
	hero.rotation.y=PI
	dash_cd=0
	dodge()
	assert(dash_cd>0 and invuln>=.80 and hero.position.z>13)
	dash_cd=0
	e.cd=.6
	e.strike=0
	e.returning=false
	hero.position=Vector3(0,0,43)
	hp=start_health
	invuln=0.0

func press_menu_button(title:String)->bool:
	if not is_instance_valid(overlay): return false
	for control in overlay.find_children("*","Button",true,false):
		if control.text==title and not control.disabled:
			control.pressed.emit()
			return true
	return false

func contract_reachability_qa(extra:Array[Vector3]=[]):
	# Flood a coarse walking grid from the open road, checking real obstacle rules
	# and a midpoint per segment. Every new field site must be reachable.
	var pending:Array[Vector3]=[]
	for site in contracts.sites: pending.append(site.n.position)
	pending.append_array(extra)
	var start:=Vector2i(0,13)
	var open:Array[Vector2i]=[start]
	var seen:Dictionary={start:true}
	var cursor:=0
	while cursor<open.size() and not pending.is_empty():
		var cell:=open[cursor]
		cursor+=1
		var p:=Vector3(cell.x*1.5,0,cell.y*1.5)
		for i in range(pending.size()-1,-1,-1):
			if p.distance_to(pending[i])<2.55: pending.remove_at(i)
		for direction in [Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]:
			var next:Vector2i=cell+direction
			if seen.has(next) or abs(next.x)>32 or abs(next.y)>36: continue
			seen[next]=true
			var candidate:=Vector3(next.x*1.5,0,next.y*1.5)
			if safe_position(candidate,p)!=candidate: continue
			var mid:=p.lerp(candidate,.5)
			if safe_position(mid,p)!=mid: continue
			open.append(next)
	assert(pending.is_empty(),"Unreachable contract site in region %d"%state.region)

func field_contracts_qa():
	for index in range(7):
		faction=FactionArt.REGION_PEOPLE[index]
		sub=0
		build="Warrior"
		stats=L.PRESETS[build].duplicate()
		state={"name":"Contract QA","faction":faction,"sub":sub,"build":build,"stats":stats.duplicate(),"region":index,"found":0,"collected":[],"kills":0,"level":3,"xp":10,"gold":100,"relics":[],"ending":-1}
		remove_overlay()
		make_region(index)
		var q:=FieldContracts.job(index)
		# Legacy saves do not gain fields until the player accepts a contract.
		assert(not state.has("field_contracts") and contracts.status()=="available")
		assert(contracts.giver.get_meta("contract_giver")==q.id and contracts.sites.size()==q.sites.size())
		assert(contracts.map_positions().size()==1 and contracts.map_positions()[0]==contracts.giver.position)
		assert(safe_position(contracts.giver.position,Vector3(999,0,999))==contracts.giver.position)
		contract_reachability_qa()
		var before:=state.duplicate(true)
		assert(not contracts.accept() and not contracts.claim() and state==before)
		assert(not FieldContracts.accept(state,(index+1)%7) and state==before)
		hero.position=contracts.giver.position
		assert(context_prompt().contains(q.giver))
		interact()
		assert(not active and press_menu_button("Accept contract"))
		assert(contracts.status()=="active" and FieldContracts.record(read_save(),index).status=="active")
		assert(not contracts.accept())
		close_menu()
		assert(contracts.map_positions().size()==q.sites.size())
		hero.position=Vector3(0,0,43)
		assert(not contracts.claim())
		match String(q.mode):
			"escort":
				hero.position=contracts.sites[0].n.position
				interact()
				assert(contracts.escort_started and contracts.escort_destination.visible)
				var n:Node3D=contracts.sites[0].n
				var p:=n.position
				hero.position=Vector3(0,0,43)
				contracts.update(.1)
				assert(n.position==p and contracts.escort_waiting and contracts.summary().contains("Waiting"))
				assert((n.get_meta("anim") as AnimationPlayer).current_animation=="Idle")
				hero.position=n.position
				contracts.update(.12)
				assert(n.position.distance_to(p)>.01 and not contracts.escort_waiting)
				contracts.menu()
				assert(press_menu_button("Regroup survivor at the causeway") and active)
				assert(contracts.status()=="active" and not contracts.escort_started and n.position==p)
				hero.position=n.position
				interact()
				assert(contracts.escort_started)
				state=read_save()
				make_region(index)
				assert(contracts.status()=="active" and not contracts.escort_started)
				hero.position=contracts.sites[0].n.position
				interact()
				# Walk the real causeway from origin to refuge instead of keeping
				# the player artificially glued to the NPC each test tick.
				var finish:=Vector3(0,0,32)
				for tick in range(360):
					var dt:=1.0/30.0
					hero.position=safe_position(hero.position.move_toward(finish,dt*7.5),hero.position)
					contracts.update(dt)
					if contracts.status()=="ready": break
				assert(contracts.status()=="ready" and contracts.sites[0].n.position.z>SAFE_EDGE and not contracts.escort_started)
				assert(not contracts.escort_destination.visible and contracts.sites[0].plate.text=="Survivor • safe")
				assert(contracts.target_caption()=="Claim: Tidewatch Scout" and contracts.giver_plate.text.contains("Claim reward"))
				assert(message.begins_with("Quest objective complete!"))
				var rescued:Node3D=contracts.sites[0].n
				assert((rescued.get_meta("anim") as AnimationPlayer).current_animation=="Idle")
				contracts.update(.5)
				assert((rescued.get_meta("anim") as AnimationPlayer).current_animation=="Idle")
				state=read_save()
				make_region(index)
				assert(contracts.status()=="ready" and (contracts.sites[0].n.get_meta("anim") as AnimationPlayer).current_animation=="Idle")
				assert(contracts.sites[0].plate.visible and contracts.sites[0].plate.text=="Survivor • safe")

			"defend":
				var center:Vector3=contracts.sites[0].n.position
				hero.position=center+Vector3(0,0,1.8)
				interact()
				assert(contracts.wave==1 and contracts.remaining_foes()==2 and is_instance_valid(contracts.defense_ring))
				var e:Dictionary=enemies[-1]
				assert(e.contract_foe and e.n.get_meta("contract_foe"))
				assert(safe_position(e.origin,Vector3(999,0,999))==e.origin)
				hero.position=e.n.position+Vector3(0,0,1.0)
				begin_enemy_cast(e,e.profile.attack)
				var warning:MeshInstance3D=e.warning
				hero.position=Vector3(0,0,43)
				contracts.update(.1)
				assert(contracts.wave==0 and contracts.remaining_foes()==0 and not warning.is_visible())
				assert(contracts.status()=="active" and state.kills==0 and state.gold==100)
				hero.position=center+Vector3(0,0,1.8)
				interact()
				assert(contracts.wave==1)
				# Reawakening/reload restarts the live encounter, never the accepted quest.
				state=read_save()
				make_region(index)
				assert(contracts.status()=="active" and contracts.wave==0 and contracts.remaining_foes()==0)
				center=contracts.sites[0].n.position
				hero.position=center+Vector3(0,0,1.8)
				interact()
				for w in range(1,3):
					assert(contracts.wave==w and contracts.remaining_foes()==2)
					var attacks:=0
					while contracts.remaining_foes()>0 and attacks<40:
						var target:Dictionary=enemies.filter(func(x): return x.get("contract_foe",false))[0]
						hero.position=target.n.position
						locked_target=target.n
						cooldown=0
						attack(false)
						attacks+=1
					assert(contracts.remaining_foes()==0)
					assert(state.kills==0 and state.gold==100 and state.xp==10 and state.get("inventory",[]).is_empty())
					if w==1:
						assert(contracts.wave_delay>0 and contracts.status()=="active")
						hero.position=center+Vector3(0,0,1.8)
						contracts.update(1.0)
				assert(contracts.status()=="ready" and contracts.wave==0 and not is_instance_valid(contracts.defense_ring))
				assert(enemies.size()==L.REGIONS[index].count)
			_:
				var ids:Array=q.order.duplicate() if q.mode=="order" else range(q.sites.size())
				if q.mode=="order":
					hero.position=contracts.sites[0].n.position
					var snapshot:=state.duplicate(true)
					interact()
					assert(state==snapshot and message.begins_with("Circuit unchanged"))
				for i in range(ids.size()):
					var id:int=ids[i]
					hero.position=contracts.sites[id].n.position+Vector3(0,0,1.75)
					assert(context_prompt().begins_with("E   "+str(q.sites[id].action)))
					interact()
					assert(id in FieldContracts.record(state,index).steps)
					var snapshot:=state.duplicate(true)
					assert(not contracts.activate_site(id) and state==snapshot)
					if i==0:
						state=read_save()
						make_region(index)
						assert(id in FieldContracts.record(state,index).steps)
						assert(not contracts.sites[id].plate.visible)
				assert(contracts.status()=="ready")
		assert(FieldContracts.record(read_save(),index).status=="ready")
		assert(contracts.map_positions().size()==1 and contracts.map_positions()[0]==contracts.giver.position)
		assert(contracts.target_caption()=="Claim: "+q.giver and contracts.giver_marker.text=="?")
		assert(contracts.giver_plate.text.contains("Claim reward") and contracts.giver_marker.modulate==FieldContracts.TURN_IN_COLOR)
		hero.position=Vector3(0,0,43)
		assert(not contracts.claim())
		hero.position=contracts.giver.position
		var gold_before:int=state.gold
		var tonic_before:=Crafting.tonic_count(state)
		var expected:=state.duplicate(true)
		Progression.add_xp(expected,int(q.xp))
		interact()
		assert(press_menu_button("Claim reward"))
		assert(state.gold==gold_before+int(q.gold) and state.level==expected.level and state.xp==expected.xp)
		assert(Crafting.tonic_count(state)==tonic_before+int(q.tonics))
		assert(contracts.status()=="done" and contracts.map_positions().is_empty())
		var claimed:=state.duplicate(true)
		assert(not contracts.claim() and not contracts.accept() and state==claimed)
		close_menu()
		state=read_save()
		make_region(index)
		assert(contracts.status()=="done" and contracts.map_positions().is_empty())
		assert(not contracts.giver_marker.visible and not contracts.sites[0].plate.visible)
	# An unfinished contract no longer blocks onward travel; a real visit back
	# from the next Waystone restores its accepted status.
	state={"name":"Travel QA","faction":faction,"sub":sub,"build":build,"stats":stats.duplicate(),"region":1,"found":3,"collected":[0,1,2],"kills":L.REGIONS[1].count,"level":3,"xp":0,"gold":0,"relics":[],"ending":-1}
	make_region(1)
	hero.position=contracts.giver.position
	assert(contracts.accept())
	hero.position=gate.position
	interact()
	assert(state.region==1)
	walk_region_qa(2)
	assert(state.region==2 and active)
	assert(FieldContracts.record(state,1).status=="active" and contracts.status()=="available")
	hero.position=WaystoneArt.ARRIVAL
	assert(waystone_travel(1) and contracts.status()=="active")

func walk_region_qa(destination:int):
	# Use the same rebase as continuous movement, including discovery and saves.
	place_outdoors(Land.SITES[destination]+Vector3(0,0,43),0.)
	overland_step()
	assert(state.region==destination)

func press_waystone_destination(index:int)->bool:
	if not is_instance_valid(overlay): return false
	for control in overlay.find_children("*","Button",true,false):
		if control.get_meta("waystone_destination",-1)==index and not control.disabled:
			control.pressed.emit()
			return true
	return false

func waystone_arrive_qa(index:int):
	hero.position=WaystoneArt.ARRIVAL
	assert(near_waystone() and context_prompt()=="E   Waystone travel")
	interact()
	assert(not active and press_waystone_destination(index))
	assert(active and state.region==index and hero.position==WaystoneArt.ARRIVAL)

func waystone_qa():
	faction=0
	sub=0
	build="Warrior"
	stats=L.PRESETS[build].duplicate()
	# Real legacy JSON with a partial current region and earlier completion.
	var old:Dictionary={"name":"Legacy QA","faction":0,"sub":0,"build":build,"stats":stats.duplicate(),"region":2,"found":1,"collected":[2],"kills":2,"caches":[1],"level":4,"xp":33,"gold":77,"relics":[L.REGIONS[0].reward,L.REGIONS[1].reward],"ending":-1,"gathered_sites":{"0":[1,4],"2":[3]},"survey_claimed":[0],"field_contracts":{"heartwood":{"status":"active","steps":[1]}}}
	var original_text:=JSON.stringify(old)
	var f:=FileAccess.open(save_path,FileAccess.WRITE)
	f.store_string(original_text)
	f.close()
	var historical:=read_save()
	assert(FileAccess.get_file_as_string(save_path)==original_text)
	assert(historical.frontier==2 and historical.defeated==[0,1])
	assert(historical.collected==[2] and historical.caches==[1] and historical.gold==77 and historical.xp==33)
	assert(RegionProgress.record(historical,0)==RegionProgress.complete(0,[0,1]))
	assert(RegionProgress.record(historical,1)==RegionProgress.complete(1,[0,1]))
	assert(historical.cleared_regions==[0,1] and historical.relics==old.relics)
	assert(Crafting.gathered(historical,0)==[1,4] and Crafting.survey_done(historical,0))
	assert(FieldContracts.record(historical,1).steps==[1])
	resume_save()
	var backup:String=save_path+".pre-waystones-"+original_text.sha256_text().left(12)+".bak"
	assert(FileAccess.get_file_as_string(backup)==original_text)
	assert(state.region==2 and enemies.size()==3 and shards.size()==2 and caches.size()==1)
	assert(read_save().region_progress==state.region_progress)
	assert(state.gold==77 and state.xp==33)
	waystone_arrive_qa(1)
	assert(state.found==3 and enemies.is_empty() and caches.is_empty() and contracts.status()=="active")
	assert(FieldContracts.record(state,1).steps==[1] and state.gold==77)
	waystone_arrive_qa(2)
	assert(state.defeated==[0,1] and state.collected==[2] and state.caches==[1])
	DirAccess.remove_absolute(backup)
	# New campaign: one unlocked hub, no skipping ahead and no remote travel.
	state={"name":"Waystone QA","faction":0,"sub":0,"build":build,"stats":stats.duplicate(),"region":0,"found":0,"collected":[],"kills":0,"level":1,"xp":0,"gold":0,"relics":[],"ending":-1}
	make_region(0)
	assert(state.frontier==0 and not RegionProgress.unlocked(state,1))
	hero.position=gate.position
	interact()
	assert(state.region==0 and state.frontier==0)
	hero.position=WaystoneArt.ARRIVAL
	interact()
	assert(not active and not press_waystone_destination(1) and not waystone_travel(1))
	close_menu()
	hero.position=contracts.giver.position
	assert(contracts.accept())
	hero.position=caches[0].position
	interact()
	assert(state.caches==[0])
	hero.position=resource_nodes[0].n.position
	interact()
	assert(Crafting.gathered(state,0)==[0])
	while not shards.is_empty():
		hero.position=shards[0].position
		interact()
	while not enemies.is_empty(): hit_enemy(0,9999,false)
	hero.position=gate.position
	var before_gate_gold:int=state.gold
	var before_gate_xp:=state.duplicate(true)
	Progression.add_xp(before_gate_xp,65)
	interact()
	assert(state.region==0)
	walk_region_qa(1)
	assert(state.region==1 and state.frontier==1 and state.gold==before_gate_gold+35 and state.relics.size()==1)
	assert(state.level==before_gate_xp.level and state.xp==before_gate_xp.xp)
	# Kill the last actual guardian out of spawn order to prove exact identity
	# survives travel instead of suppressing the first N enemies.
	var last_id:int=enemies[-1].campaign_id
	hit_enemy(enemies.size()-1,9999,false)
	assert(state.defeated==[last_id] and state.kills==1)
	hero.position=shards[-1].position
	interact()
	assert(state.collected==[2])
	hero.position=caches[1].position
	interact()
	assert(state.caches==[1])
	hero.position=resource_nodes[1].n.position
	interact()
	assert(Crafting.gathered(state,1)==[1])
	hero.position=contracts.giver.position
	assert(contracts.accept())
	hero.position=contracts.sites[1].n.position
	interact()
	assert(FieldContracts.record(state,1).steps==[1])
	var shared:Dictionary=state.duplicate(true)
	hero.position=Vector3(0,0,10)
	waystone_menu()
	assert(not press_waystone_destination(0) and not waystone_travel(0))
	close_menu()
	waystone_arrive_qa(0)
	assert(state.frontier==1 and state.kills==L.REGIONS[0].count and shards.is_empty() and enemies.is_empty())
	assert(caches.size()==1 and caches[0].get_meta("cache_id")==1 and resource_nodes.size()==8 and contracts.status()=="active")
	assert(state.gold==shared.gold and state.xp==shared.xp and state.inventory==shared.inventory and state.relics==shared.relics)
	# The remaining earlier chest is lootable once, and the old gate is free
	# to cross again without awarding its completion gold, XP or relic.
	hero.position=caches[0].position
	interact()
	var no_duplicate:=state.duplicate(true)
	hero.position=gate.position
	interact()
	assert(state.region==0)
	walk_region_qa(1)
	assert(state.region==1 and state.gold==no_duplicate.gold and state.xp==no_duplicate.xp and state.relics==no_duplicate.relics)
	assert(state.defeated==[last_id] and enemies.size()==L.REGIONS[1].count-1)
	assert(not enemies.any(func(e): return e.campaign_id==last_id))
	assert(enemies.any(func(e): return e.campaign_id==0))
	assert(state.collected==[2] and shards.size()==2 and caches.size()==1 and caches[0].get_meta("cache_id")==0)
	assert(resource_nodes.size()==8 and FieldContracts.record(state,1).steps==[1])
	var reload:=read_save()
	assert(reload.region==1 and reload.frontier==1 and reload.defeated==[last_id])
	state=reload
	make_region(1)
	assert(not enemies.any(func(e): return e.campaign_id==last_id))
	waystone_arrive_qa(0)
	assert(caches.is_empty() and state.found==3 and state.kills==L.REGIONS[0].count)
	waystone_arrive_qa(1)
	assert(state.defeated==[last_id] and FieldContracts.record(state,1).steps==[1])
	# An invalid new ledger must not reset claimed zones.
	var damaged:=state.duplicate(true)
	damaged.region_progress.erase("0")
	assert(not RegionProgress.normalize_save(damaged))

func mastery_qa():
	# Exercise real game combat, not only table values. Every skill is
	# level/cooldown/resource gated and works on the normal enemy records.
	faction=0
	sub=0
	for style in Progression.SIGNATURES:
		build=style
		stats=L.PRESETS[build].duplicate()
		hero_name="Mastery QA"
		state={"name":hero_name,"faction":0,"sub":0,"build":build,"stats":stats.duplicate(),"region":0,"found":0,"collected":[],"kills":0,"level":1,"xp":0,"gold":100,"relics":[],"ending":-1}
		make_region(0)
		var first:Dictionary=enemies[0]
		var second:Dictionary=enemies[1]
		var third:Dictionary=enemies[2]
		var fourth:Dictionary=enemies[3]
		for e in enemies: e.hp=5000.0;e.max=5000.0
		first.n.position=Vector3(0,0,-10)
		second.n.position=Vector3(5.5,0,-10)
		third.n.position=Vector3(11,0,-10)
		fourth.n.position=Vector3(-24,0,-25)
		for e in enemies: e.origin=e.n.position
		hero.position=Vector3(0,0,-8.5)
		locked_target=first.n
		var a:=masteries.ability(0)
		var b:=masteries.ability(1)
		assert(not masteries.cast(0) and not masteries.cast(1) and energy==100 and masteries.cooldowns==[0.0,0.0])
		state.level=3
		assert(masteries.unlocked(0) and not masteries.unlocked(1) and not masteries.cast(1))
		state.level=5
		hero.position=Vector3(0,0,43)
		assert(not masteries.cast(0) and energy==100)
		hero.position=Vector3(0,0,-8.5)
		locked_target=fourth.n
		assert(not masteries.cast(0) and energy==100)
		locked_target=first.n
		energy=0
		assert(not masteries.cast(0) and not masteries.cast(1))
		energy=100
		var damage:=masteries.base_damage()
		var before:float=first.hp
		assert(masteries.cast(0) and energy==100-float(a.cost))
		assert(player_action==a.id and has_skill_fx(a.id) and masteries.cooldowns[0]==a.cd)
		var ap:AnimationPlayer=hero.get_meta("anim")
		assert(ap.current_animation==PlayerActions.clip(a.id))
		var paid:float=energy
		assert(not masteries.cast(0) and energy==paid)
		match style:
			"Warrior":
				assert(is_equal_approx(first.hp,before-damage*.85) and masteries.target_status(first).contains("Sundered"))
				before=first.hp
				hit_enemy(0,20.0,false)
				assert(is_equal_approx(first.hp,before-25.0))
				energy=100
				assert(masteries.cast(1) and energy==80 and masteries.guard_time==5.0)
				var expected:=maxf(3,9-float(stats[2]-8)*.4)*.5
				hp=max_hp()
				var hp_before:=hp
				begin_enemy_cast(first,"swipe")
				advance_enemy_cast(first,first.wind+.01)
				assert(is_equal_approx(hp,hp_before-expected) and energy==100 and masteries.guard_refunded)
				energy=40
				begin_enemy_cast(first,"swipe")
				advance_enemy_cast(first,first.wind+.01)
				assert(energy==40)
				masteries.update(6.1)
				assert(masteries.guard_time==0 and masteries.target_status(first).is_empty())
			"Mage":
				assert(is_equal_approx(first.hp,before-damage*.7) and masteries.slow_factor(first)==.45 and masteries.target_status(first).contains("Chilled"))
				var test_boss:Dictionary={"profile":EnemyCombat.profile(6,0),"chill":4.0}
				assert(masteries.slow_factor(test_boss)==.75)
				hero.position=Vector3(0,0,-2)
				first.cd=2.0
				var p:Vector3=first.n.position
				update_enemy(first,.1)
				assert(is_equal_approx(first.n.position.distance_to(p),float(first.profile.speed)*.1*.45))
				first.n.position=p
				hero.position=Vector3(0,0,-8.5)
				before=first.hp
				energy=100
				assert(masteries.cast(1))
				assert(is_equal_approx(first.hp,before-damage*1.35*1.35))
				assert(is_equal_approx(second.hp,5000-damage*1.1) and is_equal_approx(third.hp,5000-damage*.85) and fourth.hp==5000)
				masteries.update(5.1)
				assert(masteries.slow_factor(first)==1.0 and masteries.target_status(first).is_empty())
			"Rogue":
				assert(is_equal_approx(first.hp,before-damage*.6) and masteries.target_status(first).contains("Venom"))
				before=first.hp
				masteries.update(.99)
				assert(first.hp==before)
				masteries.update(.02)
				assert(is_equal_approx(first.hp,before-damage*.30))
				before=first.hp
				energy=100
				assert(masteries.cast(1) and invuln>=.75)
				assert(is_equal_approx(first.hp,before-damage*1.55*1.4))
				before=first.hp
				masteries.update(3.0)
				assert(is_equal_approx(first.hp,before-damage*.30*3) and masteries.target_status(first).is_empty())
				# Clean full-health targets take baseline finisher damage;
				# unpoisoned low-health targets still receive the execute bonus.
				first.hp=5000.0
				masteries.cooldowns[1]=0
				energy=100
				assert(masteries.cast(1) and is_equal_approx(first.hp,5000-damage*1.55))
				first.hp=1600.0
				masteries.cooldowns[1]=0
				energy=100
				assert(masteries.cast(1) and is_equal_approx(first.hp,1600-damage*1.55*1.4))
				masteries.cooldowns[0]=0
				energy=100
				assert(masteries.cast(0))
				before=first.hp
				hero.position=Vector3(0,0,43)
				masteries.update(1.1)
				assert(first.hp==before and masteries.target_status(first).is_empty())
				hero.position=Vector3(0,0,-8.5)
				# A lethal venom tick uses ordinary campaign kill, XP and save once.
				masteries.cooldowns[0]=0
				energy=100
				first.hp=damage*.60+damage*.15
				assert(masteries.cast(0))
				assert(state.kills==0)
				masteries.update(1.1)
				assert(state.kills==1 and state.defeated==[0] and enemies.size()==3)
				var gold:int=state.gold
				var xp:int=state.xp
				masteries.update(4.0)
				assert(state.gold==gold and state.xp==xp and read_save().defeated==[0])
			"Cleric":
				assert(is_equal_approx(first.hp,before-damage*.75) and masteries.target_status(first).contains("Judged"))
				hp=20
				hit_enemy(0,40.0,false)
				assert(is_equal_approx(hp,27.2))
				second.n.position=Vector3(2,0,-10)
				var old_second:float=second.hp
				var old_third:float=third.hp
				energy=100
				hp=20
				assert(masteries.cast(1) and masteries.field_ticks==4)
				assert(masteries.field_origin==hero.position and has_skill_fx("dawnfield"))
				masteries.update(.99)
				assert(hp==20 and second.hp==old_second)
				masteries.update(.02)
				assert(hp>20 and is_equal_approx(second.hp,old_second-damage*.34) and third.hp==old_third and masteries.field_ticks==3)
				hero.position=Vector3(0,0,43)
				var healed:=hp
				old_second=second.hp
				masteries.update(1.0)
				assert(hp==healed and second.hp==old_second and masteries.target_status(first).is_empty())
				hero.position=masteries.field_origin
				masteries.update(2.1)
				assert(masteries.field_ticks==0 and is_equal_approx(second.hp,old_second-damage*.34*2))
		assert(player_action==b.id or (style=="Rogue" and player_action==a.id))
		assert(has_skill_fx(b.id))
		masteries.update(20.0)
		assert(masteries.cooldowns==[0.0,0.0] and masteries.guard_time==0 and masteries.field_ticks==0)
		# Effects/cooldowns are transient, old saves need no schema migration.
		save_game()
		state=read_save()
		make_region(0)
		assert(masteries.cooldowns==[0.0,0.0] and masteries.player_status().is_empty())
		for e in enemies: assert(masteries.target_status(e).is_empty())
		assert(not state.has("masteries") and state.level==5 and masteries.unlocked(0) and masteries.unlocked(1))
	# Custom builds inherit the proper class kit from their highest attribute.
	build="Custom"
	stats=L.PRESETS["Mage"].duplicate()
	assert(masteries.style()=="Mage" and masteries.ability(0).id=="frostbind")

func hunt_qa():
	# Old cleared campaigns obtain the repeatable activity without changing any
	# guardian or field-contract ledger. Every site is walkable in all regions.
	faction=0
	sub=0
	build="Mage"
	hero_name="Hunt QA"
	stats=L.PRESETS[build].duplicate()
	for index in range(7):
		state={"name":hero_name,"faction":0,"sub":0,"build":build,"stats":stats.duplicate(),"region":index,"found":3,"collected":[0,1,2],"kills":L.REGIONS[index].count,"level":8,"xp":0,"gold":100,"relics":[],"ending":-1,"cleared_regions":[index]}
		make_region(index)
		assert(hunts.status()=="available" and hunts.spots.size()==3 and enemies.is_empty())
		contract_reachability_qa(hunts.spots)
		var initial:=state.duplicate(true)
		hero.position=Vector3(0,0,10)
		assert(not hunts.accept() and not hunts.claim())
		hero.position=hunts.giver.position
		interact()
		assert(press_menu_button("Wilderness hunts"))
		assert(press_menu_button("Accept wilderness hunt") and active)
		assert(enemies.size()==3 and hunts.status()=="active" and not hunts.accept())
		# Test actual idle wandering in every region while the hero is safe.
		var wanderer:Dictionary=enemies[0]
		var origin:Vector3=wanderer.origin
		var traveled:=false
		for tick in range(80):
			update_enemy(wanderer,.10)
			assert(wanderer.n.position.z<SAFE_EDGE and wanderer.n.position.distance_to(origin)<4.25 and wanderer.cast.is_empty())
			if wanderer.n.position.distance_to(origin)>.5: traveled=true
		assert(traveled)
		var picked:Dictionary=enemies[2]
		var id:int=picked.hunt_id
		hero.position=picked.n.position
		locked_target=picked.n
		for j in range(20):
			if not enemies.has(picked): break
			cooldown=0
			attack(false)
		assert(enemies.size()==2 and hunts.record().defeated==[id])
		hunts.defeated(id)
		assert(hunts.record().defeated==[id] and state.gold==initial.gold and state.xp==initial.xp)
		var positions:=hunts.spots.duplicate()
		state=read_save()
		make_region(index)
		assert(hunts.spots==positions and hunts.record().defeated==[id] and enemies.size()==2)
		assert(not enemies.any(func(e): return e.hunt_id==id))
		if index==1:
			waystone_arrive_qa(0)
			assert(hunts.status()=="available" and enemies.is_empty())
			waystone_arrive_qa(1)
			assert(hunts.status()=="active" and enemies.size()==2 and hunts.record().defeated==[id])
		while not enemies.is_empty():
			hit_enemy(0,10000.0,false)
		assert(hunts.status()=="ready" and hunts.marker.text=="?" and state.kills==initial.kills and state.defeated==initial.defeated)
		assert(state.gold==initial.gold and state.xp==initial.xp and state.get("inventory",[])==initial.get("inventory",[]))
		state=read_save()
		make_region(index)
		assert(hunts.status()=="ready" and enemies.is_empty() and hunts.marker.text=="?")
		hero.position=Vector3(0,0,10)
		assert(not hunts.claim())
		hero.position=hunts.giver.position
		interact()
		assert(press_menu_button("Claim hunt reward") and active)
		assert(hunts.status()=="available" and hunts.record().runs==1 and not hunts.claim())
		assert(state.gold==initial.gold+hunts.reward_gold() and state.xp==hunts.reward_xp())
		for kind in Crafting.MATERIALS: assert(Crafting.count(state,kind)==2)
		assert(state.get("field_contracts",{})==initial.get("field_contracts",{}) and state.relics==initial.relics)
		state=read_save()
		make_region(index)
		assert(hunts.record().runs==1 and hunts.status()=="available" and enemies.is_empty())
		var damaged:=state.duplicate(true)
		damaged.wild_hunts[str(index)].defeated=[2]
		assert(not HuntRuntime.normalize_save(damaged))
		hero.position=hunts.giver.position
		assert(hunts.accept() and enemies.size()==3 and hunts.record().defeated.is_empty())
		assert(enemies.all(func(e): return e.campaign_id==-1 and not e.contract_foe and int(e.hunt_id)>=0))
	# A fresh region cannot be used to grind before progressing the story.
	state={"name":hero_name,"faction":0,"sub":0,"build":build,"stats":stats.duplicate(),"region":0,"found":0,"collected":[],"kills":0,"level":1,"xp":0,"gold":0,"relics":[],"ending":-1}
	make_region(0)
	assert(hunts.status()=="locked" and not hunts.accept() and enemies.size()==L.REGIONS[0].count)

func atlas_layout_qa():
	# Measure the real
	# control bounds after layout, including the longest unlocked routes.
	get_tree().root.size=Vector2i(1280,720)
	faction=0
	sub=0
	build="Warrior"
	stats=L.PRESETS[build].duplicate()
	state={"name":"Atlas QA","faction":0,"sub":0,"build":build,"stats":stats.duplicate(),"region":6,"found":0,"collected":[],"kills":0,"level":8,"xp":10,"gold":100,"relics":[],"ending":-1}
	state.survey_claimed=[0,1,2,3,4,5,6]
	state.field_contracts={"heartwood":{"status":"active","steps":[1]},"lumen":{"status":"ready","steps":[0]}}
	make_region(6)
	hero.position=WaystoneArt.ARRIVAL
	waystone_menu()
	# Allow containers to resolve minimum sizes and layout.
	for i in range(4): await get_tree().process_frame
	var viewport_rect:=get_viewport().get_visible_rect()
	print("Atlas viewport ",viewport_rect)
	var panel:=overlay.find_children("*","PanelContainer",true,false)[0] as Control
	print("Atlas panel ",panel.get_global_rect())
	assert(viewport_rect.encloses(panel.get_global_rect()))
	for c in overlay.find_children("*","Button",true,false):
		assert(viewport_rect.encloses(c.get_global_rect()))
		assert(c.get_global_rect().size.x>=c.get_combined_minimum_size().x)
	for c in overlay.find_children("*","Label",true,false):
		assert(viewport_rect.encloses(c.get_global_rect()))
		assert(c.size.y>=c.get_combined_minimum_size().y)
	print("PASS: atlas controls fit the 1280x720 viewport with all seven regions unlocked")
	DirAccess.remove_absolute(save_path)
	await finish_qa()

# Let the audio server and deferred region/menu deletion settle before
# shutting down an automated test, including fast headless exports.
func finish_qa():
	active=false
	sfx.stop()
	sfx.stream=null
	await get_tree().create_timer(.15).timeout
	get_tree().quit()

func qa_key(key:int)->InputEventKey:
	var e:=InputEventKey.new()
	e.physical_keycode=key
	e.pressed=true
	return e

func qa_mouse(button_index:int,pressed:bool)->InputEventMouseButton:
	var e:=InputEventMouseButton.new()
	e.button_index=button_index
	e.pressed=pressed
	e.position=Vector2(620,330)
	return e

func has_skill_fx(kind:String)->bool:
	for e in effects:
		if is_instance_valid(e.n) and e.n.get_meta("skill_fx","")==kind: return true
	return false

func journal_layout_qa(name:String):
	for i in range(4): await get_tree().process_frame
	var boundary:=get_viewport().get_visible_rect()
	var panel:=overlay.find_children("*","PanelContainer",true,false)[0] as Control
	assert(boundary.encloses(panel.get_global_rect()),name+" panel is clipped: "+str(panel.get_global_rect()))
	for child in overlay.find_children("*","Label",true,false):
		var c:Label=child
		assert(boundary.encloses(c.get_global_rect()),name+" label outside viewport")
		assert(c.size.x>=500.0 and c.size.y>=c.get_combined_minimum_size().y,name+" narrow or clipped label: "+c.text)
		assert(c.get_line_count()<=4,name+" excessive wrapping: "+c.text)
	for child in overlay.find_children("*","Button",true,false):
		var c:Button=child
		assert(boundary.encloses(c.get_global_rect()) and c.size.x>=c.get_combined_minimum_size().x,name+" button clipped: "+c.text)

func send_key_qa(key:int):
	var e:=qa_key(key)
	e.keycode=key
	Input.parse_input_event(e)
	await get_tree().process_frame
	var up:=InputEventKey.new()
	up.physical_keycode=key
	up.keycode=key
	up.pressed=false
	Input.parse_input_event(up)
	await get_tree().process_frame

func window_fit_qa():
	for i in range(4): await get_tree().process_frame
	var boundary:=get_viewport().get_visible_rect()
	var panel:=overlay.find_children("*","PanelContainer",true,false)[0] as Control
	assert(boundary.encloses(panel.get_global_rect()),"Panel clipped: "+overlay_screen+" "+str(panel.get_global_rect()))
	var tabs:=overlay.find_children("*","Button",true,false).filter(func(c): return c.has_meta("panel_tab"))
	assert(tabs.size()==5)
	for tab in tabs:
		assert(boundary.encloses(tab.get_global_rect()))
		assert(tab.disabled==(tab.get_meta("panel_tab")==overlay_screen))

func panel_keys_qa():
	var bindings:Dictionary={KEY_I:"pack",KEY_M:"atlas",KEY_K:"talents",KEY_J:"journal",KEY_L:"contract"}
	# Do not require Escape between panels; actual Godot input dispatch must
	# switch the view before GUI focus can swallow a hotkey.
	for key in bindings:
		await send_key_qa(key)
		assert(not active and overlay_screen==bindings[key],"Wrong screen after hotkey "+str(key))
		await window_fit_qa()
		if overlay_screen=="atlas":
			var map:Control=null
			for c in overlay.find_children("*","Control",true,false):
				if c.get_script()==LocalMap: map=c;break
			assert(is_instance_valid(map))
			assert(map.map_rect().has_point(map.project(hero.position)))
			assert(map.map_rect().has_point(map.project(contracts.giver.position)))
	# Same key toggles, B remains an inventory alias, and tabs switch too.
	await send_key_qa(KEY_L)
	assert(active and not is_instance_valid(overlay))
	await send_key_qa(KEY_B)
	assert(overlay_screen=="pack")
	var tab:Button=null
	for c in overlay.find_children("*","Button",true,false):
		if c.get_meta("panel_tab","")=="journal": tab=c;break
	assert(is_instance_valid(tab))
	tab.pressed.emit()
	assert(overlay_screen=="journal")
	await send_key_qa(KEY_ESCAPE)
	assert(active)
	die()
	await send_key_qa(KEY_I)
	assert(not active and overlay_screen=="" and not overlay_can_resume)
	assert(press_menu_button("Reawaken") and active)

func restoration_layout_qa(name:String):
	for i in range(4): await get_tree().process_frame
	var boundary:=get_viewport().get_visible_rect()
	var panel:=overlay.find_children("*","PanelContainer",true,false)[0] as Control
	assert(boundary.encloses(panel.get_global_rect()),name+" panel clipped: "+str(panel.get_global_rect()))
	for c in overlay.find_children("*","Label",true,false):
		assert(boundary.encloses(c.get_global_rect()) and c.size.y>=c.get_combined_minimum_size().y,name+" label clipped: "+c.text)
	for c in overlay.find_children("*","Button",true,false):
		assert(boundary.encloses(c.get_global_rect()) and c.size.x>=c.get_combined_minimum_size().x,name+" button clipped: "+c.text)

func interaction_qa():
	get_tree().root.size=Vector2i(1280,720)
	await restoration_layout_qa("Eldryth title")
	assert(not press_menu_button("Play local realm") and not press_menu_button("New reincarnation"))
	assert(press_menu_button("Settings") and press_menu_button("Back"))
	assert(trial.Entry.parse("8.8.8.8:24680").is_empty() and not trial.running)
	trial.create_traveler({"host":"127.0.0.1","port":24680})
	await restoration_layout_qa("First traveler")
	assert(press_menu_button("Back"))
	trial.entry_error("Unable to reach Eldryth.")
	await restoration_layout_qa("Unavailable realm")
	assert(press_menu_button("Back"))
	await send_key_qa(KEY_I)
	assert(not active and overlay_screen=="" and not overlay_can_resume)
	faction=0
	sub=0
	build="Warrior"
	hero_name="Reincarnate"
	stats=L.PRESETS[build].duplicate()
	# Recreate the user's exact quest-filled starting-region journal.
	state={"name":hero_name,"faction":0,"sub":0,"build":build,"stats":stats.duplicate(),"region":0,"found":3,"collected":[0,1,2],"kills":4,"level":2,"xp":0,"gold":65,"relics":[],"ending":-1}
	make_region(0)
	hero.position=contracts.giver.position
	interact()
	assert(not active and press_menu_button("Accept contract") and active)
	assert(contracts.status()=="active" and contracts.summary()=="Find survivor on the causeway")
	_input(qa_key(KEY_J))
	assert(not active and overlay_can_resume)
	await journal_layout_qa("accepted Shore contract journal")
	assert(press_menu_button("Field contract details"))
	await journal_layout_qa("accepted Shore contract details")
	_input(qa_key(KEY_ESCAPE))
	assert(active and not is_instance_valid(overlay))
	_input(qa_key(KEY_J))
	assert(press_menu_button("Return to game  [Esc]") and active)
	await panel_keys_qa()
	# Reproduce the second screenshot: a level-2 Mage with 2 fragments, all
	# guardians defeated and a READY escort saved from the previous build.
	build="Mage"
	stats=L.PRESETS[build].duplicate()
	state={"name":"Reincarnate","faction":0,"sub":0,"build":build,"stats":stats.duplicate(),"region":0,"found":2,"collected":[0,1],"kills":4,"level":2,"xp":0,"gold":60,"relics":[],"ending":-1,"field_contracts":{"lost":{"status":"ready","steps":[0]}}}
	make_region(0)
	assert(contracts.status()=="ready" and contracts.target_caption()=="Claim: Tidewatch Scout")
	hero.position=Vector3(0,0,29)
	await send_key_qa(KEY_L)
	await journal_layout_qa("ready escort from screenshot")
	assert(not press_menu_button("Claim reward"))
	assert(contracts.giver_plate.text.contains("Claim reward") and contracts.target_distance().contains("m"))
	await send_key_qa(KEY_M)
	await window_fit_qa()
	assert(overlay_screen=="atlas")
	await send_key_qa(KEY_ESCAPE)
	hero.position=contracts.giver.position
	interact()
	assert(press_menu_button("Claim reward") and active)
	assert(contracts.status()=="done" and state.gold==92 and not contracts.giver_marker.visible)
	assert(not contracts.claim())
	stats=L.PRESETS["Warrior"].duplicate()
	build="Warrior"
	# All seven journal and quest panels, including longest faction names,
	# accepted quests, and every relic, must fit, rather than wrapping per letter.
	for index in range(7):
		faction=FactionArt.REGION_PEOPLE[index]
		sub=1
		hero_name="WWWWWWWWWWWWWWWWWWWWWWWWWWWW"
		state={"name":hero_name,"faction":faction,"sub":sub,"build":build,"stats":stats.duplicate(),"region":index,"found":0,"collected":[],"kills":0,"level":7,"xp":0,"gold":100,"relics":[],"ending":-1}
		for j in range(index): state.relics.append(L.REGIONS[j].reward)
		make_region(index)
		hero.position=contracts.giver.position
		interact()
		await journal_layout_qa("available contract %d"%index)
		assert(press_menu_button("Accept contract") and active)
		journal()
		await journal_layout_qa("active journal %d"%index)
		assert(press_menu_button("Field contract details"))
		await journal_layout_qa("active contract %d"%index)
		_input(qa_key(KEY_ESCAPE))
		FieldContracts.write_record(state,index,{"status":"ready","steps":range(FieldContracts.sites(index).size())})
		contracts.refresh()
		contracts.menu()
		await journal_layout_qa("ready contract %d"%index)
		assert(contracts.target_caption().begins_with("Claim: "))
		_input(qa_key(KEY_ESCAPE))
		assert(active and not is_instance_valid(overlay))
	# Validate the restoration dialogue, confirmation, active/ready route and maps at 1280x720.
	faction=0
	state={"name":"Restoration layout QA","faction":0,"sub":0,"build":build,"stats":stats.duplicate(),"region":2,"found":0,"collected":[],"kills":0,"level":4,"xp":0,"gold":120,"relics":[],"ending":-1}
	make_region(2)
	hero.position=restoration.steward.position
	interact()
	await restoration_layout_qa("locked restoration")
	close_menu()
	for i in range(3):
		hero.position=resource_nodes[0].n.position
		interact()
	hero.position=restoration.steward.position
	interact()
	await restoration_layout_qa("available projects and route")
	assert(press_menu_button("Contribute"))
	await restoration_layout_qa("confirmation")
	assert(press_menu_button("Confirm contribution"))
	await restoration_layout_qa("tier one restoration")
	assert(press_menu_button("Accept reclamation route"))
	journal()
	await journal_layout_qa("active reclamation journal")
	assert(press_menu_button("Reclamation • "+restoration.summary()))
	await restoration_layout_qa("active route away")
	close_menu()
	hero.position=restoration.steward.position
	interact()
	await restoration_layout_qa("active route")
	assert(press_menu_button("Local map"))
	await window_fit_qa()
	close_menu()
	while not restoration.sites.is_empty():
		hero.position=restoration.sites[0].n.position
		interact()
	hero.position=restoration.steward.position
	interact()
	await restoration_layout_qa("ready reclamation")
	assert(press_menu_button("Claim reclamation reward"))
	close_menu()
	journal()
	await journal_layout_qa("restoration journal after claim")
	close_menu()
	# The same hotkeys open distinct screens in the vault; no stale outdoor guide pointers.
	faction=0
	state={"name":"Vault layout QA","faction":0,"sub":0,"build":build,"stats":stats.duplicate(),"region":0,"found":0,"collected":[],"kills":0,"level":2,"xp":0,"gold":40,"relics":[],"ending":-1}
	make_region(0)
	hero.position=delve.ENTRY
	interact()
	assert(press_menu_button("Enter Echo Vault"))
	for key in [KEY_I,KEY_M,KEY_J,KEY_L,KEY_K]:
		await send_key_qa(key)
		assert(not active and overlay_screen==panel_binding(key))
		await window_fit_qa()
	await send_key_qa(KEY_ESCAPE)
	assert(active and delve.active)
	delve.leave()
	# Max-content cleared-region journal and hunt panels, including simultaneous
	# active field contract and hunting tracker; real map and turn-in navigation.
	faction=0
	sub=0
	hero_name="Cartographer QA"
	state={"name":hero_name,"faction":0,"sub":0,"build":build,"stats":stats.duplicate(),"region":6,"found":3,"collected":[0,1,2],"kills":1,"level":8,"xp":0,"gold":100,"relics":[],"ending":2,"cleared_regions":[6]}
	for j in range(6): state.relics.append(L.REGIONS[j].reward)
	make_region(6)
	journal()
	await journal_layout_qa("cleared journal with hunt")
	assert(press_menu_button("Wilderness hunts • Repeatable hunt available"))
	await journal_layout_qa("hunt available remote")
	assert(not press_menu_button("Accept wilderness hunt"))
	close_menu()
	hero.position=hunts.giver.position
	interact()
	assert(press_menu_button("Wilderness hunts"))
	await journal_layout_qa("hunt available at Cartographer")
	assert(press_menu_button("Accept wilderness hunt"))
	journal()
	assert(press_menu_button("Wilderness hunts • Marked foes  0 / 3"))
	await journal_layout_qa("active hunt details")
	assert(press_menu_button("Map & hunt locations"))
	await window_fit_qa()
	close_menu()
	while not enemies.is_empty(): hit_enemy(0,10000.0,false)
	interact()
	await journal_layout_qa("ready hunt reward")
	assert(press_menu_button("Claim hunt reward") and active)
	# Real key routing and hotbar selection for both new mastery slots.
	for style in Progression.SIGNATURES:
		faction=0
		build=style
		stats=L.PRESETS[style].duplicate()
		state={"name":"Mastery UI QA","faction":0,"sub":0,"build":build,"stats":stats.duplicate(),"region":0,"found":0,"collected":[],"kills":0,"level":5,"xp":0,"gold":0,"relics":[],"ending":-1}
		make_region(0)
		await send_key_qa(KEY_K)
		await window_fit_qa()
		assert(press_menu_button("Class abilities • levels 2, 3 and 5"))
		await journal_layout_qa("class abilities "+style)
		assert(press_menu_button("Back to Soul talents"))
		await send_key_qa(KEY_ESCAPE)
		var foe:Dictionary=enemies[0]
		foe.hp=5000.0
		foe.max=5000.0
		hero.position=foe.n.position+Vector3(0,0,1.0)
		locked_target=foe.n
		await send_key_qa(KEY_6)
		assert(masteries.cooldowns[0]>0 and player_action==masteries.ability(0).id)
		await send_key_qa(KEY_7)
		assert(masteries.cooldowns[1]>0 and player_action==masteries.ability(1).id)
		for slot in [5,6]:
			masteries.cooldowns[slot-5]=0
			energy=100
			var click:=qa_mouse(MOUSE_BUTTON_LEFT,true)
			click.position=field_hud.hot_rect(slot).get_center()
			assert(field_hud.hot_slot(click.position)==slot)
			_unhandled_input(click)
			assert(masteries.cooldowns[slot-5]>0 and player_action==masteries.ability(slot-5).id)
		for slot in range(8):
			assert(get_viewport().get_visible_rect().encloses(field_hud.hot_rect(slot)))
	build="Warrior"
	stats=L.PRESETS[build].duplicate()
	# Actual camera event handler: RMB is free to orbit and cannot spend energy
	# or hit the enemy; pitch, yaw and real camera position change together.
	faction=0
	sub=0
	hero_name="Camera QA"
	state={"name":hero_name,"faction":0,"sub":0,"build":build,"stats":stats.duplicate(),"region":0,"found":0,"collected":[],"kills":0,"level":2,"xp":0,"gold":0,"relics":[],"ending":-1}
	make_region(0)
	var target:Dictionary=enemies[0]
	target.hp=10000.0
	hero.position=target.n.position+Vector3(0,0,1.5)
	locked_target=target.n
	cam.position=hero.position+Vector3(1.35,camera_pitch,camera_dist)
	var camera_before:Vector3=cam.position
	var pitch_before:=camera_pitch
	var energy_before:=energy
	var health_before:float=target.hp
	_unhandled_input(qa_mouse(MOUSE_BUTTON_RIGHT,true))
	assert(camera_drag_button==MOUSE_BUTTON_RIGHT and energy==energy_before and target.hp==health_before and cooldown==0)
	var motion:=InputEventMouseMotion.new()
	motion.relative=Vector2(90,-44)
	motion.screen_relative=motion.relative
	_unhandled_input(motion)
	assert(camera_yaw<-.5 and camera_pitch<pitch_before)
	_process(.1)
	assert(cam.position.distance_to(camera_before)>1.0)
	_input(qa_mouse(MOUSE_BUTTON_RIGHT,false))
	assert(camera_drag_button==0)
	var yaw_after:=camera_yaw
	_unhandled_input(motion)
	assert(camera_yaw==yaw_after)
	_unhandled_input(qa_mouse(MOUSE_BUTTON_MIDDLE,true))
	assert(camera_drag_button==MOUSE_BUTTON_MIDDLE)
	_input(qa_key(KEY_J))
	assert(camera_drag_button==0 and not active)
	_input(qa_key(KEY_ESCAPE))
	assert(active)
	_unhandled_input(qa_mouse(MOUSE_BUTTON_RIGHT,true))
	_notification(NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	assert(camera_drag_button==0)
	var zoom_before:=camera_dist
	_unhandled_input(qa_mouse(MOUSE_BUTTON_WHEEL_UP,true))
	assert(camera_dist<zoom_before)
	# Resonance remains available by keyboard and hotbar, not by right-click.
	cooldown=0
	_unhandled_input(qa_key(KEY_2))
	assert(player_action=="resonance" and power_cd>0 and energy<energy_before and has_skill_fx("resonance"))
	var ap:AnimationPlayer=hero.get_meta("anim")
	assert(ap.current_animation==PlayerActions.clip("resonance"))
	cooldown=0
	power_cd=0
	energy=100
	var hotbar:=qa_mouse(MOUSE_BUTTON_LEFT,true)
	hotbar.position=field_hud.hot_rect(1).get_center()
	_unhandled_input(hotbar)
	assert(player_action=="resonance" and power_cd>0)
	cooldown=0
	_unhandled_input(qa_key(KEY_1))
	assert(player_action=="strike_a" and ap.current_animation==PlayerActions.clip("strike_a") and has_skill_fx("slash"))
	cooldown=0
	_unhandled_input(qa_key(KEY_1))
	assert(player_action=="strike_b" and ap.current_animation==PlayerActions.clip("strike_b"))
	# Heal, tonic, dodge and gathering use dedicated clips and effects.
	hero.position=Vector3(0,0,43)
	energy=100
	hp=20
	use_recovery()
	assert(player_action=="recovery" and hp>20 and has_skill_fx("recovery"))
	hp=20
	state.tonics=1
	use_tonic()
	assert(player_action=="tonic" and Crafting.tonic_count(state)==0 and has_skill_fx("tonic"))
	dash_cd=0
	dodge()
	assert(player_action=="dodge" and ap.current_animation==PlayerActions.clip("dodge") and has_skill_fx("dodge"))
	hero.position=resource_nodes[0].n.position
	assert(gather_resource(0) and player_action=="gather" and ap.current_animation==PlayerActions.clip("gather"))
	# Original procedural rigs have measurably different action poses, not
	# the same sword swing for every class. Test each people at the arc peak.
	for people in range(1,5):
		faction=people
		state={"name":"Pose QA","faction":people,"sub":0,"build":build,"stats":stats.duplicate(),"region":0,"found":0,"collected":[],"kills":0,"level":2,"xp":0,"gold":0,"relics":[],"ending":-1}
		make_region(0)
		var rig:Node3D=hero.get_node("Rig")
		var arm:Node3D=rig.get_node("ArmR")
		var poses:Dictionary={}
		for kind in ["strike_a","strike_b","bolt","resonance","earthshatter","astral","shadowstep","recovery","sanctuary","tonic","dodge","gather","interact","sunder","iron_guard","frostbind","arc_chain","venom","nightfall","judgment","dawnfield"]:
			start_action(kind,1.0)
			attacking=.5
			animate_actor(hero,false,true)
			poses[kind]=Vector3(arm.rotation.x,arm.rotation.z,rig.rotation.x)
		assert(poses.strike_a!=poses.strike_b and poses.strike_a!=poses.resonance and poses.earthshatter!=poses.astral and poses.dodge!=poses.tonic)
		assert(poses.sunder!=poses.iron_guard and poses.frostbind!=poses.arc_chain and poses.venom!=poses.nightfall and poses.judgment!=poses.dawnfield)
	# Full campaign QA tests class signatures and combat bookkeeping separately.
	DirAccess.remove_absolute(save_path)
	print("PASS: single Eldryth title, creation, invalid-address guard and dialog layout; restoration locked/available/confirmation/active/ready dialogue and map layout; Echo Vault tabs and map fit; distinct I/M/K/J/L/B hotkeys with real input and tab switching, locked title/death menus, local map projection, 7 active/ready journal and contract layouts, screenshot-ready escort claim, cleared journal/hunt accept/active/ready layouts and map, 8 class mastery key/hotbar actions, ability panels and eight-slot bounds, distinct procedural mastery poses, Esc dismissal, RMB/middle orbit, zoom, capture release on menu/focus loss, no RMB attack, key and hotbar resonance, alternating melee clips, distinct healing/dodge/gather and procedural action poses")
	await finish_qa()

func delve_clear_combat_qa():
	# Exercise the live encounter, not a separate mock ledger.
	while not enemies.is_empty(): hit_enemy(0,10000.0,false)
	delve.update(.1)
	assert(delve.stage==1 and not delve.doors[0].visible and delve.doors[1].visible)
	assert(safe_position(Vector3(0,0,-6),Vector3(0,0,-2))==Vector3(0,0,-6))
	assert(safe_position(Vector3(4,0,-6),Vector3(4,0,-2))==Vector3(4,0,-2))
	assert(safe_position(Vector3(0,0,-29),Vector3(0,0,-24))==Vector3(0,0,-24))
	hero.position=delve.PYLONS[0]
	interact()
	assert(not delve.lit[0] and delve.stage==1)
	while not enemies.is_empty(): hit_enemy(0,10000.0,false)
	interact()
	assert(delve.lit[0] and not delve.lit[1] and delve.stage==1)
	interact()
	assert(delve.stage==1)
	hero.position=delve.PYLONS[1]
	interact()
	assert(delve.stage==2 and delve.lit[1] and not delve.doors[1].visible and enemies.size()==1)
	assert(safe_position(Vector3(0,0,-28),Vector3(0,0,-24))==Vector3(0,0,-28))
	var boss:=enemies[0]
	assert(boss.profile.id=="vault" and boss.n.get_meta("encounter_limbs").size()==4)
	hero.position=Vector3(0,0,-35)
	begin_enemy_cast(boss,"vault_lance")
	assert(EnemyCombat.contains(boss.cast,hero.position) and is_instance_valid(boss.warning))
	var before:=hp
	advance_enemy_cast(boss,10)
	assert(hp<before and boss.cast.is_empty())
	hit_enemy(0,float(boss.max)*.52,false)
	assert(boss.hp<=boss.max*.5 and boss.hp>0)
	begin_enemy_cast(boss,"vault_pulse")
	assert(boss.cast.duration<EnemyCombat.ATTACKS.vault_pulse.wind)
	var before_dodge:=hp
	invuln=1
	advance_enemy_cast(boss,10)
	assert(hp==before_dodge)
	hit_enemy(0,10000,false)
	delve.update(.1)
	assert(delve.stage==3 and delve.treasure_mark.text.begins_with("?"))

func delve_qa():
	faction=0
	sub=0
	build="Warrior"
	stats=L.PRESETS[build].duplicate()
	state={"name":"Vault QA","faction":0,"sub":0,"build":build,"stats":stats.duplicate(),"region":0,"found":2,"collected":[0,1],"kills":2,"level":1,"xp":0,"gold":100,"relics":[],"ending":-1,"field_contracts":{"lost":{"status":"ready","steps":[0]}}}
	remove_overlay()
	make_region(0)
	assert(not read_save().has("echo_vault_clears"))
	contract_reachability_qa([delve.ENTRY])
	hero.position=delve.ENTRY
	assert(context_prompt().contains("Echo Vault"))
	interact()
	assert(not press_menu_button("Enter Echo Vault"))
	close_menu()
	state.level=2
	var legacy:=state.duplicate(true)
	hero.position=guide.position
	guide_menu()
	assert(press_menu_button("Echo Vault • solo delve (Lv.2)"))
	assert(not press_menu_button("Enter Echo Vault"))
	close_menu()
	hero.position=delve.ENTRY
	interact()
	assert(press_menu_button("Enter Echo Vault") and active and delve.active)
	assert(delve.stage==0 and enemies.size()==3 and state.region==0 and hero.position.z>SAFE_EDGE)
	assert(safe_position(Vector3(0,0,-5),Vector3(0,0,-2))==Vector3(0,0,-2))
	hero.position=Vector3(0,0,-2)
	hero.rotation.y=0
	dodge()
	assert(hero.position.z>=delve.DOORS[0]+.55)
	assert(safe_position(Vector3(14,0,10),Vector3(12,0,10))==Vector3(12,0,10))
	# Retry really resets the encounter, without modifying the campaign.
	hit_enemy(0,10000,false)
	die()
	assert(press_menu_button("Retry Echo Vault") and delve.active and enemies.size()==3 and state.gold==legacy.gold)
	hero.position=Vector3(0,0,9)
	locked_target=enemies[1].n
	attack(false)
	assert(enemies.size()<3 or enemies.any(func(e): return e.hp<e.max))
	delve_clear_combat_qa()
	assert(state.gold==legacy.gold and state.xp==legacy.xp and state.kills==legacy.kills and state.collected==legacy.collected and state.field_contracts==legacy.field_contracts)
	delve.claim()
	assert(delve.stage==3 and not state.has("echo_vault_clears"))
	hero.position=delve.CHEST
	assert(context_prompt()=="E   Claim vault cache")
	interact()
	assert(press_menu_button("Claim vault reward") and active and delve.stage==4)
	assert(state.echo_vault_clears==1 and state.gold==legacy.gold+80 and state.inventory[-1].name=="Vaultforged Sigil")
	var expected:=legacy.duplicate(true)
	Progression.add_xp(expected,120)
	assert(state.level==expected.level and state.xp==expected.xp)
	var gold:int=state.gold
	delve.claim()
	assert(state.gold==gold and read_save().echo_vault_clears==1)
	hero.position=delve.EXIT
	interact()
	assert(not delve.active and active and state.collected==legacy.collected and state.field_contracts==legacy.field_contracts and state.region==0)
	assert(contracts.status()=="ready" and read_save().echo_vault_clears==1)
	assert(state.region_progress==legacy.region_progress)
	# Reload path resumes outdoors; repeat clear pays a smaller reward, no duplicate sigil.
	state=read_save()
	make_region(0)
	var pack:int=state.inventory.size()
	hero.position=delve.ENTRY
	interact()
	assert(press_menu_button("Enter Echo Vault"))
	delve_clear_combat_qa()
	hero.position=delve.CHEST
	interact()
	assert(press_menu_button("Claim vault reward"))
	assert(state.echo_vault_clears==2 and state.inventory.size()==pack and state.gold==gold+35)
	delve.leave()
	# Explicit retreat is not a completion and the next run starts from the first wave.
	hero.position=delve.ENTRY
	interact()
	assert(press_menu_button("Enter Echo Vault"))
	hit_enemy(0,10000,false)
	hero.position=delve.EXIT
	interact()
	assert(press_menu_button("Return to Tidewatch") and not delve.active and state.echo_vault_clears==2)
	assert(state.gold==gold+35)
	print("PASS: Echo Vault entrance level gate, real combat, sealed/physical gates, ordered relays, boss telegraphs/dodge/phase, isolated campaign and contract progress, death reset, first and repeat rewards, duplicate protection and reload")

func restoration_route_qa(expected_yield:int,expected_reward:int,reload_midway:=false,travel_midway:=false):
	hero.position=restoration.steward.position
	interact()
	assert(press_menu_button("Accept reclamation route") and active and restoration.status()=="active")
	var planned:Array=restoration.current().sites
	assert(planned.size()==3 and restoration.sites.size()==3)
	assert(not restoration.accept())
	var old_ledger:Array=Crafting.gathered(state,int(state.region)).duplicate()
	var counts:Dictionary={}
	for kind in Crafting.MATERIALS: counts[kind]=Crafting.count(state,kind)
	var gold:int=state.gold
	var runs:int=restoration.current().runs
	var picked:Array=[]
	assert(not restoration.collect(planned[0]) and not restoration.claim())
	while not restoration.sites.is_empty():
		var site:Dictionary=restoration.sites[0]
		var id:int=site.id
		hero.position=site.n.position
		assert(context_prompt().begins_with("E   Reclaim"))
		interact()
		picked.append(id)
		assert(Crafting.count(state,Crafting.kind(id))==counts[Crafting.kind(id)]+expected_yield)
		assert(not restoration.collect(id) and state.gold==gold)
		if picked.size()==1 and (reload_midway or travel_midway):
			var region:int=state.region
			var snapshot:=restoration.current()
			assert(Restoration.record(read_save(),region)==snapshot)
			if travel_midway:
				hero.position=waystone.position
				assert(waystone_travel(0))
				assert(restoration.index==0 and restoration.current().sites.is_empty())
				hero.position=waystone.position
				assert(waystone_travel(region))
			else:
				state=read_save()
				make_region(region)
			assert(restoration.current()==snapshot and restoration.sites.size()==2)
			assert(Crafting.count(state,Crafting.kind(id))==counts[Crafting.kind(id)]+expected_yield)
	assert(restoration.status()=="ready" and restoration.plate.text.begins_with("?"))
	assert(Crafting.gathered(state,int(state.region))==old_ledger and not restoration.claim())
	var xp_expected:=state.duplicate(true)
	Progression.add_xp(xp_expected,20+int(state.region)*5)
	hero.position=restoration.steward.position
	assert(context_prompt()=="E   Claim reclamation reward")
	interact()
	assert(press_menu_button("Claim reclamation reward"))
	assert(restoration.status()=="available" and restoration.current().runs==runs+1)
	assert(state.gold==gold+expected_reward and state.xp==xp_expected.xp and state.level==xp_expected.level)
	assert(not restoration.claim() and state.gold==gold+expected_reward)
	close_menu()
	for kind in Crafting.MATERIALS: assert(Crafting.count(state,kind)==counts[kind]+expected_yield)

func restoration_project_qa(tier_before:int):
	hero.position=restoration.steward.position
	var gold:int=state.gold
	var before:Dictionary=state.duplicate(true)
	var old_art:=restoration.built
	var xp_expected:=state.duplicate(true)
	Progression.add_xp(xp_expected,35+int(state.region)*5+tier_before*15)
	interact()
	assert(press_menu_button("Contribute"))
	assert(state==before)
	assert(press_menu_button("Cancel") and state==before)
	assert(press_menu_button("Contribute") and press_menu_button("Confirm contribution"))
	assert(restoration.tier()==tier_before+1 and restoration.built!=old_art)
	assert(restoration.built.get_meta("restoration_tier")==tier_before+1)
	assert(state.gold==gold+30+int(state.region)*6+tier_before*10)
	assert(state.xp==xp_expected.xp and state.level==xp_expected.level)
	for kind in Crafting.MATERIALS: assert(Crafting.count(state,kind)==Crafting.count(before,kind)-Restoration.PROJECT_COST[tier_before])
	assert(not restoration.contribute(tier_before))
	assert(Restoration.record(read_save(),int(state.region)).tier==tier_before+1)
	close_menu()

func restoration_qa():
	# Let previous worlds and GPU RIDs be released before generating more regions.
	active=false
	await get_tree().process_frame
	await get_tree().process_frame
	faction=0
	sub=0
	build="Warrior"
	stats=L.PRESETS[build].duplicate()
	for region in range(7):
		remove_overlay()
		state={"name":"Restoration QA","faction":0,"sub":0,"build":build,"stats":stats.duplicate(),"region":region,"found":1,"collected":[1],"kills":0,"level":3,"xp":0,"gold":200,"relics":[],"ending":-1}
		make_region(region)
		assert(restoration.tier()==0 and restoration.built.get_meta("restoration_tier")==0)
		assert(not read_save().has("restoration") and restoration.status()=="locked")
		assert(not restoration.accept() and not restoration.contribute(0))
		var reachable:Array[Vector3]=restoration.positions.duplicate()
		reachable.append(Restoration.STEWARD_POS)
		contract_reachability_qa(reachable)
		var old_progress:Dictionary=state.region_progress.duplicate(true)
		hero.position=restoration.steward.position
		interact()
		assert(not press_menu_button("Contribute") and not press_menu_button("Accept reclamation route"))
		close_menu()
		# All resources come from the actual gather interaction. The original nine-site survey is not changed.
		while not resource_nodes.is_empty():
			hero.position=resource_nodes[0].n.position
			interact()
		assert(restoration.status()=="available" and Crafting.gathered(state,region).size()==9)
		for kind in Crafting.MATERIALS: assert(Crafting.count(state,kind)==6)
		# Prove the economy cannot deadlock even if a player used all survey supplies.
		if region==0:
			hero.position=citizens[4].n.position
			for id in ["weapon","armor","focus","tonic"]: assert(craft_at_workshop(id))
			for kind in Crafting.MATERIALS: assert(Crafting.count(state,kind)==0)
			hero.position=restoration.steward.position
			assert(not restoration.contribute(0))
			restoration_route_qa(2,14,true)
			restoration_project_qa(0)
			for i in range(2): restoration_route_qa(2,22)
		else:
			assert(not restoration.contribute(0))
			restoration_project_qa(0)
		restoration_project_qa(1)
		assert(Crafting.restoration_discount(state,region)==2)
		assert(Crafting.recipe("weapon",region,2).fee==Crafting.recipe("weapon",region).fee-2)
		if region==1:
			restoration_route_qa(2,22+region*4,false,true)
			assert(restoration.tier()==2 and state.region==region and Restoration.record(state,0).tier==0)
			# Actual workshop transaction uses the displayed local discount.
			var money:int=state.gold
			hero.position=citizens[4].n.position
			assert(craft_at_workshop("tonic"))
			assert(state.gold==money-Crafting.recipe("tonic",region,2).fee)
		# Fund the final landmark through renewable routes rather than magic materials.
		while Crafting.MATERIALS.any(func(k): return Crafting.count(state,k)<6):
			restoration_route_qa(2,22+region*4)
		restoration_project_qa(2)
		restoration_route_qa(3,22+region*4,region==6)
		assert(restoration.tier()==3 and restoration.built.get_meta("restoration_tier")==3)
		assert(not restoration.contribute(3) and state.region_progress==old_progress)
		if region==0:
			hero.position=restoration.steward.position
			assert(restoration.accept())
			hero.position=restoration.sites[0].n.position
			interact()
			var route_before:=restoration.current()
			hero.position=delve.ENTRY
			interact()
			assert(press_menu_button("Enter Echo Vault") and delve.active and restoration.index==-1)
			delve.leave()
			assert(restoration.current()==route_before and restoration.sites.size()==2)
		var durable:=restoration.current()
		state=read_save()
		make_region(region)
		assert(restoration.current()==durable and restoration.built.get_meta("restoration_tier")==3)
		assert(resource_nodes.is_empty() and Crafting.gathered(state,region).size()==9)
		var malformed:=state.duplicate(true)
		malformed.restoration[str(region)].tier=4
		assert(not Restoration.normalize_save(malformed))
		active=false
		await get_tree().process_frame
		await get_tree().process_frame
	print("PASS: seven restoration plazas and reachable stewards/survey sites, three real confirmation projects per region, legacy save compatibility, non-deadlocking repeatable supply routes, real harvests and durable partial travel/reload and Echo Vault isolation, distinct world upgrades, exact rewards/discount/yield, remote/duplicate/insufficient guards, separate campaign ledger")

func trial_sim_qa():
	var sim:=TrialSim.new()
	assert(not sim.add_player(1,"bad",5,0))
	for id in range(1,5):
		assert(sim.add_player(id,"TwentyFourCharacterName-"+str(id),id-1,id-1))
	assert(sim.players.size()==4 and not sim.add_player(7,"Full",0,0))
	assert(TrialSim.clean_name("  abc\n<>  ")=="abc")
	assert(not sim.movement(999,1,Vector2.ONE))
	assert(not sim.movement(2,1,Vector2(100,0)))
	assert(not sim.movement(2,1,Vector2(NAN,0)))
	assert(sim.movement(2,1,Vector2(1,0)))
	assert(not sim.movement(2,1,Vector2.ZERO))
	var original:Vector3=sim.players[2].p
	sim.step()
	assert(is_equal_approx(sim.players[2].p.distance_to(original),5.6*TrialSim.TICK))
	for i in range(15): sim.step()
	var quiet:Vector3=sim.players[2].p
	sim.step()
	assert(sim.players[2].p==quiet)
	assert(sim.walk(Vector3(15.1,0,0),Vector3(5,0,0)).x<=15.45)
	assert(sim.walk(TrialSim.PILLARS[0]+Vector3(2,0,0),Vector3(-.7,0,0))==TrialSim.PILLARS[0]+Vector3(2,0,0))
	assert(not sim.action(999,1,1) and not sim.action(2,1,99))
	assert(sim.action(2,1,5))
	assert(sim.action(3,1,5))
	assert(sim.action(4,1,5))
	sim.step()
	assert(sim.phase=="lobby" and sim.party_ready())
	assert(sim.action(1,1,5))
	sim.step()
	assert(sim.phase=="wave" and sim.wave==1 and sim.foes.size()==2)
	assert(not sim.add_player(9,"Late",0,0))
	var p:Dictionary=sim.players[1]
	var e:Dictionary=sim.foes.values()[0]
	var before:float=e.hp
	p.p=Vector3(0,0,17)
	assert(sim.action(1,2,1))
	sim.step()
	assert(e.hp==before and p.basic<=.01)
	p.p=e.p+Vector3(0,0,2)
	assert(sim.action(1,3,1))
	sim.step()
	assert(e.hp==before-28 and p.basic>0)
	assert(sim.action(1,4,1))
	sim.step()
	assert(e.hp==before-28)
	# A guest cannot spoof damage, and duplicate action ids are discarded.
	assert(not sim.action(1,4,1))
	# Real cooldown and revive rules apply, including distance and invulnerability.
	var ally:Dictionary=sim.players[2]
	ally.hp=0
	ally.p=p.p+Vector3(0,0,8)
	assert(sim.action(1,5,5))
	sim.step()
	assert(ally.hp==0)
	ally.p=p.p+Vector3(0,0,1)
	assert(sim.action(1,6,5))
	sim.step()
	assert(ally.hp>0 and ally.invuln>0 and p.revives==1)
	var hp_before:float=ally.hp
	sim.hit_player(ally,50)
	assert(ally.hp==hp_before)
	ally.invuln=0
	sim.hit_player(ally,10)
	assert(ally.hp==hp_before-10)
	var recovered:float=ally.hp
	assert(sim.action(2,2,3))
	sim.step()
	assert(ally.hp==recovered and ally.invuln>0 and ally.heal>0)
	# Full party and all three casting enemies exercise the compact protocol.
	sim.wave=2
	sim.foes.clear()
	sim.spawn_wave()
	for enemy in sim.foes.values():
		var cast:=EnemyCombat.cast("lance",enemy.p,p.p)
		enemy.cast=cast
		enemy.wind=float(cast.duration)*.5
		enemy.sequence=1
	var packet:=TrialRuntime.Protocol.encode(sim.snapshot())
	var wire_bytes:=var_to_bytes(packet).size()
	assert(wire_bytes<1200,"Snapshot exceeds reserved packet budget: "+str(wire_bytes))
	var restored:=TrialRuntime.Protocol.decode(packet)
	assert(restored.players.size()==4 and restored.foes.size()==3 and restored.wave==2)
	for id in sim.players:
		assert(restored.players[id].p.distance_to(sim.players[id].p)<.001)
	for id in sim.foes:
		var remote:Dictionary=restored.foes[id]
		assert(remote.cast.kind=="lance" and EnemyCombat.contains(remote.cast,remote.cast.center))
	assert(TrialRuntime.Protocol.decode([1,2,3]).is_empty())
	assert(TrialRuntime.private_ip("127.0.0.1")=="127.0.0.1" and TrialRuntime.private_ip("192.168.1.5")=="192.168.1.5")
	assert(TrialRuntime.private_ip("8.8.8.8").is_empty())
	sim.remove_player(2)
	assert(sim.players.size()==3)
	print("PASS: authoritative trial model (4-player cap, input/rate/sequence guards, collision, attack range/cooldowns, revive, class sustain, disconnect), compact four-player/three-cast snapshot ",wire_bytes," bytes, malformed packet and public-address guards")

func trial_links_qa():
	var sim:=TrialSim.new()
	for id in range(1,5): assert(sim.add_player(id,"Relay QA "+str(id),id-1,id-1))
	assert(not sim.party_ready())
	assert(sim.action(1,1,5))
	sim.step()
	assert(sim.phase=="lobby")
	for id in range(2,5): assert(sim.action(id,1,5))
	sim.step()
	assert(sim.party_ready())
	assert(sim.action(2,2,5))
	sim.step()
	assert(not sim.party_ready())
	assert(sim.action(1,2,5))
	sim.step()
	assert(sim.phase=="lobby")
	assert(sim.action(2,3,5))
	sim.step()
	assert(sim.action(1,3,5))
	sim.step()
	assert(sim.phase=="wave" and sim.wave==1)
	# The first wave gates the real next-wave spawn.
	sim.foes.clear()
	sim.step()
	assert(sim.phase=="alignment" and sim.link_required==3)
	for p in sim.players.values(): p.p=TrialSim.RELAYS[0]
	for i in range(70): sim.step()
	assert(sim.link_mask==1 and sim.link_progress==0 and sim.wave==1)
	sim.players[2].p=TrialSim.RELAYS[1]
	sim.players[3].p=TrialSim.RELAYS[2]
	for i in range(20): sim.step()
	assert(sim.link_mask==7 and is_equal_approx(sim.link_progress,1.0))
	sim.players[2].p=Vector3(0,0,14)
	for i in range(5): sim.step()
	assert(sim.link_progress<.51 and sim.link_mask==5)
	sim.players[2].p=TrialSim.RELAYS[1]
	sim.players[3].hp=0
	sim.players[4].hp=0
	sim.step()
	assert(sim.link_required==2 and sim.link_progress<.06)
	# Remaining players can finish without waiting for a downed or disconnected peer.
	sim.remove_player(2)
	sim.step()
	assert(sim.link_required==1 and sim.link_progress<.06)
	var wire:=TrialRuntime.Protocol.encode(sim.snapshot())
	var decoded:=TrialRuntime.Protocol.decode(wire)
	assert(decoded.phase=="alignment" and decoded.link_required==1 and decoded.link_mask==1 and decoded.players[1].ready)
	var malformed:Array=wire.duplicate(true)
	malformed[0][5]=7
	assert(TrialRuntime.Protocol.decode(malformed).is_empty())
	for i in range(60): sim.step()
	assert(sim.phase=="wave" and sim.wave==2 and sim.alignments==1)
	assert(sim.players[3].hp>=sim.players[3].max_hp*.35 and sim.players[4].hp>0)
	sim.foes.clear()
	sim.step()
	assert(sim.phase=="intermission")
	for i in range(75): sim.step()
	assert(sim.phase=="wave" and sim.wave==3 and sim.foes.size()==1)
	var boss:Dictionary=sim.foes.values()[0]
	boss.cast={}
	boss.cd=50.0
	sim.enemy_damage(boss,10000,sim.players[1])
	assert(sim.phase=="shield" and boss.hp==boss.max_hp*.5 and sim.link_required==3)
	sim.enemy_damage(boss,10000,sim.players[1])
	assert(boss.hp==boss.max_hp*.5)
	var ids:Array=sim.players.keys()
	for i in range(ids.size()): sim.players[ids[i]].p=TrialSim.RELAYS[i]
	for i in range(61): sim.step()
	assert(sim.phase=="wave" and sim.alignments==2 and boss.cd>3.0)
	sim.enemy_damage(boss,10000,sim.players[1])
	sim.step()
	assert(sim.phase=="victory" and sim.link_mask==0 and not sim.players[3].ready)
	assert(sim.action(1,4,5))
	sim.step()
	assert(sim.phase=="victory")
	var solo:=TrialSim.new()
	assert(solo.add_player(1,"Solo",0,0))
	assert(solo.action(1,1,5))
	solo.step()
	assert(solo.phase=="wave")
	solo.foes.clear()
	solo.step()
	assert(solo.link_required==1)
	solo.players[1].p=TrialSim.RELAYS[0]
	for i in range(60): solo.step()
	assert(solo.phase=="wave" and solo.wave==2)
	# Geometry used by the real draw path; test windowed and HD layouts.
	for view in [Vector2(1280,720),Vector2(1024,576),Vector2(839,600),Vector2(640,480)]:
		for linking in [false,true]:
			var bounds:Dictionary=TrialRuntime.HUD.layout(view,4,linking,true)
			for left in ["objective","party","connection","prompt"]:
				assert(Rect2(Vector2.ZERO,view).encloses(bounds[left]))
				for right in ["objective","party","connection","prompt"]:
					if left!=right: assert(not bounds[left].intersects(bounds[right]))
			if bounds.radar_visible:
				assert(Rect2(Vector2.ZERO,view).encloses(bounds.radar))
				for other in ["objective","party","connection","prompt"]: assert(not bounds.radar.intersects(bounds[other]))
	print("PASS: cooperative relay objectives (ready toggle/start/retry guards, distinct pad occupancy, progress decay, living party scaling and disconnect, solo, earned regroup revive, unskippable Sentinel shield and vulnerability, snapshot link fields and malformed-mask rejection, compact HUD bounds at four window sizes)")

func realm_store_qa():
	var Store=TrialRuntime.Store
	var base:="user://realm_qa_"+Crypto.new().generate_random_bytes(8).hex_encode()
	var ledger:=base+".json"
	var client:=base+"_keys.json"
	var store=Store.new()
	assert(store.open(ledger))
	var first:Dictionary=store.create("Lan Hero",2,1)
	var second:Dictionary=store.create("Lan Ally",4,3)
	assert(not first.is_empty() and not second.is_empty() and first.key!=second.key)
	assert(first.hash==first.key.sha256_text() and not FileAccess.get_file_as_string(ledger).contains(first.key))
	assert(store.resume(first.key).profile.name=="Lan Hero" and store.resume("not a key").is_empty())
	assert(store.create("Invalid",9,0).is_empty())
	assert(not store.record_clear([first.hash,first.hash]))
	assert(store.profiles[first.hash].clears==0)
	assert(store.record_clear([first.hash,second.hash]))
	assert(store.profiles[first.hash].clears==1 and Store.rank(1)=="Relay Warden")
	var saved:=FileAccess.get_file_as_string(ledger)
	store.path=base+"/absent.json"
	assert(not store.record_clear([first.hash]))
	assert(store.profiles[first.hash].clears==1 and FileAccess.get_file_as_string(ledger)==saved)
	var restarted=Store.new()
	assert(restarted.open(ledger))
	assert(restarted.resume(first.key).profile.clears==1 and restarted.resume(second.key).profile.style==3)
	assert(Store.save_key("127.0.0.1:24680",first.key,client))
	var original_keys:=FileAccess.get_file_as_string(client)
	assert(not Store.save_key("127.0.0.1:24680",second.key,client))
	assert(FileAccess.get_file_as_string(client)==original_keys)
	assert(Store.read_keys(client)["keys"]["127.0.0.1:24680"]==first.key)
	if OS.has_feature("linux") or OS.has_feature("macos"):
		assert(FileAccess.get_unix_permissions(client)==(FileAccess.UNIX_READ_OWNER|FileAccess.UNIX_WRITE_OWNER))
		assert(FileAccess.get_unix_permissions(ledger)==(FileAccess.UNIX_READ_OWNER|FileAccess.UNIX_WRITE_OWNER))
	var corrupt="{bad realm data"
	var f:=FileAccess.open(ledger,FileAccess.WRITE)
	f.store_string(corrupt)
	f.close()
	assert(not restarted.open(ledger) and FileAccess.get_file_as_string(ledger)==corrupt)
	f=FileAccess.open(client,FileAccess.WRITE)
	f.store_string(corrupt)
	f.close()
	assert(not Store.read_keys(client).ok and not Store.save_key("127.0.0.1:24680",first.key,client))
	assert(FileAccess.get_file_as_string(client)==corrupt)
	DirAccess.remove_absolute(ledger)
	DirAccess.remove_absolute(client)
	# Dedicated server peer 1 is never an actor; any admitted client can
	# become leader. Leadership transfers automatically on departure.
	var sim:=TrialSim.new()
	sim.realm=true
	assert(sim.add_player(77,"Leader",0,1) and sim.add_player(99,"Guest",1,2))
	assert(sim.leader_id==77 and sim.players[77].ready and not sim.players.has(1))
	assert(sim.action(99,1,5))
	sim.step()
	assert(sim.phase=="lobby" and sim.players[99].ready)
	assert(sim.action(77,1,5))
	sim.step()
	assert(sim.phase=="wave" and sim.run_number==1)
	sim.remove_player(77)
	assert(sim.leader_id==99 and sim.players[99].ready)
	sim.finish("victory")
	sim.award_state=2
	assert(sim.action(99,2,5))
	sim.step()
	assert(sim.phase=="victory" and sim.run_number==1)
	var packet:=TrialRuntime.Protocol.encode(sim.snapshot())
	var restored:=TrialRuntime.Protocol.decode(packet)
	assert(restored.realm and restored.leader_id==99 and restored.award_state==2)
	packet[0][8]=77
	assert(TrialRuntime.Protocol.decode(packet).is_empty())
	sim.remove_player(99)
	assert(sim.leader_id==0 and sim.phase=="outpost")
	print("PASS: dedicated realm profile ledger, hashed random keys, exact clear transaction, write-failure rollback, corrupt-data preservation, restart identity, no key overwrite, peer leadership transfer and failed-award restart guard")

func realm_outpost_qa():
	var Store=TrialRuntime.Store
	var path:="user://realm_outpost_qa_"+Crypto.new().generate_random_bytes(8).hex_encode()+".json"
	var key:="a".repeat(64)
	var hash_:String=key.sha256_text()
	var old:=" { \"version\": 1, \"profiles\": { \""+hash_+"\": {\"name\":\"Legacy\",\"people\":0,\"style\":0,\"clears\":2} } } "
	var f:=FileAccess.open(path,FileAccess.WRITE)
	f.store_string(old)
	f.close()
	var store=Store.new()
	assert(store.open(path) and store.resume(key).profile.clears==2 and FileAccess.get_file_as_string(path)==old)
	var ally:Dictionary=store.create("Ally",1,1)
	var backup:=path+".v1-"+old.sha256_text().left(12)+".bak"
	assert(not ally.is_empty() and FileAccess.get_file_as_string(backup)==old and Store.read_json(path).version==10)
	var sim:=TrialSim.new()
	sim.realm=true
	sim.phase="outpost"
	assert(sim.add_player(2,"Legacy",0,0) and sim.add_player(3,"Ally",1,1))
	var a:Dictionary=sim.players[2]
	var b:Dictionary=sim.players[3]
	sim.apply_profile(a,store.resume(key).profile)
	sim.apply_profile(b,ally.profile)
	sim.realm_transact=func(id:int,op:String):return store.transact(hash_ if id==2 else ally.hash,op)
	a.p=Vector3.ZERO
	sim.hub_use(a)
	assert(not a.commission_active)
	a.p=TrialSim.STEWARD
	b.p=TrialSim.STEWARD
	sim.hub_use(a)
	sim.hub_use(b)
	assert(a.commission_active and b.commission_active)
	a.hub_cd=0.0
	a.p=TrialSim.WORKSHOP
	sim.hub_use(a)
	assert(a.seal==0)
	a.hub_cd=0.0
	b.hub_cd=0.0
	a.p=TrialSim.LUMEN_NODES[0]
	b.p=a.p
	sim.hub_use(a)
	sim.hub_use(b)
	assert(a.ore==1 and b.ore==0 and sim.node_cd[0]>0)
	var reloaded=Store.new()
	assert(reloaded.open(path) and reloaded.resume(key).profile.ore==1 and reloaded.resume(key).profile.commission_active)
	for i in range(101): sim.step()
	assert(sim.node_cd[0]<=.01)
	sim.hub_use(b)
	assert(b.ore==1)
	var previous:=FileAccess.get_file_as_string(path)
	store.path=path+"/absent"
	a.hub_cd=0.0
	a.p=TrialSim.LUMEN_NODES[1]
	sim.hub_use(a)
	assert(a.ore==1 and sim.node_cd[1]==0 and store.last_write_failed and FileAccess.get_file_as_string(path)==previous)
	store.path=path
	for i in [1,2]:
		a.hub_cd=0.0
		a.p=TrialSim.LUMEN_NODES[i]
		sim.hub_use(a)
	assert(a.ore==3)
	a.hub_cd=0.0
	a.p=TrialSim.WORKSHOP
	sim.hub_use(a)
	assert(a.ore==0 and a.seal==1)
	a.hub_cd=0.0
	sim.hub_use(a)
	assert(a.seal==1)
	a.p=TrialSim.STEWARD
	a.hub_cd=0.0
	sim.hub_use(a)
	assert(a.commissions==1 and a.clears==2 and a.hp==156 and not a.commission_active)
	assert(reloaded.open(path) and reloaded.resume(key).profile.commissions==1 and reloaded.resume(key).profile.clears==2)
	var packet:=TrialRuntime.Protocol.encode(sim.snapshot())
	var decoded:=TrialRuntime.Protocol.decode(packet)
	assert(decoded.phase=="outpost" and decoded.players[2].commissions==1 and decoded.players[3].ore==1 and decoded.node_cd[1]>0)
	packet[0][12]=-1
	assert(TrialRuntime.Protocol.decode(packet).is_empty())
	packet=TrialRuntime.Protocol.encode(sim.snapshot())
	packet[1][0][0][9]=4
	assert(TrialRuntime.Protocol.decode(packet).is_empty())
	a.p=TrialSim.TRIAL_GATE
	a.hub_cd=0.0
	sim.hub_use(a)
	assert(sim.phase=="outpost")
	b.p=TrialSim.TRIAL_GATE
	b.hub_cd=0.0
	sim.hub_use(b)
	assert(b.ready)
	b.p=TrialSim.STEWARD
	sim.step()
	assert(not b.ready)
	b.p=TrialSim.TRIAL_GATE
	b.hub_cd=0.0
	sim.hub_use(b)
	a.hub_cd=0.0
	sim.hub_use(a)
	assert(sim.phase=="wave" and a.max_hp==156 and a.hp==156)
	sim.finish("victory")
	sim.award_state=1
	for i in range(125): sim.step()
	assert(sim.phase=="outpost" and a.hp==156 and a.commissions==1 and b.ore==1)
	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(backup)
	print("PASS: shared waystation range, node contention and regeneration, durable crafting and Ward, partial reconnect, legacy ledger byte backup, write rollback, gate readiness, return and malformed packets")

func realm_wilds_qa():
	var Store=TrialRuntime.Store
	var path:="user://wild_qa_"+Crypto.new().generate_random_bytes(8).hex_encode()+".json"
	var key:="b".repeat(64)
	var hash_:String=key.sha256_text()
	var old:=" { \"version\": 2, \"profiles\": { \""+hash_+"\": {\"name\":\"Legacy\",\"people\":0,\"style\":0,\"clears\":4,\"commissions\":2,\"commission_active\":true,\"ore\":1,\"seal\":0} } } "
	var f:=FileAccess.open(path,FileAccess.WRITE)
	f.store_string(old)
	f.close()
	var store=Store.new()
	assert(store.open(path))
	var prior:Dictionary=store.resume(key).profile
	assert(prior.clears==4 and prior.commissions==2 and prior.ore==1 and prior.commission_active and prior.expeditions==0)
	assert(FileAccess.get_file_as_string(path)==old)
	var ally:Dictionary=store.create("Ally",1,1)
	var backup:=path+".v2-"+old.sha256_text().left(12)+".bak"
	assert(not ally.is_empty() and FileAccess.get_file_as_string(backup)==old and Store.read_json(path).version==10)
	var sim:=TrialSim.new()
	sim.realm=true
	sim.phase="outpost"
	assert(sim.add_player(2,"Legacy",0,0) and sim.add_player(3,"Ally",1,1))
	var a:Dictionary=sim.players[2]
	var b:Dictionary=sim.players[3]
	sim.apply_profile(a,prior)
	sim.apply_profile(b,ally.profile)
	a.p=TrialSim.WILDS_GATE
	b.p=TrialSim.TRIAL_GATE
	sim.hub_use(b)
	sim.hub_use(a)
	assert(sim.phase=="outpost")
	b.p=Vector3.ZERO
	sim.step()
	assert(not b.ready)
	b.p=TrialSim.WILDS_GATE
	b.hub_cd=0
	sim.hub_use(b)
	a.hub_cd=0
	sim.hub_use(a)
	assert(sim.phase=="wilds" and sim.foes.size()==3 and sim.run_number==1 and a.hp==162)
	assert(not sim.add_player(4,"Late",2,2))
	assert(sim.foes.values().map(func(e):return e.profile.id)==["forest","dusk","mitpal"])
	var packet:=TrialRuntime.Protocol.encode(sim.snapshot())
	assert(TrialRuntime.Protocol.decode(packet).foes.size()==3 and var_to_bytes(packet).size()<1200)
	packet[0][17]=1
	assert(TrialRuntime.Protocol.decode(packet).is_empty())
	packet=TrialRuntime.Protocol.encode(sim.snapshot())
	packet[0][16]=1
	assert(TrialRuntime.Protocol.decode(packet).is_empty())
	packet=TrialRuntime.Protocol.encode(sim.snapshot())
	packet[1][0][0][13]=-1
	assert(TrialRuntime.Protocol.decode(packet).is_empty())
	# Retreat is a no-reward option; cannot abandon a distant living ally.
	a.p=TrialSim.WILD_CAMP
	b.p=Vector3.ZERO
	sim.wild_use(a)
	assert(sim.phase=="wilds")
	b.p=TrialSim.WILD_CAMP+Vector3(1,0,0)
	sim.wild_use(a)
	assert(sim.phase=="outpost" and a.expeditions==0 and sim.wild_attuned==0)
	# Territorial enemies patrol without cross-map aggro, and reset when disengaged.
	sim.start_wilds()
	var e:Dictionary=sim.foes.values()[2]
	var home:Vector3=e.home
	var initial:Vector3=e.p
	for i in range(30): sim.step()
	assert(e.p.distance_to(initial)>.1 and e.p.distance_to(home)<2.0 and not e.alert)
	a.p=home+Vector3(0,0,2)
	var full:float=e.hp
	sim.enemy_damage(e,25,a)
	assert(e.alert and is_equal_approx(e.hp,full-25))
	a.p=TrialSim.WILD_CAMP
	b.p=a.p
	e.p=home+Vector3(0,0,3)
	for i in range(90): sim.step()
	assert(not e.alert and e.hp==e.max_hp and e.p.distance_to(home)<2)
	# Real server interactions: guarded sites, remote claims, duplicate claims,
	# and all-three objective requirement, including no extra clears/commissions.
	for i in [2,0,1]:
		a.p=TrialSim.WILD_SITES[i]
		a.hub_cd=0
		sim.wild_use(a)
		assert((sim.wild_attuned&(1<<i))==0)
		var guardian:Dictionary={}
		for candidate in sim.foes.values():
			if candidate.site==i: guardian=candidate
		assert(not guardian.is_empty())
		a.p=TrialSim.WILD_CAMP if i==2 else Vector3(0,0,-17)
		sim.enemy_damage(guardian,10000,a)
		assert(sim.foes.has(guardian.id))
		a.p=guardian.p
		sim.enemy_damage(guardian,10000,a)
		assert(not sim.foes.has(guardian.id) and (sim.wild_defeated&(1<<i))!=0)
		a.p=TrialSim.WILD_CAMP if i==2 else Vector3(0,0,-17)
		# Use non-leader for remote-range check, avoiding camp retreat.
		b.p=a.p
		b.hub_cd=0
		sim.wild_use(b)
		assert((sim.wild_attuned&(1<<i))==0)
		a.p=TrialSim.WILD_SITES[i]
		a.hub_cd=0
		sim.wild_use(a)
		assert((sim.wild_attuned&(1<<i))!=0)
		a.hub_cd=0
		sim.wild_use(a)
	assert(sim.phase=="wilds_victory" and sim.wild_attuned==7 and sim.wild_defeated==7 and a.expeditions==0)
	assert(not store.record_expedition([hash_,hash_]))
	var saved:=FileAccess.get_file_as_string(path)
	store.path=path+"/absent"
	assert(not store.record_expedition([hash_,ally.hash]) and store.profiles[hash_].expeditions==0 and FileAccess.get_file_as_string(path)==saved)
	store.path=path
	assert(store.record_expedition([hash_,ally.hash]))
	a.expeditions=store.profiles[hash_].expeditions
	b.expeditions=store.profiles[ally.hash].expeditions
	sim.award_state=2
	for i in range(170): sim.step()
	assert(sim.phase=="wilds_victory")
	sim.award_state=1
	for i in range(170): sim.step()
	assert(sim.phase=="outpost" and a.expeditions==1 and sim.wild_attuned==0)
	var reopened=Store.new()
	assert(reopened.open(path) and reopened.resume(key).profile.expeditions==1 and reopened.resume(key).profile.clears==4 and reopened.resume(key).profile.ore==1 and reopened.resume(key).profile.commissions==2)
	sim.reset_trial()
	e=sim.foes.values()[0]
	full=e.hp
	sim.enemy_damage(e,28,a)
	assert(is_equal_approx(e.hp,full-28*1.04))
	assert(TrialSim.sigil_bonus(0)==0 and TrialSim.sigil_bonus(99)==12)
	sim.start_wilds()
	a.hp=0
	b.hp=0
	sim.step()
	assert(sim.phase=="wilds_defeat" and a.expeditions==1 and sim.award_state==0)
	for i in range(170): sim.step()
	assert(sim.phase=="outpost" and b.hp==b.max_hp)
	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(backup)
	print("PASS: Ashglass expedition (v2 partial commission migration, separate gate readiness, territorial patrol/leash, remote and guarded signal rejection, exact objective mask, defeat/retreat, atomic award rollback and Sigil damage, malformed packets)")

func realm_zones_qa():
	var World=TrialRuntime.World
	var world=World.new()
	assert(world.add_player(2,"A",0,0) and world.add_player(3,"B",1,1) and world.add_player(4,"C",2,2))
	for resident in world.players.values(): resident.routes=15 # returning travelers
	var a:Dictionary=world.players[2]
	var b:Dictionary=world.players[3]
	var c:Dictionary=world.players[4]
	var hub:RefCounted=world.zones[World.HUB]
	var field:RefCounted=world.zones[World.FIELD]
	var arena:RefCounted=world.zones[World.TRIAL]
	a.p=Vector3.ZERO
	world.request_travel(2,World.FIELD)
	world.step()
	assert(world.zone_of(2)==World.HUB)
	a.p=TrialSim.WILDS_GATE
	assert(world.action(2,1,5))
	world.step()
	assert(world.zone_of(2)==World.FIELD and world.counts()==[2,1,0,0,0] and field.foes.size()==3)
	# A different player may enter Convergence while A explores Ashglass.
	b.p=TrialSim.TRIAL_GATE
	assert(world.action(3,1,5))
	world.step()
	assert(b.trial_opted and world.zone_of(3)==World.HUB)
	for i in range(World.TRIAL_READY_TICKS): world.step()
	assert(world.zone_of(3)==World.TRIAL and world.counts()==[1,1,1,0,0] and arena.foes.size()==2)
	assert(world.add_player(5,"D",3,3))
	for resident in world.players.values(): resident.routes=15 # returning travelers
	var d:Dictionary=world.players[5]
	assert(world.zone_of(5)==World.HUB)
	# Only local actors, local enemies and a global count are exposed.
	for id in [2,3,4,5]:
		var snap:Dictionary=world.snapshot_for(id)
		assert(snap.world_counts==[2,1,1,0,0] and snap.players.has(id))
		assert(snap.players.size()==snap.world_counts[world.zone_of(id)])
		var decoded:Dictionary=TrialRuntime.Protocol.decode(TrialRuntime.Protocol.encode(snap))
		assert(not decoded.is_empty() and decoded.players.keys()==snap.players.keys() and decoded.world_counts==snap.world_counts)
		if id in [4,5]: assert(snap.foes.is_empty() and not snap.players.has(2) and not snap.players.has(3))
	assert(not world.snapshot_for(2).players.has(3) and not world.snapshot_for(3).players.has(2))
	var packet:=TrialRuntime.Protocol.encode(world.snapshot_for(2))
	packet[0][18]=8
	assert(TrialRuntime.Protocol.decode(packet).is_empty())
	assert(world.movement(2,9,Vector2.ZERO) and not world.movement(2,8,Vector2.ZERO))
	# Warm up travel lock without stepping the combat sim. The second Ashglass
	# resident joins an active field, without resetting its creatures/masks.
	a.travel_lock=0.0
	var enemy:Dictionary=field.foes.values()[0]
	a.p=enemy.p
	field.enemy_damage(enemy,25,a)
	assert(a.field_contrib)
	var fraction:float=enemy.hp/enemy.max_hp
	var f_id:int=enemy.id
	var f_run:int=field.run_number
	d.p=TrialSim.WILDS_GATE
	assert(world.action(5,1,5))
	world.step()
	assert(world.zone_of(5)==World.FIELD and world.counts()==[1,2,1,0,0])
	assert(field.run_number==f_run and field.foes.has(f_id) and is_equal_approx(field.foes[f_id].hp/field.foes[f_id].max_hp,fraction))
	assert(not d.field_contrib)
	# New party residents do not restart AoE, trial or hub state. A retreat
	# transfers only that identity and forfeits contribution for its visit.
	a.p=TrialSim.WILD_CAMP
	a.hub_cd=0.0
	world.request_travel(2,World.HUB)
	world.step()
	assert(world.zone_of(2)==World.HUB and world.zone_of(5)==World.FIELD and world.zone_of(3)==World.TRIAL)
	assert(a.last_action==1 and a.last_input==9 and not a.field_contrib and a.travel_lock>0)
	assert(not world.action(2,1,5) and not world.movement(2,9,Vector2.ZERO))
	assert(field.run_number==f_run and field.foes.has(f_id))
	# Occupied trial refuses another cohort; leaving a gate cancels opt-in.
	c.p=TrialSim.TRIAL_GATE
	world.request_travel(4,World.TRIAL)
	assert(not c.trial_opted and world.zone_of(4)==World.HUB)
	arena.finish("defeat")
	arena.countdown=0
	b.travel_lock=0
	world.step()
	assert(world.zone_of(3)==World.HUB and world.counts()==[3,1,0,0,0])
	c.p=TrialSim.TRIAL_GATE
	a.p=TrialSim.TRIAL_GATE+Vector3(1,0,0)
	a.travel_lock=0
	c.travel_lock=0
	world.request_travel(4,World.TRIAL)
	world.step()
	assert(c.trial_opted and world.zone_of(4)==World.HUB)
	c.p=Vector3.ZERO
	world.step()
	assert(not c.trial_opted)
	# The still-present cohort must explicitly opt in; the other resident
	# and the field continue independently.
	c.p=TrialSim.TRIAL_GATE
	world.request_travel(4,World.TRIAL)
	world.request_travel(2,World.TRIAL)
	for i in range(World.TRIAL_READY_TICKS): world.step()
	assert(world.zone_of(2)==World.TRIAL and world.zone_of(4)==World.TRIAL and world.zone_of(3)==World.HUB and world.zone_of(5)==World.FIELD)
	# A disconnect removes only its original zone; a field result is
	# independent from whatever occurs in the arena.
	world.remove_player(2)
	assert(arena.players.has(4) and not world.players.has(2) and field.players.has(5))
	world.remove_player(5)
	assert(field.players.is_empty() and field.foes.is_empty() and world.zone_of(4)==World.TRIAL)
	# A storage failure in one zone prevents a second zone from advancing
	# or issuing a new reward, while fresh fault snapshots remain available.
	var arena_tick:int=arena.tick
	world.hub_fault=true
	world.step()
	assert(arena.tick==arena_tick and world.snapshot_for(4).hub_fault and not world.snapshot_for(3).field_open)
	assert(not world.action(4,9,1) and not world.movement(4,9,Vector2.UP))
	for view in [Vector2(1280,720),Vector2(1024,600),Vector2(800,600),Vector2(640,480)]:
		var layout:=TrialRuntime.HUD.layout(view,4,true,true,true)
		assert(Rect2(Vector2.ZERO,view).encloses(layout.connection))
		assert(not layout.connection.intersects(layout.prompt))
	world.close()
	print("PASS: independent realm zones (individual travel and retreat, active admission and roster isolation, persistent sequence guards, late field join scaling, independent gate cohort, disconnect isolation, all-zone storage pause, malformed world counts, multi-zone HUD)")

func realm_atlas_qa():
	var Store=TrialRuntime.Store
	var World=TrialRuntime.World
	var Atlas=TrialSim.Atlas
	var key:="c".repeat(64)
	var hash_:=key.sha256_text()
	var path:="user://atlas_qa_"+Crypto.new().generate_random_bytes(8).hex_encode()+".json"
	var old:=" { \"version\": 3, \"profiles\": { \""+hash_+"\": {\"name\":\"Cartographer\",\"people\":1,\"style\":1,\"clears\":4,\"commissions\":2,\"commission_active\":true,\"ore\":2,\"seal\":0,\"expeditions\":3} } } "
	var f:=FileAccess.open(path,FileAccess.WRITE)
	f.store_string(old)
	f.close()
	var store=Store.new()
	assert(store.open(path) and store.resume(key).profile.atlas==0 and FileAccess.get_file_as_string(path)==old)
	var ally:Dictionary=store.create("Witness",2,3)
	var backup:=path+".v3-"+old.sha256_text().left(12)+".bak"
	assert(not ally.is_empty() and FileAccess.get_file_as_string(backup)==old and Store.read_json(path).version==10)
	assert(store.transact(hash_,"atlas_claim").is_empty() and store.transact(hash_,"atlas_echo_0").is_empty())
	var world=World.new()
	assert(world.add_player(2,"Cartographer",1,1) and world.add_player(3,"Witness",2,3))
	world.apply_profile(world.players[2],store.resume(key).profile)
	world.apply_profile(world.players[3],ally.profile)
	world.realm_transact=func(id:int,operation:String):return store.transact(ally.hash if id==3 else hash_,operation)
	var use:=func(id:int,pos:Vector3,seq:int):
		var hero_:Dictionary=world.players[id]
		hero_.p=pos
		hero_.hub_cd=0.0
		hero_.travel_lock=0.0
		assert(world.action(id,seq,5))
		world.step()
	var a:Dictionary=world.players[2]
	var b:Dictionary=world.players[3]
	# All waypoints are accessible and their E ranges do not overlap
	# existing shared interaction triggers.
	assert(TrialSim.hub_context(Atlas.CARTOGRAPHER).kind=="atlas")
	assert(Atlas.SCOUT.distance_to(TrialSim.WILD_CAMP)>Atlas.REACH+TrialSim.WILD_RETREAT_REACH)
	assert(Atlas.arrow(Vector3.ZERO,Vector3(0,0,-10),0)=="↑" and Atlas.arrow(Vector3.ZERO,Vector3(10,0,0),0)=="→" and Atlas.arrow(Vector3.ZERO,Vector3(-10,0,0),PI*.5)=="↑")
	for i in range(Atlas.POINTS.size()):
		var pos:Vector3=Atlas.POINTS[i]
		assert(absf(pos.x)<14 and absf(pos.z)<17)
		for pillar in TrialSim.PILLARS: assert(pos.distance_to(pillar)>1.6)
		for site in TrialSim.WILD_SITES: assert(pos.distance_to(site)>Atlas.REACH+TrialSim.USE_REACH)
		for j in range(i): assert(pos.distance_to(Atlas.POINTS[j])>Atlas.REACH*2)
		assert(pos.distance_to(TrialSim.WILD_CAMP)>Atlas.REACH+TrialSim.WILD_RETREAT_REACH)
	use.call(2,Vector3.ZERO,1)
	assert(a.atlas==0)
	use.call(2,Atlas.CARTOGRAPHER,2)
	assert(a.atlas==1 and b.atlas==0 and a.ore==2 and a.expeditions==3)
	use.call(2,Atlas.CARTOGRAPHER,3)
	assert(a.atlas==1)
	use.call(2,TrialSim.WILDS_GATE,4)
	assert(world.zone_of(2)==World.FIELD and a.atlas==1)
	use.call(2,Atlas.POINTS[0],5)
	assert(a.atlas==1 and not a.field_contrib)
	use.call(2,Atlas.SCOUT,6)
	assert(a.atlas==2 and b.atlas==0)
	use.call(2,Atlas.POINTS[2],7)
	assert(a.atlas==6 and not a.field_contrib)
	use.call(2,Atlas.POINTS[2],8)
	assert(a.atlas==6)
	# Failed save cannot grant the next reading or modify the prior ledger.
	var saved:=FileAccess.get_file_as_string(path)
	store.path=path+"/absent"
	use.call(2,Atlas.POINTS[0],9)
	assert(a.atlas==6 and store.last_write_failed and FileAccess.get_file_as_string(path)==saved)
	store.path=path
	use.call(2,Atlas.POINTS[0],10)
	assert(a.atlas==7 and Atlas.count(a.atlas)==2 and not a.field_contrib)
	use.call(2,TrialSim.WILD_CAMP,11)
	assert(world.zone_of(2)==World.HUB and a.atlas==7 and a.expeditions==3)
	world.remove_player(2)
	var reopened=Store.new()
	assert(reopened.open(path) and reopened.resume(key).profile.atlas==7 and reopened.resume(ally.key).profile.atlas==0)
	assert(world.add_player(8,"Cartographer",1,1))
	world.apply_profile(world.players[8],reopened.resume(key).profile)
	a=world.players[8]
	use.call(8,Atlas.CARTOGRAPHER,1)
	assert(a.atlas==7)
	use.call(8,TrialSim.WILDS_GATE,2)
	assert(world.zone_of(8)==World.FIELD)
	use.call(8,Atlas.POINTS[1],3)
	assert(a.atlas==Atlas.READY and not a.field_contrib)
	use.call(8,TrialSim.WILD_CAMP,4)
	use.call(8,Atlas.CARTOGRAPHER,5)
	assert(a.atlas==Atlas.COMPLETE and b.atlas==0 and a.clears==4 and a.commissions==2 and a.ore==2 and a.expeditions==3)
	var exact:=FileAccess.get_file_as_string(path)
	use.call(8,Atlas.CARTOGRAPHER,6)
	assert(a.atlas==Atlas.COMPLETE and FileAccess.get_file_as_string(path)==exact)
	assert(reopened.open(path) and reopened.resume(key).profile.atlas==Atlas.COMPLETE)
	assert(reopened.resume(ally.key).profile.atlas==0 and FileAccess.get_file_as_string(backup)==old)
	# Compare actual server displacement and compact protocol, not UI claims.
	a.p=Vector3(0,0,0)
	b.p=Vector3(0,0,0)
	assert(world.movement(8,1,Vector2.UP) and world.movement(3,1,Vector2.UP))
	world.step()
	assert(is_equal_approx(a.p.length(),b.p.length()*1.08))
	var packet:=TrialRuntime.Protocol.encode(world.snapshot_for(8))
	var decoded:=TrialRuntime.Protocol.decode(packet)
	assert(decoded.players[8].atlas==Atlas.COMPLETE and decoded.players[3].atlas==0)
	packet[1][0][0][16]=11
	assert(TrialRuntime.Protocol.decode(packet).is_empty())
	for view in [Vector2(1280,720),Vector2(1024,600),Vector2(800,600),Vector2(640,480)]:
		var layout:=TrialRuntime.HUD.layout(view,4,true,true,true,true)
		assert(not layout.objective.intersects(layout.party) and not layout.objective.intersects(layout.connection))
		assert(not layout.connection.intersects(layout.prompt) and not layout.party.intersects(layout.prompt))
		assert(Rect2(Vector2.ZERO,view).encloses(TrialRuntime.HUD.journal_rect(view)))
	world.close()
	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(backup)
	print("PASS: Echo Atlas personal cross-zone quest (v3 ledger migration and exact backup, ordered acceptance and briefing, independent readings, remote and duplicate rejection, save rollback, retreat and reconnect, exact one-time Compass reward and actual movement, profile isolation, wire and HUD bounds)")

func realm_frontier_qa():
	var S=TrialRuntime.Store
	var W=TrialRuntime.World
	var F=TrialSim.Frontier
	var key:="d".repeat(64)
	var hash_:=key.sha256_text()
	var path:="user://heartwood_qa_"+Crypto.new().generate_random_bytes(8).hex_encode()+".json"
	var old:=" { \"version\": 4, \"profiles\": { \""+hash_+"\": {\"name\":\"Heartwarden\",\"people\":1,\"style\":1,\"clears\":4,\"commissions\":2,\"commission_active\":true,\"ore\":2,\"seal\":0,\"expeditions\":3,\"atlas\":10} } } "
	var file:=FileAccess.open(path,FileAccess.WRITE)
	file.store_string(old)
	file.close()
	var store=S.new()
	assert(store.open(path) and store.resume(key).profile.heartwood==0 and FileAccess.get_file_as_string(path)==old)
	var ally:Dictionary=store.create("Witness",2,3)
	var backup:=path+".v4-"+old.sha256_text().left(12)+".bak"
	assert(not ally.is_empty() and FileAccess.get_file_as_string(backup)==old and S.read_json(path).version==10)
	var world=W.new()
	assert(world.add_player(2,"Heartwarden",1,1) and world.add_player(3,"Witness",2,3) and world.add_player(4,"Scout",3,0) and world.add_player(5,"Vanguard",4,2))
	for resident in world.players.values(): resident.routes=15 # returning travelers
	var a:Dictionary=world.players[2]
	var b:Dictionary=world.players[3]
	world.apply_profile(a,store.resume(key).profile)
	world.apply_profile(b,ally.profile)
	for resident in world.players.values(): resident.routes=15 # returning travelers
	var use:=func(id:int,pos:Vector3,seq:int):
		var hero_:Dictionary=world.players[id]
		hero_.p=pos
		hero_.hub_cd=0.0
		hero_.travel_lock=0.0
		assert(world.action(id,seq,5))
		world.step()
	var front:RefCounted=world.zones[W.FRONTIER]
	world.request_travel(2,W.FRONTIER)
	world.step()
	assert(world.zone_of(2)==W.HUB and TrialSim.hub_context(F.GATE).kind=="frontier_gate")
	use.call(2,F.GATE,1)
	use.call(4,TrialSim.WILDS_GATE,1)
	use.call(5,TrialSim.TRIAL_GATE,1)
	for i in range(W.TRIAL_READY_TICKS): world.step()
	assert(world.counts()==[1,1,1,1,0] and F.safe(a.p))
	for id in [2,3,4,5]:
		var snap:Dictionary=world.snapshot_for(id)
		assert(snap.players.size()==1 and snap.players.has(id) and snap.world_counts==[1,1,1,1,0])
		assert(not TrialRuntime.Protocol.decode(TrialRuntime.Protocol.encode(snap)).is_empty())
	world.remove_player(4)
	world.remove_player(5)
	use.call(2,Vector3.ZERO+Vector3(20,0,0),2)
	assert(front.frontier_state==F.READY)
	use.call(2,F.WARDEN,3)
	assert(front.frontier_state==F.SURGE and front.foes.size()==3)
	var enemy:Dictionary=front.foes.values()[0]
	a.p=enemy.p
	front.enemy_damage(enemy,23,a)
	var fraction:float=enemy.hp/enemy.max_hp
	use.call(3,F.GATE,1)
	assert(world.counts()==[0,0,0,2,0] and F.safe(b.p) and not b.field_contrib and is_equal_approx(fraction,enemy.hp/enemy.max_hp))
	var safe_hp:float=b.hp
	front.hit_player(b,1000)
	front.enemy_damage(enemy,1000,b)
	assert(b.hp==safe_hp and not b.field_contrib and front.foes.has(enemy.id) and front.nearest_foe(b.p,100).is_empty())
	assert(front.walk(Vector3(-13,0,15),Vector3(-1,0,0))==Vector3(-13,0,15))
	assert(front.walk(Vector3(27,0,29),Vector3(20,0,20)).x<F.EXTENT.x)
	var packet:=TrialRuntime.Protocol.encode(world.snapshot_for(2))
	assert(not TrialRuntime.Protocol.decode(packet).is_empty())
	packet[0][23]=9
	assert(TrialRuntime.Protocol.decode(packet).is_empty())
	packet=TrialRuntime.Protocol.encode(world.snapshot_for(2))
	packet[1][0][1][0]=30
	assert(TrialRuntime.Protocol.decode(packet).is_empty())
	world.result_award=func(zone_id:int,zone:RefCounted):
		assert(zone_id==W.FRONTIER and zone.players[2].field_contrib and not zone.players[3].field_contrib and zone.award_state==0)
		assert(store.record_heartwood([hash_]))
		zone.players[2].heartwood=store.profiles[hash_].heartwood
		zone.award_state=1
	for e in front.foes.values(): front.enemy_damage(e,2000,a)
	world.step()
	assert(front.frontier_state==F.BOSS and front.foes.size()==1 and front.foes.values()[0].profile.id=="heartwood")
	front.enemy_damage(front.foes.values()[0],2000,a)
	world.step()
	assert(front.frontier_state==F.VICTORY and front.award_state==1 and a.heartwood==1 and b.heartwood==0)
	var exact:=FileAccess.get_file_as_string(path)
	var pos:Vector3=a.p
	for i in range(248): world.step()
	assert(front.frontier_state==F.READY and world.counts()==[0,0,0,2,0] and a.p==pos and not a.field_contrib)
	assert(FileAccess.get_file_as_string(path)==exact and not store.record_heartwood([hash_,hash_]))
	a.hp=50
	a.heal=0
	front.perform(a,3)
	assert(a.hp==50 and a.invuln>.87 and F.recovery_bonus(99)==12)
	use.call(2,F.WARDEN,4)
	front.countdown=0
	world.step()
	assert(front.frontier_state==F.FAILED and front.foes.is_empty() and a.heartwood==1)
	a.hp=0
	use.call(2,Vector3(10,0,-10),5)
	assert(a.hp==a.max_hp and F.safe(a.p) and not a.field_contrib)
	use.call(2,F.CAMP,6)
	assert(world.zone_of(2)==W.HUB and world.zone_of(3)==W.FRONTIER and a.heartwood==1)
	var restored=S.new()
	assert(restored.open(path) and restored.resume(key).profile.heartwood==1 and restored.resume(key).profile.atlas==10 and restored.resume(key).profile.ore==2 and restored.resume(key).profile.clears==4 and restored.resume(ally.key).profile.heartwood==0)
	world.close()
	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(backup)
	print("PASS: Heartwood public frontier (v4 exact migration, four-zone isolation, remote activation rejection, safe camp, late-join scaling and collision, compact protocol, two stages, durable contribution reward, actual Recovery bonus, reset without travel, failure, regroup and individual retreat)")

func realm_reservoir_qa():
	var S=TrialRuntime.Store
	var R=TrialSim.Reservoir
	var W=TrialRuntime.World
	var key:="f".repeat(64)
	var hash_:=key.sha256_text()
	var path:="user://reservoir_qa_"+Crypto.new().generate_random_bytes(8).hex_encode()+".json"
	var old:=" { \"version\": 6, \"profiles\": { \""+hash_+"\": {\"name\":\"Tidekeeper\",\"people\":1,\"style\":1,\"clears\":4,\"commissions\":2,\"commission_active\":true,\"ore\":2,\"seal\":0,\"expeditions\":3,\"atlas\":10,\"heartwood\":1,\"aether\":1,\"relics\":5,\"relic\":3} } } "
	var file:=FileAccess.open(path,FileAccess.WRITE)
	file.store_string(old)
	file.close()
	var store=S.new()
	assert(store.open(path) and store.resume(key).profile.tidal==0 and store.resume(key).profile.aether==1)
	var ally:Dictionary=store.create("Witness",2,3)
	var backup:=path+".v6-"+old.sha256_text().left(12)+".bak"
	assert(not ally.is_empty() and FileAccess.get_file_as_string(backup)==old and S.read_json(path).version==10)
	assert(store.resume(key).profile.relics==5 and store.resume(key).profile.relic==3 and store.resume(key).profile.ore==2 and store.resume(key).profile.commission_active)
	assert(not store.record_tidal([hash_,hash_]))
	var world=W.new()
	assert(world.add_player(2,"Tidekeeper",1,1) and world.add_player(3,"Witness",2,3) and world.add_player(4,"Observer",0,0))
	for resident in world.players.values(): resident.routes=15 # returning travelers
	var a:Dictionary=world.players[2]
	var b:Dictionary=world.players[3]
	var c:Dictionary=world.players[4]
	world.apply_profile(a,store.resume(key).profile)
	world.apply_profile(b,store.resume(ally.key).profile)
	for resident in world.players.values(): resident.routes=15 # returning travelers
	world.result_award=func(zone_id:int,zone:RefCounted):
		assert(zone_id==W.RESERVOIR and zone.reservoir_state==R.VICTORY)
		assert(a.field_contrib and not b.field_contrib and store.record_tidal([hash_]))
		a.tidal=store.profiles[hash_].tidal
		a.aether=store.profiles[hash_].aether
		zone.award_state=1
	var zone:RefCounted=world.zones[W.RESERVOIR]
	world.request_travel(2,W.RESERVOIR)
	world.step()
	assert(world.zone_of(2)==W.HUB)
	for p in [a,b]:
		p.p=R.GATE
		p.travel_lock=0.0
		world.request_travel(p.id,W.RESERVOIR)
	world.step()
	assert(world.counts()==[1,0,0,0,2] and R.safe(a.p) and R.safe(b.p))
	for id in [2,3,4]:
		var snap:Dictionary=world.snapshot_for(id)
		var decoded:=TrialRuntime.Protocol.decode(TrialRuntime.Protocol.encode(snap))
		assert(not decoded.is_empty() and decoded.players.size()==(1 if id==4 else 2) and decoded.world_counts==[1,0,0,0,2])
	assert(zone.walk(Vector3(0,0,0),Vector3(0,0,-20)).z>R.FLOOD_Z)
	a.travel_lock=0.0
	a.hub_cd=0.0
	zone.perform(a,5)
	# Arrival is close to, but not necessarily inside, the camp return ring.
	assert(zone.reservoir_state==R.READY)
	world.pending_travel.clear()
	a.p=R.ENGINEER
	a.hub_cd=0.0
	zone.perform(a,5)
	assert(zone.reservoir_state==R.PUMPS and zone.foes.size()==2)
	a.p=R.VALVES[0]
	a.hub_cd=0.0
	zone.perform(a,5)
	assert(zone.valve_mask==0)
	var e:Dictionary=zone.foes.values()[0]
	var enemy_hp:float=e.hp
	zone.enemy_damage(e,999,b)
	assert(e.hp==enemy_hp and not b.field_contrib)
	for enemy in zone.foes.values(): zone.enemy_damage(enemy,999,a)
	assert(zone.guard_mask==3 and zone.foes.is_empty() and a.field_contrib)
	a.field_contrib=false
	a.hub_cd=0.0
	zone.perform(a,5)
	assert(zone.valve_mask==1 and zone.valve_time==R.VALVE_TIME and not a.field_contrib)
	var packet:=TrialRuntime.Protocol.encode(world.snapshot_for(2))
	assert(not TrialRuntime.Protocol.decode(packet).is_empty())
	packet[0][27]=0
	assert(TrialRuntime.Protocol.decode(packet).is_empty())
	zone.valve_time=.05
	world.step()
	assert(zone.valve_mask==0 and not a.valve_operator and not a.field_contrib)
	a.hub_cd=0.0
	zone.perform(a,5)
	a.p=R.VALVES[1]
	a.hub_cd=0.0
	zone.perform(a,5)
	assert(zone.reservoir_state==R.BOSS and zone.valve_mask==3 and a.field_contrib and zone.foes.size()==1)
	assert(zone.walk(Vector3(0,0,0),Vector3(0,0,-20)).z<R.FLOOD_Z)
	c.p=R.GATE
	c.travel_lock=0.0
	world.request_travel(4,W.RESERVOIR)
	world.step()
	assert(world.zone_of(4)==W.HUB and world.snapshot_for(4).reservoir_state==R.BOSS)
	e=zone.foes.values()[0]
	assert(e.profile.id=="tideglass")
	enemy_hp=e.hp
	zone.enemy_damage(e,999,a)
	assert(e.hp==enemy_hp)
	a.p=R.CHAMPION+Vector3(0,0,2)
	zone.enemy_damage(e,999,a)
	world.step()
	assert(zone.reservoir_state==R.VICTORY and zone.award_state==1 and a.tidal==1 and a.aether==4 and b.tidal==0 and b.aether==0)
	assert(store.profiles[hash_].relics==5 and store.profiles[hash_].relic==3)
	packet=TrialRuntime.Protocol.encode(world.snapshot_for(2))
	assert(not TrialRuntime.Protocol.decode(packet).is_empty())
	packet[1][0][0][21]=-1
	assert(TrialRuntime.Protocol.decode(packet).is_empty())
	a.travel_lock=0.0
	b.travel_lock=0.0
	zone.countdown=.05
	world.step()
	assert(world.counts()==[3,0,0,0,0] and zone.reservoir_state==R.READY and a.tidal==1 and a.aether==4)
	var restarted=S.new()
	assert(restarted.open(path) and restarted.resume(key).profile.tidal==1 and restarted.resume(key).profile.aether==4)
	var sim:=TrialSim.new()
	sim.realm=true
	assert(sim.add_player(2,"Tidekeeper",1,1))
	sim.phase="wave"
	var hero:Dictionary=sim.players[2]
	sim.apply_profile(hero,restarted.resume(key).profile)
	sim.perform(hero,4)
	assert(is_equal_approx(hero.dodge,1.7) and is_equal_approx(R.dodge_bonus(50),.4))
	world.close()
	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(backup)
	print("PASS: Tideglass reservoir (migration, isolated travel, physical floodgate, expired valve latch, boss access, contribution-only durable reward, auto-return, dodge bonus and malformed frames)")

func realm_gear_qa():
	var S=TrialRuntime.Store
	var W=TrialRuntime.World
	var G=TrialSim.Gear
	var key:="e".repeat(64)
	var hash_:=key.sha256_text()
	var path:="user://relic_qa_"+Crypto.new().generate_random_bytes(8).hex_encode()+".json"
	var old:=" { \"version\": 5, \"profiles\": { \""+hash_+"\": {\"name\":\"Relic Smith\",\"people\":1,\"style\":1,\"clears\":1,\"commissions\":2,\"commission_active\":true,\"ore\":2,\"seal\":0,\"expeditions\":1,\"atlas\":10,\"heartwood\":1} } } "
	var file:=FileAccess.open(path,FileAccess.WRITE)
	file.store_string(old)
	file.close()
	var store=S.new()
	assert(store.open(path) and store.resume(key).profile.aether==9 and store.resume(key).profile.relics==0 and FileAccess.get_file_as_string(path)==old)
	var ally:Dictionary=store.create("Witness",2,3)
	var backup:=path+".v5-"+old.sha256_text().left(12)+".bak"
	assert(not ally.is_empty() and FileAccess.get_file_as_string(backup)==old and S.read_json(path).version==10)
	assert(not store.record_clear([ally.hash,ally.hash]) and store.profiles[ally.hash].aether==0)
	assert(store.record_clear([ally.hash]) and store.record_expedition([ally.hash]) and store.record_heartwood([ally.hash]))
	assert(store.profiles[ally.hash].aether==7)
	for op in ["accept","harvest","harvest","harvest","craft","deliver"]:
		assert(not store.transact(ally.hash,op).is_empty())
	assert(store.profiles[ally.hash].aether==8)
	var world=W.new()
	assert(world.add_player(2,"Relic Smith",1,1) and world.add_player(3,"Witness",2,3))
	var a:Dictionary=world.players[2]
	var b:Dictionary=world.players[3]
	world.apply_profile(a,store.resume(key).profile)
	world.apply_profile(b,store.resume(ally.key).profile)
	world.realm_transact=func(id:int,op:String):return store.transact(hash_ if id==2 else ally.hash,op)
	var hub:RefCounted=world.zones[W.HUB]
	assert(not world.action(2,1,G.action_code(G.BULWARK)))
	assert(not world.action(2,1,10))
	a.p=TrialSim.WORKSHOP
	var forge:=func(item:int,seq:int):
		a.hub_cd=0.0
		a.travel_lock=0.0
		assert(world.action(2,seq,G.action_code(item)))
		world.step()
	forge.call(G.BULWARK,1)
	assert(a.relic==G.BULWARK and a.relics==1 and a.aether==7 and a.max_hp==146 and a.hp==146)
	var saved:=FileAccess.get_file_as_string(path)
	forge.call(G.BULWARK,2)
	assert(a.aether==7 and FileAccess.get_file_as_string(path)==saved)
	store.path=path+"/absent"
	forge.call(G.PRISM,3)
	assert(a.relic==G.BULWARK and a.relics==1 and a.aether==7 and FileAccess.get_file_as_string(path)==saved and store.last_write_failed)
	store.path=path
	forge.call(G.PRISM,4)
	assert(a.relic==G.PRISM and a.relics==3 and a.aether==4 and a.max_hp==122)
	forge.call(G.HEARTROOT,5)
	assert(a.relic==G.HEARTROOT and a.relics==7 and a.aether==2 and a.max_hp==122)
	forge.call(G.NONE,6)
	assert(a.relic==0 and a.relics==7 and a.aether==2)
	forge.call(G.BULWARK,7)
	assert(a.relic==G.BULWARK and a.aether==2 and a.max_hp==146)
	forge.call(G.HEARTROOT,8)
	assert(a.relic==G.HEARTROOT and a.aether==2)
	# Owned items can be changed away from forge, but not when in danger.
	a.hub_cd=0
	assert(world.action(2,9,G.action_code(G.PRISM)))
	a.p=Vector3.ZERO
	a.recall_combat=1.0
	world.step()
	assert(a.relic==G.HEARTROOT)
	a.recall_combat=0
	a.hp=42.0
	forge.call(G.BULWARK,10)
	assert(a.relic==G.BULWARK and a.hp==42 and a.aether==2)
	forge.call(G.NONE,11)
	assert(a.relic==G.NONE and a.hp==42 and a.relics==7 and a.aether==2)
	forge.call(G.HEARTROOT,12)
	assert(a.relic==G.HEARTROOT and a.hp==42 and a.aether==2)
	a.recall_combat=TrialSim.Recall.COMBAT_LOCK
	assert(not world.action(2,13,G.action_code(G.PRISM)))
	a.recall_combat=0
	assert(G.read_safety(G.safety_packet(hub.relic_safe(a)))==1 and G.read_safety(PackedInt32Array([G.SAFETY_FEATURE,2]))==-1)
	hub.foes[999999]={"hp":1.0,"p":a.p+Vector3(10,0,0)}
	assert(not hub.relic_safe(a) and not world.action(2,13,G.action_code(G.PRISM)))
	hub.foes.erase(999999)
	assert(hub.relic_safe(a))

	a.hp=a.max_hp
	# Insufficient currency and malformed ownership never mint equipment.
	var empty:Dictionary=store.create("Empty",0,0)
	assert(store.transact(empty.hash,"relic_1").is_empty() and store.profiles[empty.hash].aether==0)
	assert(not G.valid(1,3) and not G.valid(8,0))
	assert(b.relic==0 and b.relics==0 and b.aether==8)
	# Actual combat effect carries across locations, not just displayed.
	a.p=TrialSim.Frontier.GATE
	a.hub_cd=0
	assert(world.action(2,13,5))
	world.step()
	assert(world.zone_of(2)==W.FRONTIER and a.relic==G.HEARTROOT and not world.action(2,14,G.action_code(G.PRISM)))
	var frontier:RefCounted=world.zones[W.FRONTIER]
	a.hp=30
	a.travel_lock=0
	a.p=TrialSim.Frontier.WARDEN
	frontier.perform(a,3)
	assert(a.hp==30 and a.invuln>.8)
	a.p=TrialSim.Frontier.CAMP
	a.hub_cd=0
	assert(world.action(2,14,5))
	world.step()
	assert(world.zone_of(2)==W.HUB and a.relic==G.HEARTROOT)
	a.p=TrialSim.WORKSHOP
	forge.call(G.PRISM,15)
	a.p=TrialSim.TRIAL_GATE
	a.hub_cd=0
	assert(world.action(2,16,5))
	world.step()
	for i in range(W.TRIAL_READY_TICKS): world.step()
	assert(world.zone_of(2)==W.TRIAL and a.relic==G.PRISM and a.aether==2)
	var arena:RefCounted=world.zones[W.TRIAL]
	var foe:Dictionary=arena.foes.values()[0]
	var hp:float=foe.hp
	a.travel_lock=0
	a.p=foe.p+Vector3(0,0,2)
	arena.perform(a,1)
	assert(is_equal_approx(hp-foe.hp,26.0*1.16*1.12)) # Mage, Sigil + Prism, Resonant main hand.
	var packet:=TrialRuntime.Protocol.encode(world.snapshot_for(2))
	var decoded:=TrialRuntime.Protocol.decode(packet)
	assert(decoded.players[2].aether==2 and decoded.players[2].relics==7 and decoded.players[2].relic==G.PRISM)
	packet[1][0][0][19]=1
	assert(TrialRuntime.Protocol.decode(packet).is_empty())
	packet=TrialRuntime.Protocol.encode(world.snapshot_for(2))
	packet[1][0][0][18]=-1
	assert(TrialRuntime.Protocol.decode(packet).is_empty())
	var reopened=S.new()
	assert(reopened.open(path) and reopened.resume(key).profile.aether==2 and reopened.resume(key).profile.relic==G.PRISM and reopened.resume(key).profile.relics==7 and reopened.resume(key).profile.ore==2 and reopened.resume(key).profile.atlas==10)
	assert(FileAccess.get_file_as_string(backup)==old and reopened.resume(ally.key).profile.aether==8)
	for view in [Vector2(1280,720),Vector2(1024,576),Vector2(800,600),Vector2(640,480)]:
		var boxes:=TrialRuntime.HUD.armory_layout(view)
		assert(Rect2(Vector2.ZERO,view).encloses(boxes.panel) and boxes.panel.encloses(boxes.stow))
		for i in range(3):
			assert(boxes.panel.encloses(boxes.rows[i]) and boxes.rows[i].encloses(boxes.buttons[i]) and not boxes.rows[i].intersects(boxes.stow))
			for j in range(i): assert(not boxes.rows[i].intersects(boxes.rows[j]))
	world.close()
	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(backup)
	print("PASS: Aether armory (legacy credit and exact v5 backup, atomic rewards and purchases, duplicate and insufficient-funds rejection, safe remote equipped-item swapping and stowing, no healing exploit, storage rollback, forge range and combat-zone validation, actual health/damage/class-sustain effects, independent loadouts, restart, malformed wire fields and HUD bounds)")

func realm_social_qa():
	var S=TrialRuntime.Social
	var W=TrialRuntime.World
	var world=W.new()
	assert(world.add_player(2,"Aether Scout",1,1) and world.add_player(3,"Tidal Guard",2,3) and world.add_player(4,"Wayfarer",0,0))
	for resident in world.players.values(): resident.routes=15 # returning travelers
	# Isolated zones are server truth: no destination or sender fields on RPC.
	for id in [2,3]:
		world.players[id].p=TrialSim.Reservoir.GATE
		world.players[id].travel_lock=0.0
		world.request_travel(id,W.RESERVOIR)
	world.step()
	assert(world.counts()==[1,0,0,0,2])
	var social=S.new()
	assert(social.route_chat(world,99,S.REALM,"Intruder",0,true).is_empty())
	assert(social.route_chat(world,2,99,"Bad channel",0,true).is_empty())
	assert(social.route_chat(world,2,S.ZONE,"bad\nline",0,true).is_empty())
	assert(social.route_chat(world,2,S.ZONE,"evil"+String.chr(0x202e),0,true).is_empty())
	assert(social.route_chat(world,2,S.ZONE,"x".repeat(S.MAX_TEXT+1),0,true).is_empty())
	assert(S.clean("  Hola, Eldryth!  ")=="Hola, Eldryth!" and S.clean("   ").is_empty() and S.clean("こんにちは")=="こんにちは")
	var route:Dictionary=social.route_chat(world,2,S.ZONE," [b]Rally[/b] ",0,true)
	assert(route.recipients==[2,3] and route.event.name=="Aether Scout" and route.event.zone==W.RESERVOIR and route.event.text=="[b]Rally[/b]" and S.valid_event(route.event,true))
	assert(social.route_chat(world,2,S.REALM,"Too soon",100,true).is_empty())
	route=social.route_chat(world,2,S.REALM,"Meet at Tideglass",1000,true)
	assert(route.recipients.size()==3 and 4 in route.recipients and route.event.channel==S.REALM and route.event.name==world.players[2].name)
	assert(not social.route_chat(world,2,S.ZONE,"Third",2000,true).is_empty())
	assert(not social.route_chat(world,2,S.ZONE,"Fourth",3000,true).is_empty())
	assert(social.route_chat(world,2,S.ZONE,"Flood",4000,true).is_empty())
	assert(not social.route_chat(world,2,S.ZONE,"Window reset",10000,true).is_empty())
	assert(social.route_ping(world,2,10000,true).is_empty()) # arrival lock
	world.players[2].travel_lock=0.0
	route=social.route_ping(world,2,10000,true)
	assert(route.recipients==[2,3] and route.event.p==world.players[2].p and S.valid_event(route.event,true))
	assert(social.route_ping(world,2,10001,true).is_empty())
	assert(not social.route_ping(world,2,13000,true).is_empty())
	world.players[2].hp=0
	assert(social.route_ping(world,2,16000,true).is_empty())
	world.players[2].hp=world.players[2].max_hp
	route.event.p=Vector3(33999,0,0)
	assert(not S.valid_event(route.event,true))
	assert(not S.valid_event({"kind":99},true))
	world.players[2].p=TrialSim.Reservoir.CAMP
	world.request_travel(2,W.HUB)
	world.step()
	assert(world.zone_of(2)==W.HUB)
	route=social.route_chat(world,2,S.ZONE,"Now in hub",11000,true)
	assert(route.recipients.size()==2 and 4 in route.recipients and not 3 in route.recipients and route.event.zone==W.HUB)
	social.remove(2)
	assert(not social.messages.has(2) and not social.pings.has(2))
	world.close()
	var sim:=TrialSim.new()
	assert(sim.add_player(1,"Host",1,1) and sim.add_player(2,"Guest",2,3))
	assert(social.route_chat(sim,1,S.REALM,"Not a realm",20000,false).is_empty())
	route=social.route_chat(sim,1,S.ZONE,"Party ready",20000,false)
	assert(route.recipients==[1,2] and S.valid_event(route.event,false))
	assert(social.route_ping(sim,1,20000,false).recipients==[1,2])
	# Composer and prompt/hotbar do not overlap, even at the compact viewport.
	for view in [Vector2(800,480),Vector2(960,540),Vector2(1280,720),Vector2(1920,1080)]:
		for editing in [false,true]:
			var area:=TrialRuntime.SocialPanel.bounds(view,editing)
			var layout:=TrialRuntime.HUD.layout(view,4,true,true,true,true)
			assert(area.position.x>=0 and area.position.y>=0 and area.end.x<=view.x and area.end.y<layout.prompt.position.y and not area.intersects(layout.prompt))
	print("PASS: realm social (zone and realm routing, authoritative identity and rally location, unauthenticated and malformed input rejection, burst/cooldown guards, travel and cleanup, party channel and compact panel bounds)")

func realm_capacity_qa():
	var W=TrialRuntime.World
	var P=TrialRuntime.Protocol
	var S=TrialSim
	var world=W.new()
	for id in range(2,10):
		assert(world.add_player(id,"CapacityHero%012d"%id, id%5,id%4))
		for resident in world.players.values(): resident.routes=15 # returning travelers
	assert(not world.add_player(10,"Overflow",0,0) and world.counts()==[8,0,0,0,0])
	var occupied:Array=[]
	for member in world.players.values():
		assert(member.p==S.arrival_position(member.slot) and member.p not in occupied and world.zones[W.HUB].walk(member.p,Vector3.ZERO)==member.p)
		occupied.append(member.p)
	world.step()
	var full:=P.encode(world.snapshot_for(2))
	assert(P.decode(full).players.size()==8 and var_to_bytes(full).size()>1200)
	var pages:=P.hub_pages(full)
	assert(pages.size()==2 and pages[0][1].size()==4 and pages[1][1].size()==4)
	var largest:=0
	for page in pages:
		largest=maxi(largest,var_to_bytes(page).size())
		assert(var_to_bytes(page).size()<1200)
	var join:=TrialRuntime.HubPages.new()
	assert(join.push(pages[1],-1).is_empty() and join.completed==0)
	var merged:=join.push(pages[0],-1)
	assert(merged.players.size()==8 and merged.players.keys()==world.players.keys() and join.completed==1)
	assert(join.push(pages[0],world.tick).is_empty())
	var wrong:Array=pages[1].duplicate(true)
	wrong[0][18]=7
	assert(join.push(wrong,-1).is_empty() and join.rows.is_empty())
	assert(join.push(pages[0],-1).is_empty())
	wrong=pages[1].duplicate(true)
	wrong[0][12]=1
	assert(join.push(wrong,-1).is_empty() and join.rows.is_empty())
	# Missing page and next frame; no hybrid list or stale rollback.
	assert(join.push(pages[0],-1).is_empty())
	world.step()
	var next:=P.hub_pages(P.encode(world.snapshot_for(2)))
	assert(join.push(next[1],-1).is_empty() and join.push(pages[1],-1).is_empty())
	merged=join.push(next[0],-1)
	assert(merged.tick==world.tick and merged.players.size()==8)
	assert(join.push(next[0],-1).is_empty())
	wrong=next[1].duplicate(true)
	wrong[1][0]=next[0][1][0]
	assert(join.push(wrong,-1).is_empty() and join.completed==2)
	var corrupt:=full.duplicate(true)
	corrupt[0][19]=5
	assert(P.decode(corrupt).is_empty())
	corrupt=full.duplicate(true)
	corrupt[0][18]=9
	assert(P.decode(corrupt).is_empty())
	corrupt=full.duplicate(true)
	corrupt[0][19]=1
	assert(P.decode(corrupt).is_empty())
	# Five requests share a tick. Four commit; the fifth must neither move
	# nor consume a slot. Then a real retreat releases a seat.
	for id in range(2,7):
		world.players[id].p=S.Reservoir.GATE
		world.players[id].travel_lock=0.0
		world.request_travel(id,W.RESERVOIR)
	world.step()
	assert(world.counts()==[4,0,0,0,4] and world.zone_of(6)==W.HUB and world.capacity_denied>=1)
	for id in range(2,10):
		var snap:Dictionary=world.snapshot_for(id)
		assert(P.decode(P.encode(snap)).players.size()==4 and snap.players.has(id) and snap.world_counts==[4,0,0,0,4])
	world.players[2].p=S.Reservoir.CAMP
	world.players[2].travel_lock=0.0
	world.request_travel(2,W.HUB)
	world.step()
	assert(world.counts()==[5,0,0,0,3] and world.zone_of(2)==W.HUB)
	world.request_travel(6,W.RESERVOIR)
	world.step()
	assert(world.counts()==[4,0,0,0,4] and world.zone_of(6)==W.RESERVOIR)
	# All residents may return; never strand a hero at a full hub.
	for id in [3,4,5,6]:
		world.players[id].p=S.Reservoir.CAMP
		world.players[id].travel_lock=0.0
		world.request_travel(id,W.HUB)
	world.step()
	assert(world.counts()==[8,0,0,0,0])
	# First four explicit ready requests form a departure, fifth remains
	# an unready spectator. No one is transferred until the grace expires.
	for id in range(2,7):
		world.players[id].p=S.TRIAL_GATE
		world.players[id].travel_lock=0.0
		world.request_travel(id,W.TRIAL)
	world.step()
	assert(world.counts()==[8,0,0,0,0] and not world.players[6].trial_opted)
	for i in range(W.TRIAL_READY_TICKS-1): world.step()
	assert(world.counts()==[4,0,4,0,0] and not world.players[6].trial_opted)
	var arena:RefCounted=world.zones[W.TRIAL]
	arena.finish("defeat")
	arena.countdown=0
	for id in [2,3,4,5]: world.players[id].travel_lock=0.0
	world.step()
	assert(world.counts()==[8,0,0,0,0])
	# Capacity guard also applies to roaming Ashglass and Heartwood.
	for info in [[W.FIELD,S.WILDS_GATE],[W.FRONTIER,S.Frontier.GATE]]:
		for id in range(2,7):
			world.players[id].p=info[1]
			world.players[id].travel_lock=0.0
			world.request_travel(id,info[0])
		world.step()
		assert(world.zones[info[0]].players.size()==4 and world.zone_of(6)==W.HUB)
		for id in [2,3,4,5]:
			world.players[id].p=S.WILD_CAMP if info[0]==W.FIELD else S.Frontier.CAMP
			world.players[id].travel_lock=0.0
			world.request_travel(id,W.HUB)
		world.step()
		assert(world.counts()==[8,0,0,0,0])
	for view in [Vector2(1280,720),Vector2(1024,600),Vector2(800,480),Vector2(640,480)]:
		var layout:=TrialRuntime.HUD.layout(view,8,true,true,true,true)
		assert(Rect2(Vector2.ZERO,view).encloses(layout.party) and not layout.party.intersects(layout.prompt))
	var released_slot:int=world.players[5].slot
	world.remove_player(5)
	assert(world.players.size()==7 and world.add_player(10,"Newcomer",4,1) and world.players[10].slot==released_slot)
	world.close()
	print("PASS: eight-player realm capacity (eight distinct arrival slots, ninth denied, paged hub frames, stale/malformed/missing page guards, atomic four-player gate admission, trial cohort cap, guaranteed return, reconnect slot reuse, compact eight-hero HUD); largest hub page ",largest," bytes")

func realm_wayfinder_qa():
	var W=TrialRuntime.World
	var Guide=TrialRuntime.Wayfinder
	var S=TrialSim
	var world=W.new()
	assert(world.add_player(2,"Wayfinder",3,1))
	for resident in world.players.values(): resident.routes=15 # returning travelers
	var me:Dictionary=world.players[2]
	var snap:Dictionary=world.snapshot_for(2)
	assert(Guide.resolve("auto",snap,me).p==S.STEWARD)
	me.commission_active=true
	var search:Dictionary=Guide.resolve("commission",snap,me)
	assert(search.p==null and search.line.contains("crystal"))
	snap.node_cd[0]=4.0
	assert(Guide.resolve("commission",snap,me).p==null and Guide.resolve("commission",snap,me).line.contains("crystal"))
	snap.node_cd=[1.0,2.0,3.0,4.0]
	assert(Guide.resolve("commission",snap,me).p==null and Guide.resolve("commission",snap,me).line.to_lower().contains("reforming"))
	me.ore=3
	assert(Guide.resolve("auto",snap,me).p==S.WORKSHOP)
	me.seal=1
	assert(Guide.resolve("auto",snap,me).p==S.STEWARD)
	assert(Guide.resolve("atlas",snap,me).p==S.Atlas.CARTOGRAPHER)
	me.atlas=1
	assert(Guide.resolve("atlas",snap,me).p==S.WILDS_GATE)
	snap.world_counts[4]=4
	assert(Guide.resolve("tideglass",snap,me).p==S.Reservoir.GATE and Guide.resolve("tideglass",snap,me).line.contains("unavailable"))
	world.transfer(2,W.RESERVOIR)
	snap=world.snapshot_for(2)
	assert(Guide.resolve("auto",snap,me).p==S.Reservoir.ENGINEER)
	assert(Guide.resolve("commission",snap,me).p==S.Reservoir.CAMP)
	snap.reservoir_state=S.Reservoir.PUMPS
	snap.guard_mask=3
	snap.valve_mask=1
	assert(Guide.resolve("tideglass",snap,me).p==S.Reservoir.VALVES[1])
	snap.reservoir_state=S.Reservoir.VICTORY
	assert(Guide.resolve("auto",snap,me).p==null and Guide.resolve("auto",snap,me).line.contains("return"))
	snap.award_state=2
	assert(Guide.resolve("auto",snap,me).p==null and Guide.resolve("auto",snap,me).line.contains("storage"))
	world.transfer(2,W.FIELD)
	me.atlas=2
	snap=world.snapshot_for(2)
	assert(Guide.resolve("atlas",snap,me).p in S.Atlas.POINTS)
	snap.wild_defeated=2
	assert(Guide.resolve("auto",snap,me).p==S.WILD_SITES[1])
	snap.wild_attuned=2
	assert(Guide.resolve("auto",snap,me).p!=S.WILD_SITES[1])
	world.transfer(2,W.FRONTIER)
	snap=world.snapshot_for(2)
	assert(Guide.resolve("auto",snap,me).p==S.Frontier.WARDEN)
	assert(Guide.resolve("ashglass",snap,me).p==S.Frontier.CAMP)
	world.transfer(2,W.TRIAL)
	snap=world.snapshot_for(2)
	snap.phase="alignment"
	snap.link_mask=1
	snap.link_required=2
	assert(Guide.resolve("auto",snap,me).p==S.RELAYS[1])
	assert(Guide.resolve("return",snap,me).p==null)
	me.hp=0
	assert(Guide.resolve("auto",snap,me).line.contains("Downed"))
	for view in [Vector2(1280,720),Vector2(1024,600),Vector2(800,480),Vector2(640,480)]:
		var a:Dictionary=TrialRuntime.HUD.wayfinder_layout(view)
		assert(Rect2(Vector2.ZERO,view).encloses(a.panel) and a.panel.encloses(a.map_area) and a.panel.encloses(a.close))
		for i in range(a.rows.size()):
			assert(a.panel.encloses(a.rows[i]) and not a.rows[i].intersects(a.map_area))
			if i>0: assert(not a.rows[i].intersects(a.rows[i-1]))
	for z in range(5):
		var bounds:Vector2=Guide.extent(z)
		var point:=TrialRuntime.camera_inside(Vector3(999,5,-999),bounds)
		assert(is_equal_approx(point.x,bounds.x-.85) and is_equal_approx(point.z,-bounds.y+.85) and point.y==5)
	world.close()
	print("PASS: Wayfinder atlas (commission and Atlas paths, gate capacity, cross-zone return, dynamic reservoir valves, Ashglass signals, Heartwood and relays, downed guard, 12 clickable rows at four viewport sizes)")

func presentation_qa():
	assert(Feedback.health_delta(Vector2.ZERO,Vector2(60,70))==0)
	assert(Feedback.health_delta(Vector2(50,70),Vector2(45,70))==-5)
	assert(Feedback.health_delta(Vector2(50,70),Vector2(63,70))==13)
	assert(Feedback.health_delta(Vector2(50,70),Vector2(25,35))==0)
	for style in TrialSim.STYLES:
		var actor_node:Node3D=FactionArt.create(self,Vector3.ZERO,0,style)
		assert(actor_node.has_node("Rig/PaxMantle") and actor_node.has_node("Rig/Cowl"))
		animate_actor(actor_node,true,false)
		PlayerActions.pose(actor_node.get_node("Rig"),"bolt",.5)
		actor_node.free()
	var art=TrialRuntime.ReservoirArt
	var r=TrialSim.Reservoir
	assert(art.pipe_song(r.VICTORY).get_length()>art.pipe_song(r.READY).get_length())
	var cues:={}
	for step in [[r.READY,0,0],[r.PUMPS,0,0],[r.PUMPS,3,0],[r.PUMPS,3,1],[r.BOSS,3,3],[r.VICTORY,3,3],[r.FAILED,0,0]]:
		var line:String=art.story_line(step[0],step[1],step[2])
		assert(not line.is_empty() and not cues.has(line))
		assert(ThemeDB.fallback_font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x<384)
		cues[line]=true
	var waterworks:=TrialRuntime.ReservoirArt.create(self)
	var mock:={"reservoir_state":TrialSim.Reservoir.PUMPS,"guard_mask":3,"valve_mask":0}
	for mask in [0,1,2,0,3]:
		mock.valve_mask=mask
		TrialRuntime.ReservoirArt.update(self,waterworks,mock)
		assert(waterworks.gate.visible)
		for i in range(2): assert(waterworks.works.gauges[i].visible==((mask&(1<<i))!=0))
	mock.reservoir_state=TrialSim.Reservoir.BOSS
	TrialRuntime.ReservoirArt.update(self,waterworks,mock)
	assert(not waterworks.gate.visible and not waterworks.works.wheel.is_visible_in_tree())
	print("PASS: realm presentation (four PAX rigs, signed HP changes and rescaling guard, independent valve indicators, expired latches and gate opening)")

func reach_qa():
	var W=TrialRuntime.World
	var P=TrialRuntime.Protocol
	var S=TrialRuntime.Store
	var path:="user://reach_qa_"+Crypto.new().generate_random_bytes(8).hex_encode()+".json"
	var store=S.new()
	assert(store.open(path))
	var old:Dictionary=store.create("Returning",3,2)
	var data:Dictionary=S.read_json(path)
	data.version=7
	data.profiles[old.hash].erase("routes")
	data.profiles[old.hash].aether=12
	var prior:=JSON.stringify(data)
	var f:=FileAccess.open(path,FileAccess.WRITE)
	f.store_string(prior)
	f.close()
	assert(store.open(path) and store.resume(old.key).profile.routes==15)
	var fresh:Dictionary=store.create("Traveler",1,1)
	var backup:=path+".v7-"+prior.sha256_text().left(12)+".bak"
	assert(FileAccess.get_file_as_string(backup)==prior and store.resume(old.key).profile.aether==12)
	var world=W.new()
	for id in range(2,10): assert(world.add_player(id,"A".repeat(24),1,1))
	var p:Dictionary=world.players[2]
	world.apply_profile(p,fresh.profile)
	world.realm_transact=func(id:int,op:String):return store.transact(fresh.hash,op) if id==2 else {}
	assert(p.routes==0)
	for z in range(1,5):
		p.p=TrialSim.PORTALS[z]
		world.request_travel(2,z)
		world.step()
		assert(world.zone_of(2)==W.HUB and p.routes==(1<<(z-1))-1)
		p.p=TrialSim.PASSES[z]
		world.step()
		assert(TrialSim.entrance(p,z) and world.players[3].routes==0)
	assert(store.open(path) and store.resume(fresh.key).profile.routes==15)
	for i in range(3): world.players[i+2].p=TrialSim.HUNTS[i]
	world.step()
	var hub:RefCounted=world.zones[0]
	assert(hub.foes.size()==3)
	var pages:=P.hub_pages(P.encode(world.snapshot_for(2)))
	var join:=TrialRuntime.HubPages.new()
	assert(var_to_bytes(pages[0]).size()<1200 and var_to_bytes(pages[1]).size()<1200)
	assert(join.push(pages[1],-1).is_empty())
	var merged:=join.push(pages[0],-1)
	assert(merged.players.size()==8 and merged.foes.size()==1 and merged.players[2].routes==15)
	assert(merged.foes.values()[0].p.distance_to(p.p)<65.)
	for id in [3,4]:
		var personal:Dictionary=world.snapshot_for(id)
		assert(personal.foes.size()==1 and personal.foes.values()[0].p.distance_to(world.players[id].p)<65.)
	var enemy:Dictionary=hub.foes.values().filter(func(e):return e.site==0)[0]
	hub.enemy_damage(enemy,999,world.players[3])
	assert(enemy.hp==enemy.max_hp)
	hub.enemy_damage(enemy,999,p)
	assert(p.aether==1 and store.resume(fresh.key).profile.aether==1)
	world.step()
	assert(hub.foes.size()==2)
	p.hp=0
	assert(world.action(2,1,5))
	world.step()
	assert(p.hp==p.max_hp and p.p==TrialSim.arrival_position(p.slot) and p.routes==15)
	world.close()
	for file in [path,backup]: DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	print("PASS: Windreach v7 backup, four locked shortcuts, durable discoveries, eight heroes with three hunts, territory and recovery")

func shore_qa():
	var world:=TrialRuntime.World.new()
	var s=TrialSim
	var hub:RefCounted=world.zones[0]
	var anchor:Vector3=s.VERGE+Vector3(0,0,s.LIP+.83)
	for id in range(2,7):
		assert(world.add_player(id,"Walker "+str(id),id%5,1))
		var p:Dictionary=world.players[id]
		p.routes=1
		p.p=anchor
		p.hp=73
		p.heal=8.0
		assert(world.movement(id,1,Vector2.UP))
	world.step()
	assert(world.counts()==[1,4,0,0,0] and world.capacity_denied==1)
	var walker:Dictionary=world.players[2]
	assert(walker.hp==73 and walker.heal>7 and walker.move==Vector2.UP)
	assert((walker.p+s.VERGE).distance_to(anchor)<1.5 and world.players[6].p.z>5)
	for id in range(2,7): assert(world.movement(id,2,Vector2.ZERO))
	for i in range(6): world.step()
	assert(world.movement(2,3,Vector2.DOWN))
	world.step()
	assert(world.counts()==[2,3,0,0,0] and walker.hp==73 and walker.heal>7 and walker.p.distance_to(anchor)<.5)
	assert(world.movement(6,3,Vector2.UP))
	world.step()
	assert(world.zone_of(6)==1 and world.zone_of(2)==0)
	var wall:Vector3=s.VERGE+Vector3(9,0,s.LIP+.61)
	assert(hub.walk(wall,Vector3.FORWARD*.28)==wall)
	assert(hub.walk(Vector3(-14399,0,0),Vector3.LEFT*3).x> -14400)
	var packet:=TrialRuntime.Protocol.encode(world.snapshot_for(2))
	assert(TrialRuntime.Protocol.decode(packet).players[2].p.distance_to(anchor)<1)
	packet[1][0][1][0]=33601.
	assert(TrialRuntime.Protocol.decode(packet).is_empty())
	world.close()
	print("PASS: Starfall Coast two-way walk, health and cooldown continuity, four admitted, fifth held at rim then admitted, west bounds and east rejection")

func self_test():
	shore_qa()
	reach_qa()
	trial_sim_qa()
	trial_links_qa()
	realm_store_qa()
	realm_outpost_qa()
	realm_wilds_qa()
	realm_zones_qa()
	realm_atlas_qa()
	realm_frontier_qa()
	realm_gear_qa()
	realm_reservoir_qa()
	realm_social_qa()
	realm_capacity_qa()
	realm_wayfinder_qa()
	presentation_qa()
	encounter_geometry_qa()
	creation()
	assert(stat_labels.size()==6 and not launch.disabled)
	var original:=""
	if FileAccess.file_exists(save_path): original=FileAccess.get_file_as_string(save_path)
	field_contracts_qa()
	waystone_qa()
	hunt_qa()
	mastery_qa()
	delve_qa()
	await restoration_qa()
	for k in L.PRESETS:
		stats=L.PRESETS[k].duplicate()
		assert(spend()==27)
	# Every playable people uses an independently identifiable rig, including legacy saves.
	for people in range(5):
		faction=people
		build="Warrior"
		stats=L.PRESETS[build].duplicate()
		state={"name":"Heritage QA","faction":people,"sub":1,"build":build,"stats":stats.duplicate(),"region":0,"found":0,"collected":[],"kills":0,"level":1,"xp":0,"gold":0,"relics":[],"ending":-1}
		remove_overlay()
		make_region(0)
		assert(hero.get_meta("people")==people and read_save().faction==people)
		if people>0:
			for part in ["ArmL","ArmR","LegL","LegR"]: assert(hero.has_node("Rig/"+part))
		animate_actor(hero,true,false)
		animate_actor(hero,false,true)
	faction=0
	sub=0
	# Test every signature in a real region with real combatants, without altering the normal save.
	for style in Progression.SIGNATURES:
		build=style
		stats=L.PRESETS[style].duplicate()
		state={"name":"Signature QA","faction":0,"sub":0,"build":style,"stats":stats.duplicate(),"region":0,"found":0,"collected":[],"kills":0,"level":2,"xp":0,"gold":0,"relics":[],"ending":-1}
		remove_overlay()
		make_region(0)
		var prior:int=enemies.size()
		hero.position=enemies[0].n.position+Vector3(0,0,1.5)
		locked_target=enemies[0].n
		hp=20
		var sig:=signature()
		use_signature()
		assert(signature_cd==sig.cooldown and energy==100-float(sig.cost))
		var expected_action:String={"Warrior":"earthshatter","Mage":"astral","Rogue":"shadowstep","Cleric":"sanctuary"}[style]
		assert(player_action==expected_action and has_skill_fx(expected_action))
		var ap:AnimationPlayer=hero.get_meta("anim")
		assert(ap.current_animation==PlayerActions.clip(expected_action))
		if style=="Cleric": assert(hp>20 and ward_time>0)
		else: assert(enemies.size()==prior and enemies[0].hp>0 and enemies[0].hp<enemies[0].max)
		var prior_energy:=energy
		use_signature()
		assert(energy==prior_energy)
		assert(Progression.points(state)==1 and Progression.train(state,"ward"))
		assert(not Progression.train(state,"ward") and Progression.points(state)==0)
	build="Warrior"
	stats=L.PRESETS["Warrior"].duplicate()
	state={"name":"QA","faction":0,"sub":0,"build":"Warrior","stats":stats.duplicate(),"region":0,"found":0,"collected":[],"kills":0,"level":1,"xp":0,"gold":0,"relics":[],"ending":-1}
	remove_overlay()
	for i in range(7):
		assert(state.region==i)
		make_region(i)
		assert(enemies.size()==L.REGIONS[i].count)
		assert(shards.size()==3)
		assert(resource_nodes.size()==Crafting.NODE_COUNT)
		assert(waystone.get_meta("waystone_region")==i and WaystoneArt.ARRIVAL.z>SAFE_EDGE)
		assert(safe_position(WaystoneArt.ARRIVAL,Vector3(999,0,999))==WaystoneArt.ARRIVAL)
		assert(waystone.has_node("Orbit") and waystone.has_node("Core"))
		for step in range(21):
			var p:=Vector3(0,0,43).lerp(WaystoneArt.ARRIVAL,float(step)/20.0)
			assert(safe_position(p,Vector3(999,0,999))==p)
		assert(guide.position.distance_to(hero.position)<4.5)
		assert(context_prompt().begins_with("E   Speak"))
		assert(citizens.filter(func(c): return c.patrol).size()==1)
		assert(citizens.size()==5 and guide.get_meta("people")==FactionArt.REGION_PEOPLE[i])
		assert(continent.get_node("Town"+str(i)).get_children().filter(func(n): return n.has_meta("art_kit")).size()==10)
		assert(continent.get_node("Town"+str(i)).get_children().filter(func(n): return n.has_meta("community_landmark")).size()==1)
		# Validate the road from the initial spawn through the full safe gate to the exit.
		for z in range(-51,44):
			var road_point:=Vector3(0,0,z)
			assert(safe_position(road_point,Vector3(999,0,999))==road_point)
		for c in citizens:
			var point:Vector3=c.home
			assert(safe_position(point,Vector3(999,0,999))==point)
		for c in citizens: assert(c.n.get_meta("people")==FactionArt.REGION_PEOPLE[i])
		for e in enemies: assert(e.origin.z < SAFE_EDGE-2.0)
		encounter_region_qa(i)
		interact()
		assert(guide_seen())
		close_menu()
		# Exercise collection and damage through normal game actions.
		while not shards.is_empty():
			hero.position=shards[0].position
			interact()
		# A basic attack can kill a casting enemy; its marker must disappear immediately.
		var casting_enemy:=enemies[0]
		hero.position=casting_enemy.n.position+Vector3(0,0,1.1)
		begin_enemy_cast(casting_enemy,casting_enemy.profile.attack)
		var dead_warning:MeshInstance3D=casting_enemy.warning
		while not enemies.is_empty():
			hero.position=enemies[0].n.position
			cooldown=0
			attack(false)
		assert(casting_enemy.cast.is_empty() and not dead_warning.is_visible())
		assert(state.found==3 and state.kills==L.REGIONS[i].count)
		if i==0:
			assert(state.level>=2 and Progression.points(state)>=1)
			assert(Progression.train(state,"might"))
			assert(talent_rank("might")==1)
			assert(Progression.points(state)==int(state.level)-2)
		assert(read_save().kills==state.kills)
		if i==0:
			# The initial state is a pre-0.5 save with no materials or survey fields.
			assert(Crafting.count(state,"ore")==0 and Crafting.tonic_count(state)==0)
			assert(not state.has("materials"))
			var before:Dictionary=state.duplicate(true)
			assert(not Crafting.craft(state,"weapon",0) and state==before)
			var places:Dictionary={}
			for r in resource_nodes: places[r.id]=r.n.position
			hero.position=guide.position
			assert(not gather_resource(0) and not craft_at_workshop("weapon") and not claim_survey())
			while not resource_nodes.is_empty():
				hero.position=resource_nodes[0].n.position
				assert(context_prompt().begins_with("E   Gather"))
				interact()
			for kind in Crafting.MATERIALS: assert(Crafting.count(state,kind)==6)
			before=state.duplicate(true)
			assert(not Crafting.gather(state,0,0) and not Crafting.gather(state,1,0) and state==before)
			assert(Crafting.survey_ready(state,0))
			hero.position=citizens[3].n.position
			interact()
			assert(not active and claim_survey())
			before=state.duplicate(true)
			assert(not claim_survey() and state==before)
			close_menu()
			hero.position=citizens[4].n.position
			# Full bag and wrong-region recipes may never spend resources.
			var full:=state.duplicate(true)
			full.inventory=[]
			for j in range(Crafting.BAG_LIMIT): full.inventory.append({"name":"QA"})
			var snapshot:=full.duplicate(true)
			assert(not Crafting.craft(full,"weapon",0) and full==snapshot)
			assert(not Crafting.craft(full,"armor",1) and full==snapshot)
			interact()
			assert(not active)
			var before_bag:int=state.inventory.size()
			var gold_before:int=state.gold
			var craft_buttons:=overlay.find_children("*","Button",true,false)
			for b in craft_buttons:
				if b.text=="Craft":
					b.pressed.emit()
					break
			assert(state.inventory.size()==before_bag+1 and state.inventory[-1].name=="Shoreforged Edge")
			assert(state.gold==gold_before-6 and Crafting.count(state,"ore")==3)
			for id in ["armor","focus","tonic"]: assert(craft_at_workshop(id))
			for kind in Crafting.MATERIALS: assert(Crafting.count(state,kind)==0)
			assert(Crafting.tonic_count(state)==2 and state.inventory.size()==before_bag+3)
			close_menu()
			hp=20
			use_tonic()
			assert(hp==75 and Crafting.tonic_count(state)==1 and tonic_cd>0)
			use_tonic()
			assert(Crafting.tonic_count(state)==1)
			tonic_cd=0
			hp=max_hp()
			use_tonic()
			assert(Crafting.tonic_count(state)==1)
			state=read_save()
			assert(Crafting.survey_done(state,0) and Crafting.gathered(state,0).size()==Crafting.NODE_COUNT)
			assert(Crafting.tonic_count(state)==1)
			assert(not Crafting.gather(state,0,1) and not Crafting.claim_survey(state,0))
			make_region(0)
			assert(resource_nodes.is_empty() and shards.is_empty() and enemies.is_empty() and guide_seen())
			var restored:=resource_sites(0)
			for id in places: assert(restored[int(id)]==places[id])
		hero.position=gate.position
		interact()
		if i<6: walk_region_qa(i+1)
	show_ending(2)
	assert(read_save().ending==2 and read_save().relics.size()==6)
	assert(read_save().cleared_regions.size()==7 and read_save().talents.might==1)
	assert(Crafting.tonic_count(read_save())==1 and Crafting.survey_done(read_save(),0))
	close_menu()
	var completed:=state.duplicate(true)
	waystone_arrive_qa(0)
	assert(state.ending==2 and state.frontier==6 and enemies.is_empty() and shards.is_empty())
	resume_save()
	assert(active and state.region==0 and state.ending==2)
	waystone_arrive_qa(6)
	assert(enemies.is_empty() and shards.is_empty())
	hero.position=gate.position
	interact()
	assert(not active and state.ending==2 and press_menu_button("Return to game"))
	assert(state.gold==completed.gold and state.xp==completed.xp and state.relics==completed.relics)
	if original.is_empty():
		DirAccess.remove_absolute(save_path)
	else:
		var f:=FileAccess.open(save_path,FileAccess.WRITE)
		f.store_string(original)
		f.close()
	print("PASS: 7 settlement Waystones, real atlas buttons, discovery checks, safe travel, legacy backup and migration, exact guardian and chest persistence, partial contracts, reload, one-time shrine rewards, return after ending; repeatable hunts in seven regions, actual accept/claim buttons, reachable sites, unengaged patrols, combat and durable unique kills, travel/reload, repeat acceptance, separate campaign/contract ledgers, exact crafting/gold/XP rewards; 8 class masteries, unlock/resource/range guards, sunder damage, real incoming guard and energy refund, frost pursuit slowdown, three-target chain, venom timed lethal tick and save, Nightfall bonus, judgment healing and exact field pulses, safety, expiration and reload; 7 optional field contracts, reachable sites, NPC acceptance/claim UI, realistic escort pace, wait/regroup, idle after arrival and save/load, named gold turn-ins, ordered terminals, discoveries, deliveries, two-wave defenses, retreat/reload reset, separate kill ledger, single rewards, save/load and revisits; 7 enemy species, all 18 attack geometries, locked telegraphs, real hits/misses, dodge immunity, interruptions, safety, boss phases, obstacle steering and death cleanup; five playable peoples, seven regional art kits and local residents, presets, four signatures, talents, seven regions, resource spawn/collection, workshop UI, all recipes, full pack and duplicate guards, survey reward, tonic cooldown, save/load, ending")
	await finish_qa()

func authority_self_test():
	# These are the same authoritative models used by the dedicated realm:
	# input/rate/collision checks, combat, persistence, zones, social routing
	# and the established eight-seat boundary. No player save is opened.
	trial_sim_qa()
	trial_links_qa()
	realm_store_qa()
	realm_outpost_qa()
	realm_wilds_qa()
	realm_zones_qa()
	realm_atlas_qa()
	realm_frontier_qa()
	realm_gear_qa()
	realm_reservoir_qa()
	realm_social_qa()
	realm_capacity_qa()
	print("PASS: native authority-only self-test; no camera, UI, audio or campaign state")
	await get_tree().process_frame
	get_tree().quit()
