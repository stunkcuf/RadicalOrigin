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
const PATH="user://r73-journey-v17.json"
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
func repaint():
 t.hud.queue_redraw()
 await process_frame
 await process_frame
func hit_labels()->Array:
 var result=[]
 for n in g.world.find_children("HealthChange","Label3D",true,false):
  result.append({"id":n.get_instance_id(),"text":n.text,"p":v(n.position)})
 return result
func actor_seam(mark:String,e:Dictionary):
 var n=t.player_art.get(1)
 if not is_instance_valid(n):return
 var p=player()
 action_seam.append({"mark":mark,"tick":world.tick,"people":p.people,"style":p.style,"equipment":[n.equipped.x,n.equipped.y,n.equipped.z],"bones":n.bones.get_bone_count(),"weighted_meshes":n.meshes.size(),"root":v(p.p),"display_root":v(n.position),"move":[p.move.x,p.move.y],"yaw":p.yaw,"pose_skill":n.pose.skill,"pose_duration":n.pose.duration,"pose_serial":n.pose.previous_action,"action_id":p.action_id,"foe_id":e.id,"foe_hp":e.hp,"foe_pos":v(e.p),"received_motion":n.motion_receipt.diagnostic() if n.motion_receipt!=null else {}})
func record_receipt(packet:PackedInt32Array):
 var actual=S.Report.read(packet)
 var before_notice=t.combat_notice
 var success_left=t.combat_success_until-Time.get_ticks_msec()
 t.hosting=false
 t.receive_map(packet)
 t.hosting=true
 var foe=current_enemy()
 var row={"tick":world.tick,"packet":Array(packet),"receipt":actual,"before_notice":before_notice,"notice":t.combat_notice,"presented_sequence":int(t.last_combat_report.get("sequence",-1)),"success_before_ms":success_left,"success_after_ms":t.combat_success_until-Time.get_ticks_msec(),"action_id":player().action_id,"action":player().action,"hp":player().hp,"foe_hp":foe.get("hp",-1),"distance":player().p.distance_to(foe.p) if not foe.is_empty() else -1.,"basic":player().basic,"power":player().power,"dodge":player().dodge}
 combat_rows.append(row)
 if probe_done and recovered_receipt.is_empty() and actual.result==S.Report.DAMAGE:
  recovered_receipt=row.duplicate(true)
 if probing:
  combat_probe.append(row)
  print("PROBE ",JSON.stringify(row))
func draw_log(mark:String):
 await repaint()
 var rows:Array=t.hud.qa_combat_draws.duplicate(true)
 draw_frames.append({"mark":mark,"tick":world.tick,"draws":rows,"notice":t.combat_notice,"view":[t.hud.size.x,t.hud.size.y]})
 print("HUD COMBAT ",JSON.stringify(draw_frames[-1]))
func receipt_probe(e:Dictionary):
 await repaint() # warm actual HUD before the short authority receipt burst
 probing=true
 var p=player()
 var d:Vector3=e.p-p.p
 t.yaw=atan2(-d.x,-d.z)
 walking(KEY_W);t.send_move(t.player_move())
 var starthp:float=e.hp
 var startid:int=p.action_id
 actor_seam("moving entry before Basic",e)
 tap(KEY_1);tick(true)
 need(p.action_id==startid+1 and e.hp<starthp,"first moving basic actually lands")
 actor_seam("accepted moving Basic",e)
 hit_label_ids=hit_labels()
 need(hit_label_ids.any(func(label):return label.text=="-28"),"actual damage number on accepted hit")
 # An immediate deliberate Basic while it is still in cooldown must not
 # displace the acknowledged damage readout or issue a second hit.
 tap(KEY_1);tick(true)
 # Reverse with real directional dodge. Follow with a different, available
 # weapon skill after the hero is out of range; no synthetic report.
 var direction:Vector3=e.p-p.p
 t.yaw=atan2(-direction.x,-direction.z)
 walking(KEY_S);tap(KEY_SHIFT);walking(0);t.send_move(Vector2.ZERO)
 tick(true)
 need(p.dodge>0.,"accepted backward dodge")
 need(p.p.distance_to(e.p)>S.Target.reach(0,2),"backward dodge outside signature reach")
 var pre_id:int=p.action_id
 var pre_hp:float=e.hp
 tap(KEY_2);tick(true)
 need(p.action_id==pre_id and is_equal_approx(e.hp,pre_hp),"out of range never damages or triggers action")
 actor_seam("denied Signature after backward dodge",e)
 need(combat_probe.size()==3 and combat_probe[0].receipt.result==S.Report.DAMAGE and combat_probe[1].receipt.result==S.Report.COOLDOWN and combat_probe[2].receipt.result==S.Report.RANGE,"actual ordered hit/cooldown/range packet outcomes")
 need(combat_probe[1].success_before_ms>0 and combat_probe[2].success_before_ms>0,"both actual receipts inside 660ms recent-hit window")
 need(combat_probe[1].notice==combat_probe[0].notice,"routine cooldown retry does not obscure damage")
 await draw_log("out of range Signature after hit")
 need(not draw_frames[-1].draws.is_empty(),"actual combat feedback card painted")
 # Reliable replay and stale sequence guard; replay actual hit packet.
 var before=t.combat_notice
 var seq=int(t.last_combat_report.get("sequence",-1))
 t.hosting=false
 t.receive_map(PackedInt32Array(combat_probe[0].packet))
 t.receive_map(PackedInt32Array(combat_probe[-1].packet))
 t.hosting=true
 duplicate_checks.append({"tick":world.tick,"before":before,"after":t.combat_notice,"sequence":seq,"after_sequence":int(t.last_combat_report.get("sequence",-1))})
 need(before==t.combat_notice and seq==int(t.last_combat_report.get("sequence",-1)),"same and older reliable report cannot overwrite")
 var wrong=PackedInt32Array(combat_probe[-1].packet);wrong[1]=1;wrong[2]+=100
 var invalid=PackedInt32Array([S.Report.FEATURE,0,seq+100,2,S.Report.DAMAGE,0,0,0])
 t.hosting=false;t.receive_map(wrong);t.receive_map(invalid);t.hosting=true
 need(before==t.combat_notice and seq==int(t.last_combat_report.get("sequence",-1)),"wrong-zone and malformed fixtures cannot supersede real outcome")
 probing=false;probe_done=true
 last_attack=world.tick+3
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
 var packets:Array=player().get("combat_receipts",[]).duplicate(true)
 player().combat_receipts=[]
 for packet in packets:record_receipt(packet)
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
 if not " --isolated-local-qa" in [" --isolated-local-qa"] or not OS.get_environment("XDG_DATA_HOME").contains("recovery73"):quit(3);return
 need(Store.atomic_json(PATH,{"version":17,"profiles":{}}) and ledger.open(PATH),"fresh isolated v17")
 var h=ledger.create("R13 Receipt QA",0,0);hashes[1]=h.hash
 need(world.add_player(1,"R13 Receipt QA",0,0),"fresh hero")
 need(world.personal[1].open("user://r73-survey.json"),"isolated survey")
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
   if not probe_done:
    var dd:float=p.p.distance_to(e.p)
    t.yaw=atan2(-(e.p-p.p).x,-(e.p-p.p).z)
    if t.target_id!=e.id and dd<9.:tap(KEY_TAB)
    if t.target_id==e.id and dd<=3.25 and p.basic<=0. and p.power<=0. and p.dodge<=0.:
     await receipt_probe(e)
    else:go(e.p);tick(true)
    continue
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
 need(probe_done,"real first combat probe completed")
 need(not recovered_receipt.is_empty() and recovered_receipt.receipt.skill==2 and recovered_receipt.receipt.damage==42. and recovered_receipt.distance<=S.Target.reach(0,2),"after moving closer same weapon Signature actually lands")
 var durable=[p.story.duplicate(),p.commissions,p.aether,p.relics,p.relic,p.max_hp,p.supplies.duplicate()]
 var cold=Store.new();need(cold.open(PATH) and cold.profiles==ledger.profiles,"cold v17 ledger equality")
 var before_tx=txs.size();var entry=cold.resume(h.key)
 need(not entry.is_empty() and entry.profile==ledger.profiles[h.hash],"actual cold key resume")
 t.leave("",true);await process_frame;await process_frame
 if not entry.is_empty():
  ledger=cold;world=W.new();world.add_player(1,"R13 Receipt QA",0,0);world.personal[1].open("user://r73-survey.json")
  world.apply_profile(player(),entry.profile);player().regional_quests=true;player().charm_view=true;world.realm_transact=tx
  t.sim=world;t.wants_realm=true;t.realm_build=3257;t.hosting=true;t.running=true;t.joined=true;t.enter_world();t.hud.size=Vector2(test_view);tick(true)
  var now=player();need([now.story.duplicate(),now.commissions,now.aether,now.relics,now.relic,now.max_hp,now.supplies.duplicate()]==durable,"cold resumed progress")
  need(txs.size()==before_tx,"no duplicate reward on resume")
  need(t.combat_notice.is_empty() and t.last_combat_report.is_empty(),"cold resume has no stale action feedback")
  record("cold resume")
 var report={"scope":"isolated source fixture, causal local keys/authority protocol, no normal-speed or native Windows proof","next_relic":next_relic,"rows":receipt_rows,"ticks":world.tick,"travel_m":traveled,"tx":txs,"durable":durable,"fails":fails,"probe_done":probe_done,"combat_probe":combat_probe,"combat_rows":combat_rows,"draw_frames":draw_frames,"duplicate_checks":duplicate_checks,"action_seam":action_seam,"actual_hit_labels":hit_label_ids,"recovered_receipt":recovered_receipt}
 var f=FileAccess.open(out+"/report.json",FileAccess.WRITE);f.store_string(JSON.stringify(report,"  "));f.close()
 print("R12 JOURNEY ",JSON.stringify({"durable":durable,"relic":next_relic,"fails":fails,"events":receipt_rows.size(),"travel_m":traveled}))
 t.running=false;quit(0 if fails.is_empty() else 6)
