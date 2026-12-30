extends SceneTree
const G=preload("res://game.gd")
const T=preload("res://trial_runtime.gd")
const W=preload("res://realm_world.gd")
const S=W.Sim
const Store=preload("res://realm_store.gd")
const Journey=preload("res://realm_journey.gd")
const Protocol=preload("res://trial_protocol.gd")
const Combat=preload("res://enemy_combat.gd")

const Story=S.Story
const Wayfinder=preload("res://realm_wayfinder.gd")
const QuestPlan=preload("res://party_quest_plan.gd")
const PATH="user://r70-journey-v17.json"
class FixtureGame extends G:
 func _ready():
  rng.seed=1001;volume=0.;ui=CanvasLayer.new();add_child(ui)
 func _process(_dt):pass
class FixtureRuntime extends T:
 func _ready():set_process(false)
 func local_id()->int:return 1
var world=W.new()
var ledger=Store.new()
var hashes={}
var g:G
var t:T
var last_pressed=0
var rows=[]
var events=[]
var txs=[]
var fails=[]
var notices=[]
var clearance={}
var previous={}
var latest={}
var out=OS.get_environment("QA_SHOTS")
var last_stage=""
var fight_id=-1
var dodges=0
var avoided=0
var duel_seq=-1
var last_attack=0
var first_guard_tick=-1
var last_gate=0
var last_heal=0
var receipt_rows=[]
var state_prev={}
var traveled=0.
var optional=true
var guidance_checks=[]
var recovery_checks=[]
var hurt_seen=false
var guard_done=false
var warned_checked=false
var drank=false
func _initialize():call_deferred("run")
func need(ok:bool,msg:String):
 if not ok:fails.append(msg);printerr("FAIL ",msg)
func v(p:Vector3)->Array:return [p.x,p.y,p.z]
func r(p:Rect2)->Array:return [p.position.x,p.position.y,p.size.x,p.size.y]
func player()->Dictionary:return world.players[1]
func evt(kind:String,x):
 var row={"tick":world.tick,"kind":kind,"data":x};events.append(row);print("EVENT ",JSON.stringify(row))
func tx(id:int,op:String)->Dictionary:
 if not hashes.has(id):return {}
 var x=ledger.transact(hashes[id],op)
 txs.append({"tick":world.tick,"id":id,"op":op,"ok":not x.is_empty()})
 return x
func receive(data:Dictionary):
 # Authoritative snapshots decoded using the exact wire protocol. Only
 # fixture transport changes: client receipt branch with no RPC/network.
 t.hosting=false;t.receive_local(data.duplicate(true));t.hosting=true
func sync():
 var f=world.snapshot_for(1)
 f.story=player().story.duplicate()
 var d=Protocol.decode(Protocol.encode(f,true),true,true)
 need(not d.is_empty(),"actual wire decode")
 if d.is_empty():return
 for k in ["story","chart","broad","provinces","towns","camp_hearths"]:d[k]=f[k]
 # The actual survey page is separately supplied by the authority; use its
 # exact personal values, not a synthetic discovered map.
 t.my_map={"chart":f.chart,"broad":f.broad,"provinces":f.provinces,"towns":f.towns,"camp_hearths":f.camp_hearths}
 previous=latest
 latest=d.duplicate(true)
 receive(d)
 # Exact authoritative reliable-view packets, only transport substituted.
 # This was missing from the earlier fixture and does not change production.
 var zone=world.zone_of(1)
 var zone_world=world.zones[zone]
 t.hosting=false
 t.receive_map(S.Gear.safety_packet(zone_world.relic_safe(player())))
 t.receive_map(S.Charms.packet(zone,zone_world.players,1))
 t.hosting=true
 t.supplies=player().supplies.duplicate()
func key(code:int,pressed:bool,echo:=false):
 var e=InputEventKey.new();e.physical_keycode=code;e.keycode=code;e.pressed=pressed;e.echo=echo
 if code in [KEY_W,KEY_S,KEY_A,KEY_D]:Input.parse_input_event(e);Input.flush_buffered_events()
 else:t.input_event(e)
func tap(code:int):key(code,true);key(code,false)
func walking(code:int):
 if code!=last_pressed:
  if last_pressed:key(last_pressed,false)
  if code:key(code,true)
  last_pressed=code
func stop():walking(0);t.send_move(Vector2.ZERO)
func go(dest:Vector3):
 var dir:Vector3=dest-player().p
 if dir.length()<.01:stop();return
 t.yaw=atan2(-dir.x,-dir.z);walking(KEY_W);t.send_move(t.player_move())
func tick(draw:=false):
 var pos:Vector3=player().p
 world.step();sync()
 traveled+=pos.distance_to(player().p)
 g.clock+=.05
 if draw or world.tick%4==0:draw_camera(.05 if draw else .2)
 if world.tick%20==0:
  var q=t.route()
  rows.append({"tick":world.tick,"p":v(player().p),"hp":player().hp,"action_id":player().action_id,"commissions":player().commissions,"ore":player().ore,"seal":player().seal,"story":player().story[0],"task":q.get("onboard",{}).get("task",""),"prompt":t.prompt(),"notice":t.gear_notice,"route":v(q.p) if q.get("p") is Vector3 else []})
func current_enemy()->Dictionary:
 var p=player()
 var step:Vector2i=Story.Regional.next_objective(p.story[0],Story.Lore.REGIONS[0].count)
 if step.x!=1:return {}
 for e in world.zones[0].foes.values():
  if e.get("chapter",-1)==0 and e.get("site",-1)==step.y and e.hp>0:return e
 return {}
func fight(e:Dictionary):
 var p=player();var d:Vector3=e.p-p.p
 t.yaw=atan2(-d.x,-d.z)
 if t.target_id!=e.id and d.length()<9:
  tap(KEY_TAB)
 var cast:Dictionary=e.get("cast",{})
 if not cast.is_empty() and e.wind<=.45 and Combat.contains(cast,p.p):
  if p.dodge<=0. and e.sequence!=duel_seq:
   walking(KEY_S);tap(KEY_SHIFT);walking(0);t.send_move(Vector2.ZERO);duel_seq=e.sequence
   return
  walking(KEY_S);t.send_move(t.player_move());return
 if d.length()>2.6:go(e.p)
 else:stop()
 if p.hp<p.max_hp-25. and p.heal<=0. and p.supplies[2]>0:
  tap(KEY_5);return
 if p.hp<p.max_hp-12. and p.heal<=0. and d.length()<6. and world.tick>last_heal+10:
  tap(KEY_3);last_heal=world.tick;return
 if t.target_id==e.id and d.length()<3.8 and world.tick>=last_attack:
  var code=KEY_2 if p.power<=0. else KEY_1 if p.basic<=0. else 0
  if code:tap(code);last_attack=world.tick+3
func record(label:String):
 var p=player();var q=t.route()
 var row={"label":label,"tick":world.tick,"p":v(p.p),"hp":p.hp,"story":p.story[0],"aether":p.aether,"relics":p.relics,"equipped":p.relic,"commissions":p.commissions,"action_id":p.action_id,"actions":t.action_seq,"route":t.current_route(),"goal":v(q.p) if q.get("p") is Vector3 else [],"onboard":q.get("onboard",{}),"note":t.prompt(),"journal":t.journal_open,"armory":t.armory_open,"notice":t.gear_notice,"directions":t.quest_direction_hints(),"tx_count":txs.size()}
 receipt_rows.append(row);evt(label,row)

func owned_state()->Array:
 var p=player()
 return [t.action_seq,txs.size(),p.action_id,p.p,p.story.duplicate(),p.aether,p.relic,p.relics,p.commissions,p.supplies.duplicate()]
var cam_samples=[]
var cam_hits=[]
var cam_probes=[]
var cam_inspected=0
var cam_scope_count=0
var cam_open_count=0
var cam_meshes={}
var cam_nodes=[]
var cam_town:Node3D
var cam_resources={}
var cam_mode="walk"
var cam_hit_count=0
var cam_min_arm=INF
var cam_max_elapsed=0
var cam_brute=[]
var cam_timing=[]
var cam_open_examples=[]
var cam_full=[]
var cam_terrain_min=INF
var cam_open_full=[]
var cam_radii={}
var cam_radius_ids={}
var cam_render_time=[]
var cam_clip_hits=0
var cam_body_hits=[0,0,0]
var cam_last_render_usec=0
var cam_last_render_dt=0.
var cam_cache_peak=[0,0]
var cam_min_desired=INF
var cam_restore=[]

func camera_streams()->Array:
 if not is_instance_valid(t.coast_root):return []
 var town=t.coast_root.get_node_or_null("Town0")
 if not is_instance_valid(town):return []
 if town!=cam_town:
  cam_town=town;cam_nodes=[]
  for n in town.find_children("*","Node3D",true,false):
   if n.has_method("stream_at") and n.has_method("change_model"):cam_nodes.append(n)
 return cam_nodes
func camera_prepare():
 var local=t.player_art.get(1)
 if not is_instance_valid(local):return
 if Vector2(local.position.x-188,local.position.z-54).length()>80:return
 for n in camera_streams():
  n.stream_at(g.cam.global_position)
func actual_camera_hit(focus:Vector3,eye:Vector3,brute:=true)->Dictionary:
 var hit={}
 var best=focus.distance_to(eye)
 for n in camera_streams():
  if not is_instance_valid(n.model) or n.global_position.distance_to(focus)>38:continue
  var model:Node3D=n.model
  var asset:String=model.get_meta("review_asset")
  var mid=model.get_instance_id()
  if not cam_meshes.has(mid):cam_meshes[mid]=model.find_children("*","MeshInstance3D",true,false)
  if not cam_radius_ids.has(mid):
   cam_radius_ids[mid]=true
   var radius=0.
   for m in cam_meshes[mid]:
    if not is_instance_valid(m) or m.mesh==null:continue
    var box:AABB=m.get_aabb()
    for k in range(8):
     var w:Vector3=m.global_transform*box.get_endpoint(k)
     radius=maxf(radius,Vector2(w.x-n.global_position.x,w.z-n.global_position.z).length())
   cam_radii[asset]=maxf(cam_radii.get(asset,0.),radius)
  for m in cam_meshes[mid]:
   if not is_instance_valid(m) or m.mesh==null or not m.visible:continue
   var inv:Transform3D=m.global_transform.affine_inverse()
   var a:Vector3=inv*focus
   var b:Vector3=inv*eye
   if m.get_aabb().intersects_segment(a,b)==null:continue
   var id=m.mesh.get_instance_id()
   if not cam_resources.has(id):cam_resources[id]=m.mesh.generate_triangle_mesh()
   var mesh:TriangleMesh=cam_resources[id]
   if not is_instance_valid(mesh):continue
   var contact:Dictionary=mesh.intersect_segment(a,b)
   if contact.is_empty():continue
   var p:Vector3=m.global_transform*contact.position
   var d=focus.distance_to(p)
   if d<best:
    best=d;hit={"asset":asset,"anchor":v(n.global_position),"component":str(m.name),"distance":d,"point":v(p),"local_point":v(contact.position),"mesh_id":id}
    # Independent brute-triangle cross-check on first eight nearest contacts.
    if brute and cam_brute.size()<8:
     var faces=m.mesh.get_faces();var exact=INF
     for i in range(0,faces.size(),3):
      var x=Geometry3D.segment_intersects_triangle(a,b,faces[i],faces[i+1],faces[i+2])
      if x is Vector3:exact=minf(exact,focus.distance_to(m.global_transform*x))
     cam_brute.append({"asset":asset,"component":str(m.name),"faces":faces.size()/3,"bvh":d,"brute":exact,"match":absf(exact-d)<.001})
 return hit
func audit_camera():
 var hero=t.player_art.get(1)
 if not is_instance_valid(hero):return
 cam_inspected+=1
 var pos:Vector3=hero.position
 var focus:Vector3=pos+Vector3(0,1.5,-.5-t.first_fight_shoulder*.16).rotated(Vector3.UP,t.yaw)
 var eye:Vector3=g.cam.global_position
 var arm:float=focus.distance_to(eye)
 cam_render_time.append(cam_last_render_usec)
 if t.has_method("tide_camera_arm"):
  cam_cache_peak[0]=maxi(cam_cache_peak[0],t.tide_camera_models.size())
  cam_cache_peak[1]=maxi(cam_cache_peak[1],t.tide_camera_triangles.size())
 if not t.zone_outpost or Vector2(pos.x-188,pos.z-54).length()>65:
  cam_open_count+=1
  cam_open_full.append([cam_inspected,world.tick,v(pos),v(eye),v(focus),arm])
  if cam_open_examples.size()<12:cam_open_examples.append({"tick":world.tick,"hero":v(pos),"eye":v(eye),"focus":v(focus),"arm":arm})
  return
 cam_scope_count+=1
 cam_min_arm=minf(cam_min_arm,arm)
 var start=Time.get_ticks_usec()
 var hit=actual_camera_hit(focus,eye)
 var elapsed=Time.get_ticks_usec()-start
 cam_max_elapsed=maxi(cam_max_elapsed,elapsed);cam_timing.append(elapsed)
 var desired:=t.orbit_limit(pos+Vector3(1.+t.first_fight_shoulder,t.pitch,t.distance).rotated(Vector3.UP,t.yaw),Wayfinder.extent(Wayfinder.zone(t.frame.phase)))
 var h=Vector2(desired.x-pos.x,desired.z-pos.z).length()
 if h<t.distance:desired.y=pos.y+maxf(3.,t.pitch*h/t.distance)
 var want=actual_camera_hit(focus,desired,false)
 if not want.is_empty():cam_min_desired=minf(cam_min_desired,want.distance)
 var corners=[]
 var view:=g.cam.get_viewport().get_visible_rect().size
 for uv in [Vector2(0,0),Vector2(1,0),Vector2(0,1),Vector2(1,1)]:
  var corner:=g.cam.project_position(view*uv,g.cam.near)
  var corner_hit:=actual_camera_hit(focus,corner,false)
  corners.append(not corner_hit.is_empty())
 if corners.has(true):cam_clip_hits+=1
 var body=[]
 for height in [1.65,.93,.22]:
  var body_hit=actual_camera_hit(pos+Vector3.UP*height,eye,false)
  body.append(not body_hit.is_empty())
 for i in range(3):
  if body[i]:cam_body_hits[i]+=1
 var terrain_gap:float=eye.y-t.realm_height(eye)
 cam_terrain_min=minf(cam_terrain_min,terrain_gap)
 cam_full.append([cam_inspected,world.tick,cam_mode,v(pos),v(eye),v(focus),t.yaw,t.pitch,t.distance,arm,hit.get("distance",-1),want.get("distance",-1),corners,body,terrain_gap,cam_last_render_dt,cam_last_render_usec,eye.distance_to(desired)])
 var row={"mode":cam_mode,"tick":world.tick,"hero":v(pos),"eye":v(eye),"focus":v(focus),"arm":arm,"yaw":t.yaw,"pitch":t.pitch,"distance":t.distance,"phase":world.tick%4,"hit":hit}
 # trace every 4th probe tick and every 20 authoritative ticks; all obstructions counted
 if cam_mode=="walk" and world.tick%20==0 or cam_mode!="walk" and cam_scope_count%4==0:cam_samples.append(row)
 if not hit.is_empty():
  cam_hit_count+=1
  cam_hits.append(row)
  if cam_hits.size()<=8:print("CAMERA HIT ",JSON.stringify(row))
func draw_camera(dt:float):
 camera_prepare()
 var start=Time.get_ticks_usec()
 t.render(dt)
 cam_last_render_usec=Time.get_ticks_usec()-start
 cam_last_render_dt=dt
 # sample same resident models that render() saw; no extra stream mutation here.
 audit_camera()
func mouse(code:int,pressed:bool):
 var e=InputEventMouseButton.new();e.button_index=code;e.pressed=pressed;e.position=Vector2(512,288);t.input_event(e)
func scroll_to(d:float):
 for i in range(15):
  if t.distance<d-.01:mouse(MOUSE_BUTTON_WHEEL_DOWN,true)
  elif t.distance>d+.01:mouse(MOUSE_BUTTON_WHEEL_UP,true)
  else:break
 need(absf(t.distance-d)<.01,"actual wheel zoom applied")
func mouse_motion(dx:float,dy:float):
 var e=InputEventMouseMotion.new();e.screen_relative=Vector2(dx,dy);e.relative=e.screen_relative;t.input_event(e)
func orbit_probe(label:String):
 if not t.zone_outpost or not is_instance_valid(t.player_art.get(1)):return
 stop()
 var p0=owned_state()
 var original_yaw=t.yaw;var original_pitch=t.pitch;var original_distance=t.distance
 var before=cam_hit_count
 var count=cam_scope_count
 cam_mode=label
 # Supported wheel and actual right-drag mouse input, stationary at contact
 # reached by the ordinary W/E route. 120 steps of 3 degrees, each .05s.
 for config in [[10.,original_pitch],[15.,3.],[5.,3.],[15.,11.],[5.,11.]]:
  scroll_to(config[0])
  mouse(MOUSE_BUTTON_RIGHT,true)
  mouse_motion(0.,(config[1]-t.pitch)/(.035 if not g.invert_vertical else -.035))
  for k in range(10):draw_camera(.05)
  for i in range(120):
   mouse_motion((-TAU/120.)/(-.009 if not g.invert_horizontal else .009),0.)
   draw_camera(.05)
  mouse(MOUSE_BUTTON_RIGHT,false)
  for k in range(10):draw_camera(.05)
 scroll_to(original_distance)
 mouse(MOUSE_BUTTON_RIGHT,true)
 mouse_motion(wrapf(original_yaw-t.yaw,-PI,PI)/(-.009 if not g.invert_horizontal else .009),(original_pitch-t.pitch)/(.035 if not g.invert_vertical else -.035))
 mouse(MOUSE_BUTTON_RIGHT,false)
 for k in range(30):draw_camera(.05)
 var hero:Node3D=t.player_art[1]
 var focus:Vector3=hero.position+Vector3(0,1.5,-.5-t.first_fight_shoulder*.16).rotated(Vector3.UP,t.yaw)
 var desired:=t.orbit_limit(hero.position+Vector3(1.+t.first_fight_shoulder,t.pitch,t.distance).rotated(Vector3.UP,t.yaw),Wayfinder.extent(Wayfinder.zone(t.frame.phase)))
 cam_restore.append({"label":label,"actual":v(g.cam.position),"desired":v(desired),"desired_hit":actual_camera_hit(focus,desired,false),"actual_hit":actual_camera_hit(focus,g.cam.position,false),"deviation":g.cam.position.distance_to(desired)})
 need(owned_state()==p0,"camera orbit no authority or durable mutation")
 need(t.drag==0 and absf(wrapf(t.yaw-original_yaw,-PI,PI))<.001 and absf(t.pitch-original_pitch)<.001 and t.distance==original_distance,"camera restores original input settings")
 cam_probes.append({"label":label,"p":v(player().p),"world_tick":world.tick,"samples":cam_scope_count-count,"hits":cam_hit_count-before,"authority_same":owned_state()==p0})
 print("ORBIT PROBE ",JSON.stringify(cam_probes.back()))
 cam_mode="walk"

func run():
 if OS.get_cmdline_user_args()!=PackedStringArray(["--isolated-local-qa"]) or not OS.get_environment("XDG_DATA_HOME").contains("recovery70"):quit(3);return
 need(Store.atomic_json(PATH,{"version":17,"profiles":{}}) and ledger.open(PATH),"fresh isolated v17")
 var h=ledger.create("R12 Camera QA",0,0);hashes[1]=h.hash
 need(world.add_player(1,"R12 Camera QA",0,0),"fresh hero")
 need(world.personal[1].open("user://r70-survey.json"),"isolated survey")
 world.apply_profile(player(),h.profile);player().regional_quests=true;player().charm_view=true;world.realm_transact=tx
 g=FixtureGame.new();root.add_child(g);t=FixtureRuntime.new(g);g.trial=t;g.add_child(t)
 t.sim=world;t.wants_realm=true;t.realm_build=3257;t.hosting=true;t.running=true;t.joined=true;t.enter_world();t.hud.size=Vector2(1024,576)
 tick(true)
 record("arrival")
 var p=player()
 var last_story=p.story[0]
 var prev_comm=p.commissions
 var last_stage_tick=world.tick
 var next_relic=false
 var last_e=-100
 var stuck_ticks=0
 var prev_pos=p.p
 var saw_forge=false
 while world.tick<8500 and p.hp>0:
  var q=t.route();var task:String=q.get("onboard",{}).get("task","")
  if q.get("first_stage",-1)==1 and p.aether>=2:
   var forge=Wayfinder.forge_route(t.frame,p.p)
   var expected:String="Forge your first relic" if p.p.distance_to(forge.p)<=S.USE_REACH else forge.line
   need(task==expected and q.onboard.progress=="Aether %d • 2 to forge"%p.aether,"actual forge identity & balance")
   need(not t.quest_direction_hints(),"starter directions remain off")
   var font=t.hud.font
   need(font.get_string_size(task,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x<=306.,"forge task width")
   need(font.get_string_size(q.onboard.progress,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x<=306.,"forge progress width")
   if not saw_forge:
    saw_forge=true
  if task!=last_stage:
   last_stage=task;last_stage_tick=world.tick;record("objective "+task)
  if p.story[0]!=last_story:
   last_story=p.story[0];record("earned story receipt")
  if p.commissions!=prev_comm:
   prev_comm=p.commissions;record("earned commission receipt")
   stop();tap(KEY_J);need(t.journal_open and t.adventure_log_page,"J exclusively Journal");var seq=t.action_seq;tap(KEY_E);need(t.action_seq==seq,"E guarded inside J");tap(KEY_J);record("J closes, tracking retained")
  if p.relics>0 and p.story[0]&Story.CLAIM:
   next_relic=true;record("earned relic and next destination");break
  if t.journal_open and t.story_page:
   stop()
   if t.regional_reward_site()==0:
    record("actual reward page E");tap(KEY_3);tap(KEY_ENTER);tick(true)
    record("claim confirm receipt")
   else:tap(KEY_ESCAPE)
   if t.journal_open:tap(KEY_ESCAPE)
   continue
  if t.armory_open:
   stop();record("actual armory opened E");tap(KEY_1);tick(true);record("forge relic receipt");tap(KEY_ESCAPE);continue
  var e=current_enemy()
  if q.get("hostile",false) and not e.is_empty() and p.p.distance_to(e.p)<15:
   fight(e);tick(true);continue
  var contact=t.story_contact(t.prompt())
  if not contact.is_empty() and p.hub_cd<=0. and world.tick-last_e>5:
   stop()
   var op:String=contact.get("op","")
   if op=="story_0_1024" or op=="story_0_1":orbit_probe(op)
   last_e=world.tick;tap(KEY_E);tick(true);record("E contact "+op);continue
  if not q.get("p") is Vector3:
   stop();tick();continue
  var dest:Vector3=q.p
  if p.p.distance_to(dest)>(1.0 if q.get("detour",false) else 2.0):
   go(dest);tick()
  else:
   stop()
   if not q.get("detour",false) and not q.get("trail",false) and p.hub_cd<=0. and world.tick-last_e>5:
    last_e=world.tick;tap(KEY_E);tick(true);record("E at "+task)
   else:tick()
  if p.p.distance_to(prev_pos)<.002:stuck_ticks+=1
  else:stuck_ticks=0
  prev_pos=p.p
  if world.tick-last_stage_tick>1800 or stuck_ticks>160:
   record("stalled phase");break
 stop()
 for i in range(10):tick(true)
 var durable=[p.story.duplicate(),p.commissions,p.aether,p.relics,p.relic,p.max_hp,p.supplies.duplicate()]
 var cold=Store.new();need(cold.open(PATH) and cold.profiles==ledger.profiles,"cold v17 ledger equality")
 var before_tx=txs.size();var entry=cold.resume(h.key)
 need(not entry.is_empty() and entry.profile==ledger.profiles[h.hash],"actual cold key resume")
 t.leave("",true);await process_frame;await process_frame
 if not entry.is_empty():
  ledger=cold;world=W.new();world.add_player(1,"R12 Camera QA",0,0);world.personal[1].open("user://r70-survey.json")
  world.apply_profile(player(),entry.profile);player().regional_quests=true;player().charm_view=true;world.realm_transact=tx
  t.sim=world;t.wants_realm=true;t.realm_build=3257;t.hosting=true;t.running=true;t.joined=true;t.enter_world();t.hud.size=Vector2(1024,576);tick(true)
  var now=player();need([now.story.duplicate(),now.commissions,now.aether,now.relics,now.relic,now.max_hp,now.supplies.duplicate()]==durable,"cold resumed progress")
  need(txs.size()==before_tx,"no duplicate reward on resume")
  record("cold resume")
 var report={"scope":"isolated source fixture, causal local keys/authority protocol, no normal-speed or native Windows proof","next_relic":next_relic,"rows":receipt_rows,"ticks":world.tick,"travel_m":traveled,"tx":txs,"durable":durable,"fails":fails,"camera":{"inspected":cam_inspected,"scope":cam_scope_count,"open":cam_open_count,"hits":cam_hit_count,"min_arm":cam_min_arm,"max_audit_usec":cam_max_elapsed,"probes":cam_probes,"examples":cam_samples,"obstructions":cam_hits,"brute_checks":cam_brute,"timing_usec":cam_timing,"open_examples":cam_open_examples,"resources":cam_resources.size(),"full":cam_full,"full_schema":["sample","tick","mode","hero","eye","focus","yaw","pitch","distance","arm","hit_m","desired_hit_m","near_corners_blocked","body_head_center_foot_blocked","ground_clearance_m","render_dt","headless_render_usec","desired_eye_deviation_m"],"open_full":cam_open_full,"view":[g.cam.get_viewport().get_visible_rect().size.x,g.cam.get_viewport().get_visible_rect().size.y],"near":g.cam.near,"fov":g.cam.fov,"radii_by_actual_asset":cam_radii,"terrain_min":cam_terrain_min,"clip_hits":cam_clip_hits,"body_hits":cam_body_hits,"cache_peak":cam_cache_peak,"restore":cam_restore,"min_desired_hit":cam_min_desired,"render_time_usec":cam_render_time}}
 var f=FileAccess.open(out+"/report.json",FileAccess.WRITE);f.store_string(JSON.stringify(report,"  "));f.close()
 print("R12 JOURNEY ",JSON.stringify({"durable":durable,"relic":next_relic,"fails":fails,"events":receipt_rows.size(),"travel_m":traveled}))
 t.running=false;quit(0 if fails.is_empty() else 6)
