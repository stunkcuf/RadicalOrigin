extends SceneTree
const Intake=preload("res://renn_workspace_import.gd")
const Binding=preload("res://renn_workspace_binding.gd")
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
const PATH="user://r88-journey-v17.json"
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
var test_view=Vector2i(1920,1080) if OS.get_environment("QA_WIDE")=="1" else Vector2i(1024,576)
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

var probe_done=false
var probing=false
var combat_rows=[]
var combat_probe=[]
var draw_frames=[]
var last_report_packet=PackedInt32Array()
var duplicate_checks=[]
var action_seam=[]
var hit_label_ids=[]
var recovered_receipt={}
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
 if mode=="failed-write" and op=="craft" and not failed_once:
  failed_once=true;txs.append({"tick":world.tick,"id":id,"op":op,"ok":false});return {}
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
 if mode=="gap" and not gap_checked and int(d.players[1].seal)==1:
  gap_checked=true;event_packet=d.duplicate(true)
  return # deliberately drop actual craft snapshot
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

var mount_on=OS.get_environment("QA_MOUNT")=="1"
var role_on=OS.get_environment("QA_ROLE")=="1"
var mode=OS.get_environment("QA_MODE")
var role_rows=[]
var failed_once=false
var event_packet={}
var scenario_done=false
var remote_checked=false
var gap_checked=false
var candidate_on=OS.get_environment("QA_CANDIDATE")=="1"
var intake:RefCounted
var binder:RefCounted
var original_meshes=[]
var stock_rays=[]
var new_rays=[]
var camera_rows=[]
var route_rows=[]
var imported_pins=[]
var scope_rows=[]
var bad_new=0
var current_artisan:Node3D
var contract:PackedByteArray
var original_flags=[]
var enter_receipt=[]
func bind_world():
 var cover:Node3D=t.outpost_art.covers[1]
 var nodes=cover.get_children()
 original_meshes=[]
 stock_rays=[];new_rays=[]
 for n in nodes:
  original_meshes.append(n.mesh)
  stock_rays.append(n.mesh.generate_triangle_mesh())
 for i in 9:
  new_rays.append(null if i in [0,2] else intake.meshes[0].generate_triangle_mesh() if i==4 else intake.meshes[1].generate_triangle_mesh() if i==5 else stock_rays[i])
 current_artisan=t.outpost_art.artisan
 binder=Binding.new()
 if candidate_on:
  need(binder.apply_isolated(t.outpost_art,contract,intake.meshes,imported_pins),"bind actual exact imported source at scene entry "+binder.failure)
  if not binder.active:return false
  need(nodes[0].mesh==null and nodes[2].mesh==null and Binding.native_payload_hash(nodes[4].mesh)==imported_pins[0] and Binding.native_payload_hash(nodes[5].mesh)==imported_pins[1],"native actual bound mesh payload and removal")
  for i in [1,3,6,7,8]:need(nodes[i].mesh==original_meshes[i],"protected retained meshes")
 return true
func restore_world():
 if not candidate_on:return
 need(binder.rollback(),"explicit restore after route "+binder.failure)
 var nodes=t.outpost_art.covers[1].get_children()
 for i in 9:need(nodes[i].mesh==original_meshes[i],"exact original slot pointer restored "+str(i))
func hit_cover(rays:Array,nodes:Array,eye:Vector3,point:Vector3)->bool:
 for i in 9:
  if rays[i]==null:continue
  var inv:Transform3D=nodes[i].global_transform.affine_inverse()
  var hit:Dictionary=rays[i].intersect_segment(inv*eye,inv*point)
  if not hit.is_empty() and eye.distance_to(nodes[i].global_transform*hit.position)<eye.distance_to(point)-.015:return true
 return false
func moving_body():
 if not t.zone_outpost or not is_instance_valid(current_artisan):return
 if world.tick<100 or world.tick>210:return
 var cover:Node3D=t.outpost_art.covers[1]
 var nodes=cover.get_children()
 var rig=current_artisan.get_node("Rig")
 var eye:Vector3=g.cam.global_position
 var hero=t.player_art.get(1)
 if not is_instance_valid(hero):return
 var focus:Vector3=hero.position+Vector3(0,1.5,-.5-t.first_fight_shoulder*.16).rotated(Vector3.UP,t.yaw)
 var by={}
 for name in ["Head","Torso","ArmL","ArmR"]:
  var m=rig.get_node_or_null(name+"/AuthoredMesh" if name.begins_with("Arm") else name)
  if not m is MeshInstance3D or m.mesh==null:
   need(false,"actual Renn native body mesh "+name);continue
  var faces=m.mesh.get_faces()
  if faces.size()<3:continue
  # Fixed deterministic triangle-centroid samples on the ACTUAL animated
  # articulated mesh in the native scene, 32 per selected body part.
  var count=int(faces.size()/3)
  var in_view=0;var old_block=0;var new_block=0;var added=0
  for j in 32:
   var idx=mini(count-1,int((float(j)+.5)*count/32.))*3
   var pt:Vector3=m.global_transform*((faces[idx]+faces[idx+1]+faces[idx+2])/3.)
   if not g.cam.is_position_in_frustum(pt):continue
   in_view+=1
   var old=cover.visible and hit_cover(stock_rays,nodes,eye,pt)
   var new=cover.visible and hit_cover(new_rays,nodes,eye,pt)
   old_block+=int(old);new_block+=int(new)
   added+=int(new and not old)
  by[name]={"in_view":in_view,"stock_shelter_blocked":old_block,"r1_shelter_blocked":new_block,"newly_blocked":added}
  bad_new+=added
 camera_rows.append({"tick":world.tick,"eye":v(eye),"focus":v(focus),"fov":g.cam.fov,"viewport":v(Vector3(g.cam.get_viewport().get_visible_rect().size.x,g.cam.get_viewport().get_visible_rect().size.y,0)),"cover_visible":cover.visible,"player":v(player().p),"actual_artisan_rig_y":rig.position.y,"body":by})
func state_row()->Dictionary:
 var p=player()
 return {"tick":world.tick,"p":v(p.p),"hp":p.hp,"story":p.story[0],"aether":p.aether,"relics":p.relics,"equipped":p.relic,"commissions":p.commissions,"ore":p.ore,"seal":p.seal,"action_id":p.action_id,"route":t.current_route(),"prompt":t.prompt(),"task":t.route().get("onboard",{}).get("task",""),"tx_count":txs.size()}
func tick(draw:=false):
 var pos:Vector3=player().p
 if mode=="remote" and world.tick==20:
  need(world.action(2,1,5),"actual remote craft action accepted")
 world.step();sync()
 var packets:Array=player().get("combat_receipts",[]).duplicate(true)
 player().combat_receipts=[]
 for packet in packets:
  t.hosting=false;t.receive_map(packet);t.hosting=true
 traveled+=pos.distance_to(player().p)
 g.clock+=.05
 if true:
  t.hosting=false
  t.render(.05)
  t.hosting=true
  var driver=t.renn_role_receipt
  if mount_on:t.renn_connected_role_probe.sample(t)
  if mode=="remote" and not remote_checked and world.players[2].seal==1:
   remote_checked=true;need(driver.starts==0 and driver.phase=="watch","actual remote accepted craft never acknowledges local hero")
  if role_on and driver.phase=="ack" and event_packet.is_empty():
   event_packet=latest.duplicate(true)
   receive(event_packet) # exact replay through actual early tick guard
   need(driver.starts==1 and driver.phase=="ack","same accepted frame cannot retrigger")
  if role_on and driver.phase=="ack" and driver.elapsed>=2.2 and mode=="stale" and not scenario_done:
   scenario_done=true;t.last_snapshot_age=.21;t.hosting=false;t.render(.05);t.hosting=true
   need(driver.phase=="watch" and driver.cancellations==1,"stale presentation retired")
   receive(event_packet)
   need(driver.starts==1 and driver.phase=="watch","stale exact replay cannot revive")
  var rr=[world.tick,driver.phase,driver.starts,driver.completions,driver.cancellations,driver.reason,driver.accepted_tick,driver.serial]
  if role_rows.is_empty() or rr.slice(1)!=role_rows[-1].slice(1):role_rows.append(rr)
  moving_body()
  if world.tick%4==0:route_rows.append(state_row())
func record(label:String):
 var row=state_row();row["label"]=label
 receipt_rows.append(row)
 print("ROUTE ",JSON.stringify(row))
func run():
 if OS.get_cmdline_user_args()!=PackedStringArray(["--isolated-local-qa"]) or not OS.get_environment("XDG_DATA_HOME").contains("/r95/qa/"):quit(3);return
 intake=Intake.new()
 if not intake.read_exact(OS.get_environment("QA_GLB")):printerr("import ",intake.failure);quit(9);return
 imported_pins=intake.pins
 need(imported_pins==["2d8f71a3d32eff966ae543511a75f9c70bf75ba2e90884ec9da69302eab58c2a","ef2a4eb927cf15cc0a34779647b00d8bf42bad20632add6fd59494e297caede2"],"exact independently observed native pair pins")
 contract=FileAccess.get_file_as_bytes(OS.get_environment("QA_CONTRACT"))
 need(Store.atomic_json(PATH,{"version":17,"profiles":{}}) and ledger.open(PATH),"fresh isolated v17")
 var h=ledger.create("Renn Workspace QA",0,0);hashes[1]=h.hash
 need(world.add_player(1,"Renn Workspace QA",0,0),"fresh hero")
 need(world.personal[1].open("user://r88-survey.json"),"isolated survey")
 world.apply_profile(player(),h.profile);player().regional_quests=true;player().charm_view=true;world.realm_transact=tx
 if mode=="remote":
  var other=ledger.create("Renn Remote QA",0,0);hashes[2]=other.hash
  for op in ["accept","harvest","harvest","harvest"]:need(not ledger.transact(other.hash,op).is_empty(),"remote isolated profile seed "+op)
  need(world.add_player(2,"Renn Remote QA",0,0),"remote actor")
  world.apply_profile(world.players[2],ledger.profiles[other.hash]);world.players[2].p=S.WORKSHOP
  need(world.personal[2].open("user://r92-remote-survey.json"),"remote survey")
 get_tree().root.content_scale_size=test_view
 get_tree().root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
 get_tree().root.size=test_view
 g=FixtureGame.new();root.add_child(g);t=FixtureRuntime.new(g);g.trial=t;g.add_child(t)
 t.sim=world;t.wants_realm=true;t.realm_build=3257;t.hosting=true;t.running=true;t.joined=true;t.enter_world();t.hud.size=Vector2(test_view);t.renn_role_receipt.enabled=role_on
 if mount_on:need(t.renn_connected_role_probe.arm_isolated(OS.get_environment("QA_ROLE_GLB")),"explicit isolated exact role arm")
 if not bind_world():quit(10);return
 tick(true);record("arrival")
 var p=player()
 var last_story=p.story[0]
 var prev_comm=p.commissions
 var last_stage_tick=world.tick
 var next_relic=false
 var last_e=-100
 var stuck_ticks=0
 var prev_pos=p.p
 while world.tick<700 and p.hp>0:
  if mode=="failed-write" and failed_once:
   record("rejected write: no receipt; preserve three unspent ore");break
  if mode=="leave-active" and t.renn_role_receipt.phase=="ack" and t.renn_role_receipt.elapsed>=2.2:
   record("leave while acknowledgment pending recovery");break
  if p.commissions>0 and world.tick>300:next_relic=true;record("first commission complete and acknowledgment window elapsed");break
  var q=t.route();var task:String=q.get("onboard",{}).get("task","")
  if task!=last_stage:last_stage=task;last_stage_tick=world.tick;record("objective "+task)
  if p.story[0]!=last_story:last_story=p.story[0];record("earned story receipt")
  if p.commissions!=prev_comm:
   prev_comm=p.commissions;record("earned commission receipt")
   stop();tap(KEY_J);need(t.journal_open and t.adventure_log_page,"J exclusively Journal");var seq=t.action_seq;tap(KEY_E);need(t.action_seq==seq,"E guarded inside J");tap(KEY_J);record("J closes")
  if p.relics>0 and p.story[0]&Story.CLAIM:next_relic=true;record("earned relic and next destination");break
  if t.journal_open and t.story_page:
   stop()
   if t.regional_reward_site()==0:
    record("actual reward page E");tap(KEY_3);tap(KEY_ENTER);tick(true);record("claim confirm receipt")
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
   stop();last_e=world.tick;tap(KEY_E);tick(true);record("E contact "+str(contact.get("op","")));continue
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
  if world.tick-last_stage_tick>1800 or stuck_ticks>160:record("stalled phase");break
 stop()
 for i in 10:tick(true)
 var expected_start=int(role_on and mode not in ["gap","failed-write"])
 if mode=="failed-write":need(failed_once and p.ore==3 and p.seal==0 and p.commissions==0,"rejected craft preserves ingredients, no grant")
 elif mode=="leave-active":need(p.ore==0 and p.seal==1 and p.commissions==0,"leave after committed craft before delivery")
 else:need(next_relic,"complete first commission and return")
 if mode=="remote":need(remote_checked and world.players[2].seal==1,"remote craft transaction occurred")
 if mode=="gap":need(gap_checked and p.commissions==1,"gap case durable craft and delivery, no gesture")
 var driver=t.renn_role_receipt
 need(driver.starts==expected_start,"exactly one local accepted craft event when eligible")
 need(driver.completions==int(expected_start==1 and mode not in ["stale","leave-active"]),"completion only in uninterrupted mode")
 need(driver.cancellations==int(role_on and mode=="stale"),"stale cancellation only")
 need(bad_new==0,"no new sampled shelter occlusion")
 var durable=[p.story.duplicate(),p.commissions,p.aether,p.relics,p.relic,p.max_hp,p.supplies.duplicate(),p.ore,p.seal]
 var cold=Store.new();need(cold.open(PATH) and cold.profiles==ledger.profiles,"cold v17 ledger equality")
 var before_tx=txs.size();var entry=cold.resume(h.key)
 need(not entry.is_empty() and entry.profile==ledger.profiles[h.hash],"actual cold key resume")
 var route_ticks=world.tick
 if mount_on:need(t.renn_connected_role_probe.failure.is_empty(),"presentation fail closed: "+t.renn_connected_role_probe.failure)
 restore_world()
 t.leave("",true);await process_frame;await process_frame
 if mode=="leave-active":need(t.renn_role_receipt.phase=="watch" and t.renn_role_receipt.cancellations==1,"actual active leave retires actor session")
 if not entry.is_empty():
  ledger=cold;world=W.new();world.add_player(1,"Renn Workspace QA",0,0);world.personal[1].open("user://r88-survey.json")
  world.apply_profile(player(),entry.profile);player().regional_quests=true;player().charm_view=true;world.realm_transact=tx
  t.sim=world;t.wants_realm=true;t.realm_build=3257;t.hosting=true;t.running=true;t.joined=true;t.enter_world();t.hud.size=Vector2(test_view)
  if not bind_world():quit(10);return
  tick(true)
  var now=player();need([now.story.duplicate(),now.commissions,now.aether,now.relics,now.relic,now.max_hp,now.supplies.duplicate(),now.ore,now.seal]==durable,"cold resumed progress")
  need(txs.size()==before_tx,"no duplicate reward on resume");need(t.renn_role_receipt.phase=="watch" and t.renn_role_receipt.starts==expected_start,"cold resume no replay");record("cold resume");restore_world()
  t.renn_connected_role_probe.rollback(t,"fixture final cleanup")
 var report={"scope":"actual headless native frozen3257 + R13 isolated route, deterministic local input and authority protocol, 50ms scripted ticks, not playback/performance/human/physical Windows/WAN","candidate":candidate_on,"role_on":role_on,"mount_on":mount_on,"presentation_events":t.renn_connected_role_probe.events,"presentation_rows":t.renn_connected_role_probe.rows,"presentation_failure":t.renn_connected_role_probe.failure,"mode":mode,"role_rows":role_rows,"pins":imported_pins,"first_commission_return":next_relic,"rows":receipt_rows,"route_rows":route_rows,"route_ticks":route_ticks,"travel_m":traveled,"tx":txs,"durable":durable,"fails":fails,"camera_rows":camera_rows,"newly_blocked_samples":bad_new}
 var f=FileAccess.open(out+"/route.json",FileAccess.WRITE);f.store_string(JSON.stringify(report));f.close()
 print("RENN ROUTE ",JSON.stringify({"candidate":candidate_on,"durable":durable,"first_commission_return":next_relic,"fails":fails,"events":receipt_rows.size(),"route_ticks":route_ticks,"travel_m":traveled,"camera_rows":camera_rows.size()}))
 t.running=false;quit(0 if fails.is_empty() else 6)
