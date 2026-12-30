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
const PATH="user://r69-journey-v17.json"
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
var navigation=[]
var outbound=[]
var expect_guide:=OS.get_environment("RO_GUIDE_AFTER")=="1"
func safe_vec(p):return v(p) if p is Vector3 else []
func click_at(at:Vector2):
 var e=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.pressed=true;e.position=at
 t.input_event(e)
func draw_nav():
 t.hud.queue_redraw()
 await process_frame;await process_frame
 return t.hud.qa_navigation_draws.duplicate(true)
func route_identity()->Array:
 var q=t.route()
 return [t.current_route(),q.get("first_stage",-1),q.get("destination",q.get("p")),q.get("onboard",{}).get("task",""),t.quest_direction_hints()]
func owned_state()->Array:
 var p=player()
 return [t.action_seq,txs.size(),p.action_id,p.p,p.story.duplicate(),p.aether,p.relic,p.relics,p.commissions,p.supplies.duplicate()]
func probe_navigation(label:String,view:Vector2,all_scales:=true):
 stop()
 # Use actual Godot Control drawing and explicit viewport size.
 get_tree().root.size=Vector2i(view)
 t.hud.set_deferred("size",view)
 await process_frame;await process_frame
 need(t.hud.size==view,"actual viewport "+str(view))
 var before=owned_state()
 var route0=route_identity()
 var profile=t.frame.players[1]
 var q=t.route()
 var destination:Variant=q.get("destination",q.get("p"))
 var clue:String=Wayfinder.bearing_hint(profile.p,destination) if destination is Vector3 else ""
 var expected_task:String=q.get("onboard",{}).get("task","")
 var is_guide:bool=t.current_route()==Journey.FIRST_MODE and t.optional_starter_directions() and q.get("first_stage",-1)>=0
 var row={"label":label,"viewport":[t.hud.size.x,t.hud.size.y],"p":v(profile.p),"stage":q.get("first_stage",-1),"route":t.current_route(),"hint":t.quest_direction_hints(),"task":expected_task,"bearing":clue,"destination":safe_vec(destination),"next_turn":safe_vec(q.get("p")),"approximate":q.get("approximate",false),"towns":t.frame.get("towns",0),"maps":[]}
 tap(KEY_M);need(t.map_open and not t.journal_open,"M opens exclusive atlas")
 var initial_region=t.regional_map
 for n in range(3 if all_scales else 1):
  var scale="continent" if t.continent_map else "regional" if t.regional_map else "local"
  var traced:Array=await draw_nav()
  var layout=t.hud.wayfinder_layout(t.hud.size)
  var m:Rect2=layout.map_area
  var pan:Rect2=layout.panel
  var footer=[]
  for d in traced:
   if d.view=="map" and d.at[0]+d.w>m.position.x and d.at[1]>=m.end.y and d.at[1]<=pan.end.y:
    footer.append(d)
  need(not footer.is_empty(),"actual map footer drawn "+scale)
  var guide_draws=footer.filter(func(d):return str(d.text).contains("First journey") or str(d.text).contains("First commission"))
  var task_draws=footer.filter(func(d):return not expected_task.is_empty() and str(d.text).contains(expected_task))
  var bearing_draws=footer.filter(func(d):return not clue.is_empty() and str(d.text).contains(clue))
  if expect_guide and is_guide:
   need(not task_draws.is_empty() and not guide_draws.is_empty(),"tracked starter task drawn "+scale)
   if not clue.is_empty():need(not bearing_draws.is_empty(),"actual destination bearing drawn "+scale)
   for d in footer:
    need(d.at[0]>=m.position.x-1 and d.at[0]+d.w<=m.end.x+1 and d.at[1]+d.height*.25<=pan.end.y,"footer within actual map bounds "+str(d.text))
   if q.get("approximate",false):
    for d in footer:need(not str(d.text).contains(S.Land.NAMES[1]),"no hidden destination name")
  if not is_guide:need(guide_draws.is_empty(),"no stale starter guidance")
  row.maps.append({"scale":scale,"footer":footer,"task_drawn":not task_draws.is_empty(),"bearing_drawn":not bearing_draws.is_empty(),"map_rect":r(m),"panel_rect":r(pan)})
  var before_action=t.action_seq
  tap(KEY_E);tap(KEY_1)
  need(t.map_open and t.action_seq==before_action,"E and 1 blocked in Map")
  if n<2 and all_scales:tap(KEY_TAB)
 need(t.map_open and route_identity()==route0,"atlas scales keep current personal route and hints unchanged")
 tap(KEY_J);need(t.journal_open and t.adventure_log_page and not t.map_open,"J exclusively Journal replaces map")
 var cards:Array=t.adventure_log_rows()
 var journal_trace:Array=await draw_nav()
 var guide_rows=[]
 for item in cards[0]:
  if item.mode==Journey.FIRST_MODE:guide_rows.append(item)
 row["journal_tab"]=t.adventure_log_tab
 row["journal_first_ids"]=t.adventure_log_drawn.duplicate()
 row["journal_guides"]=guide_rows
 row["journal_active_titles"]=cards[0].map(func(c):return c.title)
 row["journal_draws"]=journal_trace
 need(not journal_trace.is_empty(),"actual Journal draw")
 tap(KEY_E);need(t.journal_open and owned_state()==before,"E guarded inside Journal")
 if expect_guide and is_guide:
  need(guide_rows.size()==1 and t.adventure_log_tab==0 and t.adventure_log_drawn[0]==guide_rows[0].id,"actual first journey guide visible first in active log")
  if guide_rows.is_empty():
   tap(KEY_J)
   navigation.append(row)
   return
  var guide=guide_rows[0]
  need(guide.detail==expected_task and not QuestPlan.actionable(guide),"guide tracks actual task; not party quest")
  need(journal_trace.any(func(d):return d.text==expected_task),"actual tracked task drawn in J")
  if not clue.is_empty():need(journal_trace.any(func(d):return str(d.text).contains(clue)),"actual compass clue drawn in J")
  # Existing rendered card click path, no new interaction, reward or action.
  tap(KEY_RIGHT)
  var other_trace=await draw_nav()
  row["available_ids"]=t.adventure_log_drawn.duplicate()
  need(t.adventure_log_tab==1 and not t.adventure_log_drawn.has(guide.id),"Available activities remain accessible")
  tap(KEY_RIGHT);await draw_nav()
  row["history_ids"]=t.adventure_log_drawn.duplicate()
  need(t.adventure_log_tab==2 and not t.adventure_log_drawn.has(guide.id),"History unchanged by guide")
  tap(KEY_RIGHT);await draw_nav()
  need(t.adventure_log_tab==0 and t.adventure_log_drawn[0]==guide.id,"Active guide returns through existing tabs")
  var rect:Rect2=t.adventure_log_boxes.buttons[0]
  click_at(rect.get_center())
  need(not t.journal_open and not t.map_open and t.current_route()==Journey.FIRST_MODE,"existing Track closes to same first journey")
 elif not is_guide:
  need(guide_rows.is_empty(),"guide absent outside starter scope")
 if t.journal_open:tap(KEY_J)
 need(not t.journal_open and not t.map_open and owned_state()==before and route_identity()==route0,"M/J/Track are pure UI, no authority changes")
 # Explicitly choose Free exploration and restore T on the existing map row.
 # No click to a fog coordinate, no hidden settlement name.
 if label=="earned relic" and is_guide:
  tap(KEY_M)
  var free_index=Wayfinder.KEYS.find("free")
  var boxes=t.hud.wayfinder_layout(t.hud.size)
  click_at(boxes.rows[free_index].get_center())
  need(not t.map_open and t.current_route()=="free","explicit free exploration still wins")
  tap(KEY_J)
  var free_rows=t.adventure_log_rows()
  need(not free_rows[0].any(func(item):return item.mode==Journey.FIRST_MODE),"free has no forced starter guide")
  tap(KEY_J);tap(KEY_T)
  need(t.current_route()==Journey.FIRST_MODE and route_identity()==route0 and owned_state()==before,"T restores current route without authority")
 row["intact"]=owned_state()==before and route_identity()==route0
 row["initial_regional"]=initial_region
 navigation.append(row)
 print("NAV ",JSON.stringify({"label":label,"stage":row.stage,"maps":row.maps.map(func(m):return {"scale":m.scale,"text":m.footer.map(func(d):return d.text),"task":m.task_drawn,"bearing":m.bearing_drawn}),"journal_guides":guide_rows,"journal_first":row.journal_first_ids,"intact":row.intact,"viewport":row.viewport}))

# New walking evidence is confined to the already tracked "reach another
# settlement" step: no teleport, map reveal, fabricated contact or profile edits.
func walk_onward():
 var begin:Vector3=player().p
 var begin_tx=txs.size()
 var begin_durable=[player().story.duplicate(),player().commissions,player().relics,player().relic]
 var regional_seen=false
 var stalled=0
 var prev:Vector3=player().p
 var reason="bounded walk limit"
 var steps=0
 while steps<10400 and player().hp>0 and t.current_route()==Journey.FIRST_MODE:
  var q=t.route()
  if q.get("first_stage",-1)!=2 or not q.get("p") is Vector3:
   reason="route no longer points onward"
   break
  if steps%250==0:
   var d={"tick":world.tick,"p":v(player().p),"hp":player().hp,"towns":t.frame.get("towns",0),"stage":q.get("first_stage",-1),"next_turn":safe_vec(q.get("p")),"goal":safe_vec(q.get("destination",q.get("p"))),"trail":q.get("trail",false),"detour":q.get("detour",false)}
   outbound.append(d);print("OUTBOUND ",JSON.stringify(d))
  if not regional_seen and S.Land.Wild.edge(player().p)>0:
   stop()
   regional_seen=true
   await probe_navigation("outbound regional default",Vector2(1024,576))
  var dest:Vector3=q.p
  go(dest);tick()
  steps+=1
  if prev.distance_to(player().p)<.002:stalled+=1
  else:stalled=0
  prev=player().p
  if stalled>100:
   reason="actual movement halted at a route waypoint"
   break
 stop()
 var end_route=t.route()
 var end_stage=Journey.first_stage(t.frame,t.frame.players[1],t.realm_build)
 if end_stage<0:reason="first journey completed"
 elif player().hp<=0:reason="player defeated during outward walk"
 var tail={"reason":reason,"steps":steps,"outbound_displacement_m":begin.distance_to(player().p),"towns":t.frame.get("towns",0),"position":v(player().p),"hp":player().hp,"mode":t.current_route(),"stage":end_stage,"transaction_delta":txs.size()-begin_tx,"same_earned_values":begin_durable==[player().story.duplicate(),player().commissions,player().relics,player().relic],"regional_seen":regional_seen}
 outbound.append(tail);print("OUTBOUND END ",JSON.stringify(tail))
 if end_stage<0:
  need(t.current_route()!=Journey.FIRST_MODE,"completed guide leaves first journey")
  await probe_navigation("settlement reached",Vector2(1920,1080))
 elif regional_seen:
  await probe_navigation("outbound stop",Vector2(1920,1080))

func run():
 if OS.get_cmdline_user_args()!=PackedStringArray(["--isolated-local-qa"]) or not OS.get_environment("XDG_DATA_HOME").contains("recovery69"):quit(3);return
 need(Store.atomic_json(PATH,{"version":17,"profiles":{}}) and ledger.open(PATH),"fresh isolated v17")
 var h=ledger.create("R12 Atlas QA",0,0);hashes[1]=h.hash
 need(world.add_player(1,"R12 Atlas QA",0,0),"fresh hero")
 need(world.personal[1].open("user://r69-survey.json"),"isolated survey")
 world.apply_profile(player(),h.profile);player().regional_quests=true;player().charm_view=true;world.realm_transact=tx
 g=FixtureGame.new();root.add_child(g);t=FixtureRuntime.new(g);g.trial=t;g.add_child(t)
 t.sim=world;t.wants_realm=true;t.realm_build=3257;t.hosting=true;t.running=true;t.joined=true;t.enter_world();t.hud.size=Vector2(1024,576)
 tick(true)
 record("arrival")
 await probe_navigation("arrival",Vector2(1024,576))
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
    await probe_navigation("first forge",Vector2(1024,576))
  if task!=last_stage:
   last_stage=task;last_stage_tick=world.tick;record("objective "+task)
  if p.story[0]!=last_story:
   last_story=p.story[0];record("earned story receipt")
  if p.commissions!=prev_comm:
   prev_comm=p.commissions;record("earned commission receipt")
   stop();tap(KEY_J);need(t.journal_open and t.adventure_log_page,"J exclusively Journal");var seq=t.action_seq;tap(KEY_E);need(t.action_seq==seq,"E guarded inside J");tap(KEY_J);record("J closes, tracking retained")
   await probe_navigation("commission earned",Vector2(1920,1080))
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
 if next_relic:
  await probe_navigation("earned relic",Vector2(1024,576))
 for i in range(10):tick(true)
 var durable=[p.story.duplicate(),p.commissions,p.aether,p.relics,p.relic,p.max_hp,p.supplies.duplicate()]
 var cold=Store.new();need(cold.open(PATH) and cold.profiles==ledger.profiles,"cold v17 ledger equality")
 var before_tx=txs.size();var entry=cold.resume(h.key)
 need(not entry.is_empty() and entry.profile==ledger.profiles[h.hash],"actual cold key resume")
 t.leave("",true);await process_frame;await process_frame
 if not entry.is_empty():
  ledger=cold;world=W.new();world.add_player(1,"R12 Atlas QA",0,0);world.personal[1].open("user://r69-survey.json")
  world.apply_profile(player(),entry.profile);player().regional_quests=true;player().charm_view=true;world.realm_transact=tx
  t.sim=world;t.wants_realm=true;t.realm_build=3257;t.hosting=true;t.running=true;t.joined=true;t.enter_world();t.hud.size=Vector2(1024,576);tick(true)
  var now=player();need([now.story.duplicate(),now.commissions,now.aether,now.relics,now.relic,now.max_hp,now.supplies.duplicate()]==durable,"cold resumed progress")
  need(txs.size()==before_tx,"no duplicate reward on resume")
  record("cold resume")
  await probe_navigation("cold resume",Vector2(1920,1080))
  if fails.is_empty():await walk_onward()
 var report={"scope":"isolated source fixture, causal local keys/authority protocol, no normal-speed or native Windows proof","next_relic":next_relic,"rows":receipt_rows,"ticks":world.tick,"travel_m":traveled,"tx":txs,"durable":durable,"fails":fails,"navigation":navigation,"outbound":outbound}
 var f=FileAccess.open(out+"/report.json",FileAccess.WRITE);f.store_string(JSON.stringify(report,"  "));f.close()
 print("R12 JOURNEY ",JSON.stringify({"durable":durable,"relic":next_relic,"fails":fails,"events":receipt_rows.size(),"travel_m":traveled}))
 t.running=false;quit(0 if fails.is_empty() else 6)
