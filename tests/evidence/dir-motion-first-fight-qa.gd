extends SceneTree
const Game=preload("res://game.gd")
const Runtime=preload("res://trial_runtime.gd")
const World=preload("res://realm_world.gd")
const Store=preload("res://realm_store.gd")
const Story=preload("res://realm_story.gd")
const Protocol=preload("res://trial_protocol.gd")
const Sim=preload("res://trial_sim.gd")
const Combat=preload("res://enemy_combat.gd")
var baseline=OS.get_environment("QA_BASELINE")=="1"
var ui_rows=[]
var motion_rows=[]
var previous_enemy={}
var prelude_stage=""
var did_ui=false
var guard=[]
var actual_click=false
var did_outside=false
var did_resolved=false
var views=[Vector2(1024,576),Vector2(1280,720),Vector2(1920,1080)]
func rr(r:Rect2)->Array:return [r.position.x,r.position.y,r.size.x,r.size.y]
class FixtureGame extends Game:
 func _ready():
  rng.seed=1001;volume=0.;ui=CanvasLayer.new();add_child(ui)
 func _process(_dt):pass
class FixtureRuntime extends Runtime:
 func _ready():set_process(false)
 func local_id()->int:return 1
var world=World.new()
var ledger=Store.new()
var hashes={}
var g:Node3D
var t:Node
var out=OS.get_environment("QA_SHOTS")
var duo=OS.get_environment("QA_DUO")=="1"
var native=DisplayServer.get_name()!="headless"
var rows=[]
var events=[]
var failures=[]
var captures=[]
var eid=-1
var target_seen=false
var defeat_tick=-1
var spawn_again=-1
var new_id=-1
var last_ids=[]
var last_target=-1
var last_hp=-1.
var last_enemy_hp=-1.
var last_cast_seq=-1
var wind_before={}
var last_dodge_seq=-1
var replacement_pick_attempted=false
var replacement_pick_ok=false
var accepted_dodges=0
var avoided=0
var attack_wait=0
var last_pressed=0
var home=Story.home(0,0)
var credit_ops=[]
var frame_ms=[]
func _initialize():call_deferred("run")
func need(ok:bool,msg:String):
 if not ok:failures.append(msg);push_error(msg)
func v(a:Vector3)->Array:return [a.x,a.y,a.z]
func tx(id:int,op:String)->Dictionary:
 if not hashes.has(id):return {}
 var result=ledger.transact(hashes[id],op)
 if op=="story_0_8":credit_ops.append({"tick":world.tick,"id":id,"op":op,"success":not result.is_empty()})
 return result
func snap():
 var f=world.snapshot_for(1)
 f.story=world.players[1].story.duplicate()
 var d=Protocol.decode(Protocol.encode(f,true),true,true)
 need(not d.is_empty(),"exact recipient decode")
 if d.is_empty():return
 for k in ["story","chart","broad","provinces","towns","camp_hearths"]:d[k]=f[k]
 t.receive_local(d)
func event(kind:String,detail):
 var e={"tick":world.tick,"kind":kind,"detail":detail};events.append(e);print("EVENT ",JSON.stringify(e))
func key(code:int,down:bool):
 var e=InputEventKey.new();e.keycode=code;e.physical_keycode=code;e.pressed=down
 if code in [KEY_W,KEY_S]:Input.parse_input_event(e);Input.flush_buffered_events()
 else:t.input_event(e)
func tap(code:int):key(code,true);key(code,false)
func walking(code:int):
 if last_pressed!=code:
  if last_pressed!=0:key(last_pressed,false)
  if code!=0:key(code,true)
  last_pressed=code
func at_home_foe()->Dictionary:
 for e in world.zones[0].foes.values():
  if e.get("chapter",-1)==0 and e.get("site",-1)==0:return e
 return {}
func pilot():
 var p=world.players[1]
 var e=at_home_foe()
 if p.hp<=0.:walking(0);t.send_move(Vector2.ZERO);return
 if defeat_tick>=0:
  # Never chase a replacement with another player's incomplete story.
  # Continue clearing the field using ordinary W, even when old id absent.
  var dest=home+Vector3(-17,0,0)
  var d:Vector3=dest-p.p
  if d.length()>1.:
   t.yaw=atan2(-d.x,-d.z);walking(KEY_W);t.send_move(t.player_move())
  else:
   walking(0);t.send_move(Vector2.ZERO)
   # Only deliberate fresh targeting of a reappearing unique id, then clear X;
   # don't attack it after the personal receipt.
   if spawn_again>=0 and new_id>0:t.yaw=-PI/2.
   if spawn_again>=0 and new_id>0 and world.tick-spawn_again>16 and not replacement_pick_attempted and t.foe_art.has(new_id):
    var a:Node3D=t.foe_art[new_id]
    var f1=g.cam.unproject_position(a.global_position+Vector3.UP*.2)
    var f2=g.cam.unproject_position(a.to_global(Vector3.UP*float(t.frame.foes[new_id].profile.plate)))
    var pick=t.click_target((f1+f2)*.5)
    event("fresh click replacement",{"picked":pick,"expected":new_id})
    tap(KEY_X)
    event("explicit clear",t.target_id)
    replacement_pick_attempted=true
    replacement_pick_ok=pick==new_id and t.target_id==0
  return
 if e.is_empty():walking(0);t.send_move(Vector2.ZERO);return
 var d:Vector3=e.p-p.p
 var dist=d.length()
 t.yaw=atan2(-d.x,-d.z)
 if not target_seen and dist<7 and t.foe_art.has(e.id):
  var a:Node3D=t.foe_art[e.id]
  var pick=t.click_target(g.cam.unproject_position(a.global_position+Vector3.UP*1.4))
  if pick==e.id:target_seen=true;event("click selected",pick)
 # Prioritize an actual accepted defensive receipt during the wind.
 var cast:Dictionary=e.get("cast",{})
 if not cast.is_empty() and float(e.wind)<=.45 and Combat.contains(cast,p.p) and p.dodge<=0. and int(e.sequence)!=last_dodge_seq:
  walking(KEY_S)
  var dir=t.physical_move()
  var serial=t.action_seq
  tap(KEY_SHIFT)
  walking(0);t.send_move(Vector2.ZERO)
  event("Shift requested",{"sequence":e.sequence,"direction":[dir.x,dir.y],"sent":t.action_seq>serial,"p":v(p.p),"hp":p.hp})
  last_dodge_seq=int(e.sequence)
  return
 if not cast.is_empty():
  # Stay out until real hit resolves, no artificial invulnerability.
  if Combat.contains(cast,p.p) and float(e.wind)<.45:
   walking(KEY_S);t.send_move(t.player_move());return
  walking(0);t.send_move(Vector2.ZERO)
 elif dist>2.25:
  walking(KEY_W);t.send_move(t.player_move())
 else:
  walking(0);t.send_move(Vector2.ZERO)
 if target_seen and t.target_id==eid and dist<3.8 and world.tick>=attack_wait:
  var slot=KEY_2 if p.power<=0. else KEY_1 if p.basic<=0. else 0
  if slot:
   var serial=t.action_seq;tap(slot);attack_wait=world.tick+3
   event("attack key",{"key":slot,"sent":t.action_seq>serial,"enemy":eid,"hp":e.hp})
func capture(_label:String):
 # No screen capture. Actual CanvasItem draw notifications in headless are
 # inspected via drawn rectangles and receipt markers only.
 await process_frame

func record_motion(stage:String):
 var e=at_home_foe()
 if e.is_empty():previous_enemy={};return
 var client:Dictionary=t.frame.foes.get(e.id,{})
 if client.is_empty():previous_enemy={};return
 var dx:=Vector3.ZERO
 var gap:bool=previous_enemy.is_empty() or previous_enemy.id!=e.id or previous_enemy.tick+1!=world.tick
 if not gap:dx=e.p-previous_enemy.p
 var velocity:=Vector3(dx.x,0,dx.z)/.05
 var speed:=velocity.length()
 var rel:=velocity.rotated(Vector3.UP,-float(e.yaw))
 var cdx:=Vector3.ZERO
 if not gap:cdx=client.p-previous_enemy.client_p
 var phase:="idle/patrol" if not e.alert else "engaged"
 if not e.cast.is_empty():phase="wind"
 elif e.has("motion_release"):phase="release/pursuit"
 elif e.alert and world.zones[0].wild_target(e).is_empty():phase="return"
 elif float(e.get("pursuit",0.))>0.:phase="pursuit"
 motion_rows.append({"stage":stage,"tick":world.tick,"id":e.id,"gap":gap,"phase":phase,"server_p":v(e.p),"client_p":v(client.p),"client_dx":v(cdx),"speed":speed,"alignment":0. if speed<.02 else -rel.z/speed,"yaw":e.yaw,"client_yaw":client.yaw,"client_wind":client.wind,"client_seq":client.sequence,"client_motion":client.get("motion_release",{}).duplicate(true),"alert":e.alert,"hp":e.hp,"max_hp":e.max_hp,"cast":e.cast.get("kind",""),"wind":e.wind,"seq":e.sequence,"motion":e.get("motion_release",{}).duplicate(true),"pursuit":float(e.get("pursuit",0.)),"pressure":bool(e.get("pressure",false)),"hero_hp":world.players[1].hp})
 previous_enemy={"id":e.id,"tick":world.tick,"p":e.p,"client_p":client.p}

func prelude(stage:String, code:int, ticks:int):
 prelude_stage=stage
 walking(code)
 for i in range(ticks):
  t.send_move(t.player_move());world.step();snap();g.clock+=.05;t.render(.05);record_motion(stage)
 walking(0);t.send_move(Vector2.ZERO)
 event("prelude stage",{"stage":stage,"p":v(world.players[1].p),"hp":world.players[1].hp,"enemy":at_home_foe().get("id",-1)})

func draw_probe():
 t.hud.queue_redraw()
 await process_frame
 await process_frame
 # Verify actual draw geometry, not guessed layout.
 var r:Rect2=t.hud.field_target_card_drawn
 var covered:Dictionary={} if baseline else t.hud.urgent_cast_drawn.duplicate()
 var cast_row:Dictionary={} if baseline else t.hud.target_cast_drawn.duplicate()
 var warning:Rect2=Rect2(t.hud.size.x*.5-211,t.hud.size.y-125,422,32) if baseline else t.hud.urgent_cast_rect
 return {"size":v2(t.hud.size),"target_rect":rr(r),"warning":rr(warning),"covered":covered,"target_cast":cast_row,"warning_blocked":t.hud.world_click_blocked(warning.get_center()),"warning_slot":t.hud.hot_slot(warning.get_center()),"target":t.target_id,"danger":t.danger.duplicate(),"panels":t.hud.world_click_regions.map(func(x):return rr(x))}
func v2(x:Vector2)->Array:return [x.x,x.y]
func probe_warning():
 var saved_size:Vector2=t.hud.size
 var saved_id:int=t.target_id
 var saved_age:float=t.last_snapshot_age
 for view in views:
  t.hud.size=view
  var x=await draw_probe()
  x["kind"]="selected urgent"
  ui_rows.append(x)
  need(x.size==v2(view),"actual HUD view "+str(view))
  need(x.target_rect[2]>0,"actual selected HUD draw")
  if baseline:
   need(x.target_rect[3]==120.,"baseline duplicate cast card drawn")
  else:
   need(x.covered.get("id",-1)==saved_id and x.target_cast.is_empty() and x.target_rect[3]==73.,"same receipt single warning, compact target")
   need(x.warning_blocked and x.warning_slot==0,"warning owns own pixels")
   # Actual mouse input on the warning, even double click, must not send
   # an action/order, clear target or begin click-walk. No baseline click.
   var state=[t.target_id,t.action_seq,t.input_seq,t.click_walk.active()]
   for double in [false,true]:
    var ev=InputEventMouseButton.new();ev.button_index=MOUSE_BUTTON_LEFT;ev.pressed=true;ev.double_click=double
    ev.position=Vector2(x.warning[0]+x.warning[2]*.5,x.warning[1]+x.warning[3]*.5)
    t.input_event(ev)
    need(state==[t.target_id,t.action_seq,t.input_seq,t.click_walk.active()],"actual warning click consumed")
   actual_click=true
 # Targetless UI probe on identical accepted frame; no fake authority or action.
 t.hud.size=Vector2(1024,576)
 t.target_id=0
 var z=await draw_probe();z["kind"]="targetless same receipt";ui_rows.append(z)
 if baseline:need(z.target_rect[3]==48.,"baseline targetless duplicate")
 else:need(z.target_rect[2]==0. and not z.covered.is_empty(),"same targetless cast not duplicated")
 t.target_id=saved_id
 # Coverage must fail closed if receiver is too old, even if still ready.
 t.last_snapshot_age=.25
 var stale=await draw_probe();stale["kind"]="0.25s age fallback";ui_rows.append(stale)
 if not baseline:need(stale.covered.is_empty() and not stale.target_cast.is_empty() and stale.target_rect[3]==120.,"stale guard preserves target readout")
 t.last_snapshot_age=saved_age
 # Pure receipt-selection probes from *actual* accepted cast, with one clearly
 # marked artificial second identity; no changes to live frame/world.
 if not baseline:
  var e:Dictionary=t.frame.foes[saved_id]
  var c={"id":e.id,"sequence":e.sequence,"tick":t.frame.tick}
  var other=e.duplicate(true);other.id=999001
  var data={e.id:e,other.id:other}
  var selected:Dictionary=t.hud.get_script().call("nearest_danger",data,t.frame.players[1].p,false,c,t.frame.tick)
  var mismatched=c.duplicate();mismatched.sequence+=1
  var next:Dictionary=t.hud.get_script().call("nearest_danger",{e.id:e},t.frame.players[1].p,false,mismatched,t.frame.tick)
  var old:Dictionary=t.hud.get_script().call("nearest_danger",{e.id:e},t.frame.players[1].p,false,c,t.frame.tick+1)
  var none:Dictionary=t.hud.get_script().call("nearest_danger",{e.id:e},t.frame.players[1].p,true,c,t.frame.tick)
  need(selected.get("id",0)==other.id and next.get("id",0)==e.id and old.get("id",0)==e.id and none.is_empty(),"distinct/changed/tick/stale receipt guards")
  guard=[{"probe":"distinct synthetic identity","returned":selected},{"probe":"changed sequence","returned":next},{"probe":"changed tick","returned":old},{"probe":"explicit stale","returned":none}]
 t.hud.size=saved_size
 await draw_probe()
 event("actual headless HUD probe",{"baseline":baseline,"views":ui_rows.size(),"click":actual_click,"rects":ui_rows.map(func(a):return [a.kind,a.size,a.target_rect,a.warning_blocked,a.covered])})

func run():
 var path="user://r53-first-fight-v17.json"
 if not Store.atomic_json(path,{"version":17,"profiles":{}}) or not ledger.open(path):quit(2);return
 for id in ([1,2] if duo else [1]):
  var h=ledger.create("R07 QA "+str(id),0 if id==1 else 4,0)
  hashes[id]=h.hash
  if not world.add_player(id,"R07 QA "+str(id),0 if id==1 else 4,0):quit(3);return
  world.apply_profile(world.players[id],h.profile);world.players[id].regional_quests=true
 world.realm_transact=tx
 world.players[1].p=home+Vector3(-6.8 if duo else -13.2,0,0)
 if duo:world.players[2].p=home+Vector3(-8.,0,6.)
 g=FixtureGame.new();root.add_child(g)
 t=FixtureRuntime.new(g);g.trial=t;g.add_child(t)
 t.sim=world;t.wants_realm=true;t.realm_build=3257;t.hosting=true;t.running=true;t.joined=true
 t.enter_world();t.yaw=-PI/2.;t.distance=10.
 t.hud.size=Vector2(1024,576)
 if duo:
  prelude("duo pre-fight",0,4)
 else:
  prelude("patrol before aggro",0,65)
  prelude("approach",KEY_W,26)
  prelude("leave leash",KEY_S,33)
  prelude("guard return and patrol",0,65)
 var foe=at_home_foe();eid=int(foe.get("id",-1))
 if eid<0:quit(4);return
 event("staged pre-fight",{"duo":duo,"eid":eid,"p":v(world.players[1].p)})
 await capture("00-approach")
 var prior_action=int(world.players[1].action_id)
 var prior_hp=float(world.players[1].hp)
 var last_shoulder=0.
 var phase_capture=0
 for i in range(1000):
  pilot()
  var pre=at_home_foe().duplicate(true)
  var old_action=int(world.players[1].action_id)
  var old_pos:Vector3=world.players[1].p
  var old_hp:float=world.players[1].hp
  world.step();snap()
  g.clock+=.05;t.render(.05)
  record_motion("first encounter")
  var p=world.players[1]
  var e=at_home_foe()
  var ids=[]
  for x in world.zones[0].foes.values():
   if x.get("chapter",-1)==0 and x.get("site",-1)==0:ids.append(x.id)
  ids.sort()
  if ids!=last_ids:
   event("site0 unique ids",{"ids":ids,"old":last_ids,"story1":p.story[0],"story2":world.players[2].story[0] if duo else -1})
   last_ids=ids.duplicate()
  if int(p.action_id)!=old_action and p.action==4:
   accepted_dodges+=1
   event("accepted dodge",{"serial":p.action_id,"distance":old_pos.distance_to(p.p),"hp":p.hp,"position":v(p.p)})
   if accepted_dodges==1:await capture("03-accepted-dodge")
  if not pre.get("cast",{}).is_empty() and (e.is_empty() or e.get("cast",{}).is_empty()) and defeat_tick<0 and not e.is_empty():
   var outside=not Combat.contains(pre.cast,p.p)
   if outside and p.hp==old_hp:avoided+=1
   event("cast resolved",{"id":pre.id,"seq":pre.sequence,"outside":outside,"hp_before":old_hp,"hp_after":p.hp,"position":v(p.p)})
   if avoided==1 and "04-safe-release" not in captures:await capture("04-safe-release")
  if not did_ui and not e.is_empty() and t.target_id==e.id and not t.danger.is_empty() and e.wind>.48:
   did_ui=true;await probe_warning()
  if did_ui and not did_outside and not e.is_empty() and t.target_id==e.id and not e.cast.is_empty() and not Combat.contains(e.cast,p.p) and t.danger.is_empty():
   did_outside=true
   var outside=await draw_probe();outside["kind"]="actual after dodge outside cast";ui_rows.append(outside)
   need(outside.target_rect[3]==120.,"outside warning remains selected cast readout")
   if not baseline:need(outside.covered.is_empty() and not outside.target_cast.is_empty() and not outside.target_cast.inside,"outside readout retained")
  if did_outside and not did_resolved and not e.is_empty() and e.cast.is_empty():
   did_resolved=true
   var resolved=await draw_probe();resolved["kind"]="actual after cast resolves";ui_rows.append(resolved)
   need(resolved.target_rect[3]==85.,"resolved warning normal target card restored")
   if not baseline:need(resolved.covered.is_empty() and resolved.target_cast.is_empty() and resolved.warning[2]==0.,"no retained warning identity")
  if e.get("id",-1)==eid and e.get("hp",-1.)!=last_enemy_hp:
   event("enemy hp",{"id":eid,"hp":e.hp,"max":e.max_hp});last_enemy_hp=e.hp
  if p.hp!=last_hp:event("hero hp",p.hp);last_hp=p.hp
  if t.target_id!=last_target:event("target changed",{"from":last_target,"to":t.target_id});last_target=t.target_id
  if not e.is_empty() and not e.get("cast",{}).is_empty() and float(e.wind)>.5 and target_seen and phase_capture==0 :
   phase_capture=1;await capture("02-wind")
  if defeat_tick<0 and (int(p.story[0])&8)!=0:
   defeat_tick=world.tick
   event("personal guardian credit",{"id":eid,"story":p.story[0],"target":t.target_id,"hp":p.hp,"peer_story":world.players[2].story[0] if duo else -1})
   await capture("05-credit")
  if defeat_tick>=0 and not e.is_empty() and int(e.id)!=eid and spawn_again<0:
   spawn_again=world.tick;new_id=int(e.id)
   event("replacement actual id",{"old":eid,"new":new_id,"ticks_after_credit":spawn_again-defeat_tick,"target":t.target_id})
   await capture("06-replacement")
  var driver="absent"
  if not e.is_empty() and t.foe_art.has(e.id) and t.foe_art[e.id].has_meta("shore_rake_driver"):driver=t.foe_art[e.id].get_meta("shore_rake_driver").status
  var gap=-1.
  if not e.is_empty() and t.foe_art.has(e.id) and t.player_art.has(1):
   var a=t.player_art[1].global_position+Vector3.UP*1.1
   var b=t.foe_art[e.id].global_position+Vector3.UP*1.1
   gap=g.cam.unproject_position(a).distance_to(g.cam.unproject_position(b))
  rows.append({"tick":world.tick,"hero":v(p.p),"hp":p.hp,"story":p.story[0],"enemy_id":e.get("id",-1),"enemy_hp":e.get("hp",-1),"enemy_max":e.get("max_hp",-1),"cast":e.get("cast",{}).get("kind",""),"wind":e.get("wind",0.),"target":t.target_id,"action":p.action,"serial":p.action_id,"dodge":p.dodge,"driver":driver,"shoulder":t.first_fight_shoulder,"screen_gap":gap,"camera":v(g.cam.position),"yaw":t.yaw,"input_seq":t.input_seq,"action_seq":t.action_seq})
  if p.hp<=0.:break
  if defeat_tick>=0 and world.tick-defeat_tick>=260:break
 walking(0);t.send_move(Vector2.ZERO)
 await capture("07-safe-end")
 var cold=Store.new()
 var durable=cold.open(path) and cold.profiles==ledger.profiles
 need(durable,"cold v17 identity")
 need(target_seen,"actual click selected");need(did_ui,"actual urgent cast HUD probed");need(did_outside and did_resolved,"outside and resolved fallback paths")
 need(accepted_dodges>0 and avoided>0,"real accepted dodge and avoided hit")
 need(defeat_tick>0 and (world.players[1].story[0]&8)!=0 and world.players[1].hp>0.,"defeat persisted and alive")
 need(credit_ops.size()==1 and credit_ops[0].id==1 and credit_ops[0].success,"one personal credit")
 if duo:
  need(spawn_again-defeat_tick>=199 and new_id!=eid and not (world.players[2].story[0]&8),"peer needs guard; new unique id after cooldown")
  need(replacement_pick_ok,"explicit replacement reacquire and clear")
 else:need(spawn_again<0,"no solo replacement")
 need(world.players[1].p.distance_to(home)>12.,"safe clearance past leash")
 need(t.target_id==0,"target clear")
 var f=FileAccess.open(out+"/report.json",FileAccess.WRITE)
 f.store_string(JSON.stringify({"scope":"source-time exact isolated staged first encounter and actual headless HUD draw; not visual playback/Windows/WAN","baseline":baseline,"ui_rows":ui_rows,"guard":guard,"motion_rows":motion_rows,"actual_warning_click":actual_click,"build":3257,"duo":duo,"runtime_hash":FileAccess.get_sha256(OS.get_environment("RO_RECOVERY")+"/source-wip/trial_runtime.gd"),"old_id":eid,"new_id":new_id,"defeat_tick":defeat_tick,"spawn_again":spawn_again,"dodges":accepted_dodges,"avoided":avoided,"credit_ops":credit_ops,"cold_v17_identity":durable,"final_hp":world.players[1].hp,"final_p":v(world.players[1].p),"failures":failures,"captures":captures,"frame_wait_ms":frame_ms,"events":events,"rows":rows},"  "));f.close()
 print("R53 FIRST FIGHT ",duo," old/new ",eid,"/",new_id," credit ",defeat_tick," dodge ",accepted_dodges," avoid ",avoided," hp ",world.players[1].hp," failures ",failures)
 t.running=false;quit(0 if failures.is_empty() else 6)
