extends SceneTree
## Same-camera QA fixture for exact isolated playable source. No accounts, network,
## saves, or opening scene. Uses the game's atmosphere, Outpost, Wilds, labels,
## stream instances, cover, and camera FOV. Headless only validates composition.
const Game=preload("res://game.gd")
const Runtime=preload("res://trial_runtime.gd")
const Outpost=preload("res://realm_outpost.gd")
const Reach=preload("res://reach_art.gd")
const World=preload("res://realm_world.gd")
const Store=preload("res://realm_store.gd")
const Avatar=preload("res://realm_avatar.gd")
const Sites=World.Sim.Land.Sites
const Route=preload("res://tests/tidewatch_opening_route_probe.gd")
const ENTRANCE_R3="res://assets/tidewatch_entrance_r3/Tidewatch-Entrance-R3-Contact-UV.glb"
const ENTRANCE_SHA="43bdf7549aa1a9a4111c1225253aa9d38ccd1941262da780460506739032da62"
const R2_SHA="5c0bf454d50e6d9b07a0f386bed5cf26a30ca44f164ad512810c2cde8297f0aa"
const KIT="res://assets/tidewatch_hearth_r2/Tidewatch-Hearth-R2-Kit.glb"
# Explicit world coordinates; do not frame candidate differently.
const CAMERAS=[
 ["offline_campaign_north_arrival",Vector3(121,0,-52),Vector3(188,1,47),true],
 ["authored_road_crest",Vector3(82,0,17),Vector3(134,1.5,24),true],
 ["authored_road_turn",Vector3(134,0,24),Vector3(188,2,24),true],
 ["authored_crossroads",Vector3(188,0,24),Vector3(188,2,46),true],
 ["south_gate",Vector3(187.6,2,36),Vector3(188,2.1,48),false],
 ["gate_contact",Vector3(185.4,.55,44.1),Vector3(184.35,.2,46),false],
 ["gate_roof",Vector3(187.4,3.9,43),Vector3(184.35,3.65,46),false],
 ["lantern_contact",Vector3(184.,.62,53.2),Vector3(182.1,.3,52),false],
 ["street",Vector3(190.5,2,54),Vector3(188,1.6,67),false],
 ["hearth_approach",Vector3(189,2.1,58),Vector3(188,1.7,67),false],
 ["hearth_close",Vector3(191,1.8,61),Vector3(187,1.25,69),false],
 ["merchant_close",Vector3(175.3,1.55,63.7),Vector3(171.75,1.1,62),false],
 ["merchant_far",Vector3(96,4,59),Vector3(169,2.5,62),false],
 ["player_rest_thirdperson",Vector3(187,5.2,55),Vector3(188,1.5,65.5),false],
 ["player_feet_close",Vector3(190.8,1.5,62.8),Vector3(188,.52,65),false],
]
var checks:=0
var faults:=0
func _initialize():run.call_deferred()
func ck(ok:bool,label_:String):
 checks+=1
 if not ok:faults+=1;push_error(label_)
func xyz(v:Vector3)->Array:return [v.x,v.y,v.z]
func bounds(mi:MeshInstance3D)->AABB:return mi.global_transform*mi.mesh.get_aabb()
func arg(prefix:String)->String:
 for a in OS.get_cmdline_user_args():
  if a.begins_with(prefix):return a.substr(prefix.length())
 return ""
func stats(ms:Array[float])->Dictionary:
 ms.sort()
 return {"frames":ms.size(),"median":ms[ms.size()/2],"p95":ms[mini(ms.size()-1,int(ceil(ms.size()*.95))-1)],"max":ms.back()}
func missing_imports(base:String)->Array:
 var result:Array=[]
 for child in DirAccess.get_directories_at(base):
  result.append_array(missing_imports(base+"/"+child))
 for name_ in DirAccess.get_files_at(base):
  if not name_.ends_with(".glb.import"):continue
  var config:=ConfigFile.new()
  if config.load(base+"/"+name_)!=OK:result.append(base+"/"+name_);continue
  var exact:String=config.get_value("remap","path","")
  if exact.is_empty() or not FileAccess.file_exists(exact):result.append(base+"/"+name_)
 result.sort()
 return result
func authority_rest():
 var w:=World.new()
 w.zones[World.HUB].foes.clear()
 var ledger:=Store.new()
 ck(Store.atomic_json("user://hearth-benchmark-v17.json",{"version":17,"profiles":{}}) and ledger.open("user://hearth-benchmark-v17.json"),"isolated v17")
 for i in [1,2]:
  var hero:=ledger.create("Hearth fixture "+str(i),0,0)
  ck(w.add_player(i,"Hearth fixture "+str(i),0,0),"real authority actor")
  w.apply_profile(w.players[i],hero.profile)
 var saved:=ledger.profiles.duplicate(true)
 var a:Dictionary=w.players[1];var b:Dictionary=w.players[2]
 var center:Vector3=Sites.POINTS[0]+Sites.REST
 a.p=center-Vector3(0,0,9);b.p=center-Vector3(0,0,10)
 a.hp=a.max_hp-25.;b.hp=b.max_hp-25.
 var old_b:Vector3=b.p
 # Actual movement packets along existing main street, from a controlled
 # near-hearth initial position. No teleport into the rest radius.
 var seq:=0
 for tick in range(120):
  if a.p.distance_to(center)<.45:break
  seq+=1
  var direction:Vector3=(center-a.p).normalized()
  ck(w.movement(1,seq,Vector2(direction.x,direction.z)),"legitimate movement")
  w.step()
 ck(Sites.hearth(a.p) and a.p.distance_to(center)<.6,"walk to original rest radius")
 ck(b.p==old_b and not Sites.hearth(b.p),"second hero outside radius")
 seq+=1;w.movement(1,seq,Vector2.ZERO)
 a.hp=a.max_hp-25.;b.hp=b.max_hp-25.
 var hp:float=b.hp
 ck(w.action(1,1,5),"normal E rest action")
 ck(not w.action(1,1,5),"duplicate rejected")
 w.step()
 ck(a.hp==a.max_hp and b.hp==hp,"rest heals only present acting hero")
 ck(not w.hub_fault and ledger.profiles==saved,"rest no ledger or realm fault")
 var cold:=Store.new()
 ck(cold.open("user://hearth-benchmark-v17.json") and cold.profiles==saved,"cold v17 intact")
 w.close()
func run():
 var args:=OS.get_cmdline_user_args()
 if not "--isolated-local-qa" in args or not OS.get_user_data_dir().contains("hearth-benchmark-qa-"):
  push_error("Requires actual disposable user-data directory containing hearth-benchmark-qa-");quit(3);return
 var headless:=DisplayServer.get_name()=="headless"
 var dry:="--plan-only" in args
 if headless and not dry:
  push_error("No rendering display; refusing screenshot or frame data");quit(3);return
 var expected:=arg("--expect-hearth=")
 var source_id:=arg("--source-id=")
 var entrance:=arg("--expect-entrance=")
 if entrance not in ["r2","r3"]:
  push_error("Specify isolated Entrance R2 or R3");quit(3);return
 if expected not in ["r2","original"] or source_id.is_empty():
  push_error("Set exact --source-id and --expect-hearth=r2 or original");quit(3);return
 # No game._ready/title/audio or live connect: scene is assembled exactly
 # like switch_zone() with the original art and environment methods.
 var g:=Game.new()
 var scene:=Node3D.new();root.add_child(scene);g.world=scene;g.atmosphere(0)
 var world:=g.node(scene,Vector3.ZERO);world.name="Windreach";g.world=world
 var art:=Outpost.create(g,false,true)
 var wild:=g.node(world,World.Sim.VERGE);wild.name="Ashglass";g.world=wild
 Runtime.Wilds.create(g)
 g.world=scene
 for label:Label3D in scene.find_children("*","Label3D",true,false):
  Runtime.Vista.readable_label(label)
 for mesh:MeshInstance3D in wild.find_children("*","MeshInstance3D",true,false):mesh.visibility_range_end=86
 var cover:=world.get_node("NaturalGroundCover")
 ck(art.hearth_posts.size()==70,"actual outpost 70 original roots")
 var town:=world.get_node("Town0") as Node3D
 var beacons:=town.find_children("HearthBeacon","MeshInstance3D",true,false)
 var inlays:=town.find_children("HearthInlay","MeshInstance3D",true,false)
 var street:bool=world.get_meta("tidewatch_street_terrain",false)
 ck(beacons.size()==(2 if expected=="r2" else 0) and inlays.size()==(1 if expected=="r2" else 0),"expected real art revision")
 if expected=="r2":
  ck(FileAccess.get_sha256(KIT)==R2_SHA,"exact authored GLB")
  ck(street,"combined Street R2 active")
  var ground_y:float=Reach.cover_height(Sites.POINTS[0]+Sites.REST,true)-.045
  ck(absf(ground_y+.045)<.0001,"actual visual floor y")
  for beacon:MeshInstance3D in beacons:
   ck(absf(bounds(beacon).position.y-ground_y+.015)<.001,"15 mm seated supports")
   ck(beacon.get_parent() in art.hearth_posts,"original clear-view roots")
  for inlay:MeshInstance3D in inlays:
   ck(absf(bounds(inlay).position.y-ground_y-.003)<.001,"3 mm inlay separation")
   ck(inlay.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,"shallow inlay no shadow")
 # Verify selected actual scene geometry, not simply an asset file existing.
 var base_y:= -.060 if entrance=="r3" else 0.
 if entrance=="r3":ck(FileAccess.get_sha256(ENTRANCE_R3)==ENTRANCE_SHA,"exact Entrance R3 handoff")
 for spec in [["EntrancePier",2],["Wall",2],["WallCrown",2],["StreetLantern",8]]:
  var parts:=town.find_children(spec[0],"MeshInstance3D",true,false)
  ck(parts.size()==spec[1],"original entrance count "+spec[0])
  for mesh in parts:
   ck(absf(bounds(mesh).position.y-base_y)<.001,"selected corrected contact envelope "+spec[0])
 var near_count:=0
 for anchor in town.find_children("TidewatchStream","Node3D",true,false):
  if anchor.asset_index!=1:continue
  near_count+=1
  anchor.stream_at(anchor.global_position)
  ck(anchor.model!=null and not anchor.distant,"real near stream")
  ck((anchor.model.find_child("TradeSacks",false,false)!=null)==(expected=="r2"),"correct near sack revision")
  anchor.stream_at(anchor.global_position+Vector3(80,0,0))
  ck(anchor.distant and anchor.model.find_child("TradeSacks",false,false)==null,"unchanged far cottage")
  anchor.stream_at(anchor.global_position+Vector3(67,0,0))
  ck(anchor.distant,"far tier hysteresis")
  anchor.stream_at(anchor.global_position+Vector3(62,0,0))
  ck(not anchor.distant,"near tier hysteresis")
  anchor.stream_at(anchor.global_position+Vector3(400,0,0))
  ck(anchor.model==null,"unload distant model")
 ck(near_count==4,"four original merchant anchors")
 var sun:DirectionalLight3D
 var env:Environment
 for child in scene.get_children():
  if child is DirectionalLight3D:sun=child
  if child is WorldEnvironment:env=child.environment
 ck(sun!=null and env!=null,"actual gameplay lighting")
 # Current scene has static daylight; night is deliberately a DIAGNOSTIC,
 # not an assertion that a day/night gameplay feature exists.
 var original_light:=sun.light_energy
 var original_ambient:=env.ambient_light_energy
 var original_color:=sun.light_color
 var original_rotation:=sun.rotation_degrees
 var night:="--night-diagnostic" in args
 var at:=Sites.POINTS[0]+Sites.REST-Vector3(0,0,2)
 at.y=Reach.height_at(at,true)
 var avatar:Node3D
 var import_cfg:=ConfigFile.new()
 var remap_path: String = ""
 if import_cfg.load("res://assets/pax-rig-v1.glb.import")==OK:remap_path=import_cfg.get_value("remap","path","")
 var rig_present:=not remap_path.is_empty() and FileAccess.file_exists(remap_path) and ResourceLoader.exists("res://lods/pax-rig-v1.res")
 var unavailable_imports:=missing_imports("res://assets")
 var avatar_status:="BLOCKED_EXACT_IMPORTED_RIG_NOT_RESTORED"
 if rig_present:
  avatar=Avatar.create(g,at,0,0,true)
  avatar.rotation.y=PI
  avatar.hide()
  if avatar.get_script()==Avatar and avatar.global_position.is_equal_approx(at):
   avatar_status="EXACT_RUNTIME_RIG_CREATED"
  else:
   avatar_status="BLOCKED_ORIGINAL_RIG_INSTALL_FAILED"
   avatar.free();avatar=null
 if not dry and (avatar==null or not unavailable_imports.is_empty()):
  push_error("Exact original runtime avatar and all original imported GLB resources required; restore pinned compiled graphics before capture")
  scene.free();g.world=null;g.free();quit(3);return
 ck(at.is_finite() and absf(at.y-Reach.height_at(at,true))<.001,"player-camera target at actual authority presentation height")
 var trace:=Route.new().run()
 ck(trace.failures.is_empty() and trace.quest_started,"real current fresh commission and Tidewatch contact")
 var cameras:Array=CAMERAS.duplicate(true)
 for c in trace.camera_samples:
  cameras.append([c.stage,Vector3(c.eye[0],c.eye[1],c.eye[2]),Vector3(c.focus[0],c.focus[1],c.focus[2]),false,Vector3(c.position[0],c.position[1],c.position[2]),c.yaw])
 var rows:Array=[]
 var dir:="user://tidewatch-benchmark"
 if not dry:
  DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
  root.size=Vector2i(1280,720)
  Engine.max_fps=0
  DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
 for mode in (["day","night_diagnostic"] if night else ["day"]):
  sun.light_energy=original_light if mode=="day" else .16
  sun.light_color=original_color if mode=="day" else Color("#829bc8")
  sun.rotation_degrees=original_rotation if mode=="day" else Vector3(-18,36,0)
  env.ambient_light_energy=original_ambient if mode=="day" else .13
  for camera in cameras:
   var eye:Vector3=camera[1];var focus:Vector3=camera[2]
   if camera[3]:eye.y=Reach.cover_height(eye,true)+1.8
   if is_instance_valid(avatar):
    avatar.visible=str(camera[0]).begins_with("player_") or camera.size()>4
    avatar.position=camera[4] if camera.size()>4 else at
    avatar.rotation.y=camera[5] if camera.size()>4 else PI
   g.cam.position=eye;g.cam.look_at(focus)
   cover.follow(eye,true)
   for anchor in town.find_children("TidewatchStream","Node3D",true,false):anchor.stream_at(eye)
   Outpost.clear_view(art,eye,focus)
   ck(g.cam.global_position.is_equal_approx(eye) and g.cam.fov==64 and g.cam.far==220,"exact game camera "+camera[0])
   ck(cover.pending.is_empty() and cover.patches.size()==25,"settled actual ground cover "+camera[0])
   var row:Dictionary={"camera":camera[0],"lighting":mode,"eye":xyz(eye),"focus":xyz(focus),"fov":g.cam.fov,"far":g.cam.far,"cover_cells":cover.patches.size(),"actual_avatar_visible":is_instance_valid(avatar) and avatar.visible,"visible_hearth_nodes":beacons.filter(func(n):return n.is_visible_in_tree()).size()}
   if not dry:
    # Warm the ACTUAL displayed frame; measured samples after settling,
    # no CPU/headless values represented as graphics performance.
    for i in range(30):await RenderingServer.frame_post_draw
    var ms:Array[float]=[]
    var draws:Array[float]=[]
    var tris:Array[float]=[]
    var start:=Time.get_ticks_usec()
    for i in range(120):
     await RenderingServer.frame_post_draw
     var now:=Time.get_ticks_usec()
     ms.append((now-start)/1000.);start=now
     draws.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
     tris.append(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
    row.frame_time_ms=stats(ms);row.draw_calls=stats(draws);row.primitives=stats(tris)
    row.video_memory_bytes=Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)
    row.texture_memory_bytes=Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)
    var im:=root.get_texture().get_image()
    var file:String=dir+"/"+mode+"_"+str(camera[0])+".png"
    ck(im!=null and not im.is_empty() and im.get_width()==1280 and im.get_height()==720,"real framebuffer dimensions")
    if im!=null and not im.is_empty():
     ck(im.save_png(file)==OK,"actual PNG write")
     row.capture=file
   rows.append(row)
 authority_rest()
 var source_pins:Dictionary={}
 for name in ["project.godot","game.gd","reach_art.gd","region_art.gd","tidewatch_art.gd","ground_cover.gd","tidewatch_hearth_art.gd","realm_outpost.gd","realm_vista.gd","trial_runtime.gd","realm_journey.gd","realm_wayfinder.gd","wilderness_paths.gd","trial_sim.gd","tests/tidewatch_entrance_r3_capture.gd","tests/tidewatch_opening_route_probe.gd","assets/tidewatch_hearth_r2/Tidewatch-Hearth-R2-Kit.glb"]:
  var path:String="res://"+name
  if FileAccess.file_exists(path):source_pins[name]=FileAccess.get_sha256(path)
 if entrance=="r3":source_pins[ENTRANCE_R3]=FileAccess.get_sha256(ENTRANCE_R3)
 var report:Dictionary={"opening_trace":trace,"missing_glb_imports":unavailable_imports,"expected_entrance":entrance,"source_pins":source_pins,"avatar_fixture_status":avatar_status,"status":"HEADLESS_PLAN_ONLY" if dry else "RENDERED_FIXTURE_REQUIRES_INSPECTION","source_id":source_id,"expected_hearth":expected,"display":DisplayServer.get_name(),"renderer":ProjectSettings.get_setting("rendering/renderer/rendering_method"),"adapter":RenderingServer.get_video_adapter_name() if not dry else null,"checks":checks,"failures":faults,"cameras":rows,"night_is_diagnostic":night}
 var output:=FileAccess.open("user://tidewatch-benchmark-report.json",FileAccess.WRITE)
 output.store_string(JSON.stringify(report,"\t"));output.close()
 print(JSON.stringify(report))
 scene.free();g.world=null;g.free()
 quit(0 if faults==0 else 1)
