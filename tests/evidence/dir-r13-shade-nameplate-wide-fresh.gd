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
const PATH="user://r72-journey-v17.json"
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
var label_probes=[]
var probed=false
func mouse(at:Vector2,double:=false,shift:=false):
 var e=InputEventMouseButton.new()
 e.position=at;e.button_index=MOUSE_BUTTON_LEFT;e.pressed=true;e.double_click=double;e.shift_pressed=shift
 t.input_event(e)
 e.pressed=false;t.input_event(e)
signal paint_ready
func after_draw():
 call_deferred("finish_paint")
func finish_paint():
 paint_ready.emit()
func repaint():
 t.hud.draw.connect(after_draw,CONNECT_ONE_SHOT)
 t.hud.queue_redraw()
 await paint_ready
func label_probe(e:Dictionary):
 var old_target=t.target_id
 var old_yaw=t.yaw
 var d:Vector3=e.p-player().p
 t.yaw=atan2(-d.x,-d.z)
 t.render(.2)
 t.target_id=0
 await repaint()
 var hud=t.hud
 var cam=g.cam
 var shown:Rect2=hud.field_plates_drawn.get(e.id,Rect2())
 if not shown.has_area():
  print("NO LABEL ",world.tick," distance ",d.length()," viewport ",cam.get_viewport().get_visible_rect().size," HUD ",hud.size," id ",e.id," shown ",hud.field_plates_drawn," held ",hud.field_plates_occluded)
  t.target_id=old_target;t.yaw=old_yaw
  return
 var n:Node3D=t.foe_art[e.id]
 var a=cam.unproject_position(n.global_position+Vector3.UP*.2)
 var b=cam.unproject_position(n.to_global(Vector3.UP*float(e.profile.plate)))
 var rad=clampf(a.distance_to(b)*.34,13.,72.)
 var at=Vector2.ZERO
 for p in [shown.position+Vector2(6,6),shown.position+Vector2(shown.size.x-6,6),shown.position+Vector2(6,14),shown.position+Vector2(shown.size.x-6,14)]:
  if not hud.world_click_blocked(p) and p.distance_to(Geometry2D.get_closest_point_to_segment(p,a,b))>rad+2:
   at=p;break
 if at==Vector2.ZERO:
  t.target_id=old_target;t.yaw=old_yaw;return
 var seq=t.action_seq
 var move=t.input_seq
 var data={"tick":world.tick,"id":int(e.id),"name":S.Target.name_for(t.frame.foes[e.id],t.frame.phase),"distance":d.length(),"viewport":v2(cam.get_viewport().get_visible_rect().size),"hud":v2(hud.size),"rect":r(shown),"at":v2(at),"body_radius":rad,"body_distance":at.distance_to(Geometry2D.get_closest_point_to_segment(at,a,b)),"pre_target":t.target_id,"hero":v(player().p),"foe":v(e.p)}
 var receipt=t.hud.field_plate_hit(at)
 var anchor=n.to_global(Vector3.UP*(float(t.frame.foes[e.id].profile.plate)+.22))
 data["receipt"]={"id":receipt.get("id",0),"age_ms":Time.get_ticks_msec()-int(receipt.get("time",0)),"tick_delta":int(t.frame.tick)-int(receipt.get("tick",-1)),"node":n.is_visible_in_tree(),"actor_match":n.get_instance_id()==receipt.get("actor",0),"anchor_drift":cam.unproject_position(anchor).distance_to(receipt.get("anchor",Vector2.ZERO)),"snapshot_age":t.last_snapshot_age,"valid":t.valid_field_plate(receipt),"allowed":t.combat_input_allowed(),"rect":r(receipt.get("rect",Rect2())),"view_match":receipt.get("view")==cam.get_viewport().get_visible_rect().size,"size_match":receipt.get("size")==hud.size,"phase":receipt.get("phase","")}
 mouse(at)
 data["selected"]=t.target_id
 data["action_delta"]=t.action_seq-seq
 data["move_delta"]=t.input_seq-move
 data["walk_active"]=t.click_walk.active()
 label_probes.append(data)
 print("LABEL PROBE ",JSON.stringify(data))
 t.target_id=old_target;t.yaw=old_yaw
 t.cancel_click_walk(true)
 probed=true
func v2(p:Vector2)->Array:return [p.x,p.y]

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
 if draw or world.tick%4==0:t.render(.05 if draw else .2)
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
func run():
 if not " --isolated-local-qa" in [" --isolated-local-qa"] or not OS.get_environment("XDG_DATA_HOME").contains("recovery72"):quit(3);return
 need(Store.atomic_json(PATH,{"version":17,"profiles":{}}) and ledger.open(PATH),"fresh isolated v17")
 var h=ledger.create("R12 Journey QA",0,0);hashes[1]=h.hash
 need(world.add_player(1,"R12 Journey QA",0,0),"fresh hero")
 need(world.personal[1].open("user://r72-survey.json"),"isolated survey")
 world.apply_profile(player(),h.profile);player().regional_quests=true;player().charm_view=true;world.realm_transact=tx
 get_tree().root.content_scale_size=test_view
 get_tree().root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
 get_tree().root.size=test_view
 g=FixtureGame.new();root.add_child(g);t=FixtureRuntime.new(g);g.trial=t;g.add_child(t)
 t.sim=world;t.wants_realm=true;t.realm_build=3257;t.hosting=true;t.running=true;t.joined=true;t.enter_world();t.hud.size=Vector2(test_view)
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
   if not probed and p.p.distance_to(e.p)<12 and p.p.distance_to(e.p)>4:
    await label_probe(e)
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
  ledger=cold;world=W.new();world.add_player(1,"R12 Journey QA",0,0);world.personal[1].open("user://r72-survey.json")
  world.apply_profile(player(),entry.profile);player().regional_quests=true;player().charm_view=true;world.realm_transact=tx
  t.sim=world;t.wants_realm=true;t.realm_build=3257;t.hosting=true;t.running=true;t.joined=true;t.enter_world();t.hud.size=Vector2(test_view);tick(true)
  var now=player();need([now.story.duplicate(),now.commissions,now.aether,now.relics,now.relic,now.max_hp,now.supplies.duplicate()]==durable,"cold resumed progress")
  need(txs.size()==before_tx,"no duplicate reward on resume")
  record("cold resume")
 var report={"scope":"isolated source fixture, causal local keys/authority protocol, no normal-speed or native Windows proof","next_relic":next_relic,"rows":receipt_rows,"ticks":world.tick,"travel_m":traveled,"tx":txs,"durable":durable,"fails":fails,"label_probes":label_probes}
 var f=FileAccess.open(out+"/report.json",FileAccess.WRITE);f.store_string(JSON.stringify(report,"  "));f.close()
 print("R12 JOURNEY ",JSON.stringify({"durable":durable,"relic":next_relic,"fails":fails,"events":receipt_rows.size(),"travel_m":traveled}))
 t.running=false;quit(0 if fails.is_empty() else 6)
