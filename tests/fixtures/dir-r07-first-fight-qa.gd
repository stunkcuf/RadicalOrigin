extends SceneTree
const Game=preload("res://game.gd")
const Runtime=preload("res://trial_runtime.gd")
const World=preload("res://realm_world.gd")
const Store=preload("res://realm_store.gd")
const Story=preload("res://realm_story.gd")
const Protocol=preload("res://trial_protocol.gd")
const Sim=preload("res://trial_sim.gd")
const Combat=preload("res://enemy_combat.gd")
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
func capture(label:String):
 if not native:return
 var before=Time.get_ticks_msec()
 await process_frame
 await RenderingServer.frame_post_draw
 frame_ms.append(Time.get_ticks_msec()-before)
 var im=g.get_viewport().get_texture().get_image()
 need(not im.is_empty() and im.save_png(out+"/"+label+".png")==OK,"actual viewport "+label)
 captures.append(label)
func run():
 var path="user://r07-first-fight-v17.json"
 if not Store.atomic_json(path,{"version":17,"profiles":{}}) or not ledger.open(path):quit(2);return
 for id in ([1,2] if duo else [1]):
  var h=ledger.create("R07 QA "+str(id),0 if id==1 else 4,0)
  hashes[id]=h.hash
  if not world.add_player(id,"R07 QA "+str(id),0 if id==1 else 4,0):quit(3);return
  world.apply_profile(world.players[id],h.profile);world.players[id].regional_quests=true
 world.realm_transact=tx
 world.players[1].p=home+Vector3(-6.8,0,0)
 if duo:world.players[2].p=home+Vector3(-8.,0,6.)
 g=FixtureGame.new();root.add_child(g)
 t=FixtureRuntime.new(g);g.trial=t;g.add_child(t)
 t.sim=world;t.wants_realm=true;t.realm_build=3257;t.hosting=true;t.running=true;t.joined=true
 t.enter_world();t.yaw=-PI/2.;t.distance=10.
 for i in range(4):
  world.step();snap();g.clock+=.05;t.render(.05)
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
  rows.append({"tick":world.tick,"hero":v(p.p),"hp":p.hp,"story":p.story[0],"enemy_id":e.get("id",-1),"enemy_hp":e.get("hp",-1),"enemy_max":e.get("max_hp",-1),"cast":e.get("cast",{}).get("kind",""),"wind":e.get("wind",0.),"target":t.target_id,"action":p.action,"serial":p.action_id,"dodge":p.dodge,"driver":driver,"shoulder":0. if OS.get_environment("QA_BASELINE")=="1" else t.first_fight_shoulder,"screen_gap":gap,"camera":v(g.cam.position),"yaw":t.yaw,"input_seq":t.input_seq,"action_seq":t.action_seq})
  if p.hp<=0.:break
  if defeat_tick>=0 and world.tick-defeat_tick>=260:break
 walking(0);t.send_move(Vector2.ZERO)
 await capture("07-safe-end")
 var cold=Store.new()
 var durable=cold.open(path) and cold.profiles==ledger.profiles
 need(durable,"cold v17 identity")
 need(target_seen,"actual click selected")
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
 f.store_string(JSON.stringify({"scope":"source-time exact isolated staged first combat, real accepted 20Hz authority and compact snapshot; not wall-clock or Windows/WAN","build":3257,"duo":duo,"runtime_hash":FileAccess.get_sha256(OS.get_environment("RO_RECOVERY")+"/source-wip/trial_runtime.gd"),"old_id":eid,"new_id":new_id,"defeat_tick":defeat_tick,"spawn_again":spawn_again,"dodges":accepted_dodges,"avoided":avoided,"credit_ops":credit_ops,"cold_v17_identity":durable,"final_hp":world.players[1].hp,"final_p":v(world.players[1].p),"failures":failures,"captures":captures,"frame_wait_ms":frame_ms,"events":events,"rows":rows},"  "));f.close()
 print("R07 FIRST FIGHT ",duo," old/new ",eid,"/",new_id," credit ",defeat_tick," dodge ",accepted_dodges," avoid ",avoided," hp ",world.players[1].hp," failures ",failures)
 t.running=false;quit(0 if failures.is_empty() else 6)
