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
 await process_frame
 var samples=[]
 var begin=Time.get_ticks_usec()
 var last:int=begin
 var accum:=0.
 # Single bounded native wall-clock profile. Consecutive actual frame callbacks,
 # actual received snapshots, no screenshots or fabricated gameplay proof.
 while samples.size()<12:
  await process_frame
  await RenderingServer.frame_post_draw
  var now=Time.get_ticks_usec()
  var dt=float(now-last)/1000000.
  last=now
  accum+=dt
  var t0=Time.get_ticks_usec()
  if accum>=.05:pilot()
  var steps=0
  while accum>=.05:
   world.step();snap();accum-=.05;steps+=1
  var t1=Time.get_ticks_usec()
  g.clock+=dt;t.render(dt)
  var t2=Time.get_ticks_usec()
  samples.append({"wall_dt_ms":dt*1000.,"authority_steps":steps,"authority_snapshot_us":t1-t0,"client_render_submit_us":t2-t1,"objects":Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),"primitives":Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),"draw_calls":Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),"process_sec":Performance.get_monitor(Performance.TIME_PROCESS),"fps_monitor":Performance.get_monitor(Performance.TIME_FPS),"actual_viewport":str(g.get_viewport().get_visible_rect().size),"driver":RenderingServer.get_video_adapter_name(),"target":t.target_id,"hp":world.players[1].hp,"tick":world.tick})
 walking(0);t.send_move(Vector2.ZERO)
 var f=FileAccess.open(out+"/profile.json",FileAccess.WRITE)
 f.store_string(JSON.stringify({"scope":"bounded native actual wall-clock frame profile, Linux llvmpipe, no GPU/Windows/WAN or gameplay acceptance","sample_count":samples.size(),"elapsed_ms":(Time.get_ticks_usec()-begin)/1000.,"samples":samples},"  "));f.close()
 print("NATIVE FRAME PROFILE COMPLETE ",samples.size())
 t.running=false;quit(0 if failures.is_empty() else 6)
