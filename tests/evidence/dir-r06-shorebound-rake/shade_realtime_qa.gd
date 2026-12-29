extends SceneTree
const Game=preload("res://game.gd")
const Runtime=preload("res://trial_runtime.gd")
const World=preload("res://realm_world.gd")
const Store=preload("res://realm_store.gd")
const Story=preload("res://realm_story.gd")
const Protocol=preload("res://trial_protocol.gd")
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
var rows=[]
var events=[]
var eid=-1
var start=0
var last_hp=-1.
var last_enemy_hp=-1.
var last_cast=""
var last_target=-1
var attack_wall=-10000
var dodged=false
var pressed=false
func _initialize():call_deferred("run")
func tx(id:int,op:String)->Dictionary:return ledger.transact(hashes[id],op) if hashes.has(id) else {}
func snap():
 var f=world.snapshot_for(1)
 f.story=world.players[1].story.duplicate()
 var d=Protocol.decode(Protocol.encode(f,true),true,true)
 if d.is_empty():return
 for k in ["story","chart","broad","provinces","towns","camp_hearths"]:d[k]=f[k]
 t.receive_local(d)
func event(kind:String,detail):
 var e={"wall":(Time.get_ticks_msec()-start)/1000.,"tick":world.tick,"kind":kind,"detail":detail};events.append(e);print("EVENT ",JSON.stringify(e))
func key(code:int,down:bool):
 var e=InputEventKey.new();e.keycode=code;e.physical_keycode=code;e.pressed=down
 if code==KEY_W:
  Input.parse_input_event(e);Input.flush_buffered_events()
 else:t.input_event(e)
func tap(code:int):key(code,true);key(code,false)
func walking(w:bool):
 if pressed!=w:key(KEY_W,w);pressed=w
func pilot(wall:int):
 var p=world.players[1]
 var foe:Dictionary=world.zones[0].foes.get(eid,{})
 if foe.is_empty() or foe.hp<=0. or p.hp<=0.:
  walking(false);t.send_move(Vector2.ZERO);return
 var d:Vector3=foe.p-p.p
 var dist=d.length()
 if wall<6000 or (wall>9000 and wall<29000 and dist>3.6):
  t.yaw=atan2(-d.x,-d.z)
  walking(dist>2.8);t.send_move(t.player_move())
 elif wall>=29000 and wall<36000:
  t.yaw=atan2(d.x,d.z)
  walking(true);t.send_move(t.player_move())
  if not dodged and p.dodge<=0.:
   tap(KEY_SHIFT);dodged=true;event("Shift requested","retreat")
 else:
  walking(false);t.send_move(Vector2.ZERO)
 if t.target_id!=eid and wall>5000 and wall<28000 and t.foe_art.has(eid):
  var actor:Node3D=t.foe_art[eid]
  var click:Vector2=g.cam.unproject_position(actor.global_position+Vector3.UP*1.4)
  event("screen target",t.click_target(click))
 if wall>9000 and wall<27000 and dist<=4.1 and wall-attack_wall>1400:
  var slot=KEY_2 if p.power<=0. else KEY_1
  var serial=t.action_seq;tap(slot);attack_wall=wall;event("combat key",{"key":slot,"issued":t.action_seq>serial})
func run():
 if not Store.atomic_json("user://r06-shade-realtime-v17.json",{"version":17,"profiles":{}}) or not ledger.open("user://r06-shade-realtime-v17.json"):quit(2);return
 for id in [1,2]:
  var h=ledger.create("Shore QA "+str(id),0 if id==1 else 4,0)
  hashes[id]=h.hash
  if not world.add_player(id,"Shore QA "+str(id),0 if id==1 else 4,0):quit(3);return
  world.apply_profile(world.players[id],h.profile);world.players[id].regional_quests=true
 world.realm_transact=tx
 var home=Story.home(0,0)
 # Explicit setup on first encounter approach; fresh v17, not arrival route or quest proof.
 world.players[1].p=home+Vector3(-6.8,0,0)
 world.players[2].p=home+Vector3(-8.,0,6.)
 g=FixtureGame.new();root.add_child(g)
 t=FixtureRuntime.new(g);g.trial=t;g.add_child(t)
 t.sim=world;t.wants_realm=true;t.realm_build=3257;t.hosting=true;t.running=true;t.joined=true
 t.enter_world();t.yaw=-PI/2.;t.distance=8.
 for i in range(4):
  world.step();snap();g.clock+=.05;t.render(.05)
 for e in world.zones[0].foes.values():
  if e.get("chapter",-1)==0 and e.get("site",-1)==0 and t.foe_art.has(e.id):eid=e.id;break
 if eid<0:quit(4);return
 await process_frame
 await RenderingServer.frame_post_draw
 var ready=FileAccess.open(out+"/ready",FileAccess.WRITE);ready.store_string("ready");ready.close()
 print("READY_CAPTURE actual native scene ",RenderingServer.get_video_adapter_name())
 while not FileAccess.file_exists(out+"/go"):await process_frame
 start=Time.get_ticks_msec()
 var last:int=start
 var initial_tick:int=world.tick
 var accum:=0.
 var render_count=0
 event("staged pre-fight",str(world.players[1].p))
 while Time.get_ticks_msec()-start<42000:
  await process_frame
  var now:int=Time.get_ticks_msec()
  var dt:float=float(now-last)/1000.;last=now
  if dt<=0.:continue
  accum+=dt
  if accum>=.05:pilot(now-start)
  while accum>=.05:
   world.step();snap();accum-=.05
  g.clock+=dt;t.render(dt);render_count+=1
  var p:Dictionary=world.players[1]
  var foe:Dictionary=world.zones[0].foes.get(eid,{})
  var driver="absent"
  if t.foe_art.has(eid) and t.foe_art[eid].has_meta("shore_rake_driver"):driver=t.foe_art[eid].get_meta("shore_rake_driver").status
  rows.append({"wall":float(now-start)/1000.,"dt":dt,"tick":world.tick,"player":str(p.p),"hp":p.hp,"enemyhp":foe.get("hp",-1),"cast":foe.get("cast",{}).get("kind",""),"release":foe.get("motion_release",{}).get("kind",""),"driver":driver,"target":t.target_id,"action":p.action,"action_id":p.action_id,"dodge":p.dodge})
  if p.hp!=last_hp:event("player HP",p.hp);last_hp=p.hp
  if foe.get("hp",-1)!=last_enemy_hp:event("enemy HP",foe.get("hp",-1));last_enemy_hp=foe.get("hp",-1)
  if foe.get("cast",{}).get("kind","")!=last_cast:event("cast",foe.get("cast",{}).get("kind",""));last_cast=foe.get("cast",{}).get("kind","")
  if t.target_id!=last_target:event("selected",t.target_id);last_target=t.target_id
 walking(false);t.send_move(Vector2.ZERO);world.step();snap();t.render(.05)
 var cold=Store.new()
 var durable=cold.open("user://r06-shade-realtime-v17.json") and cold.profiles==ledger.profiles
 var f=FileAccess.open(out+"/realtime-report.json",FileAccess.WRITE)
 f.store_string(JSON.stringify({"scope":"actual native isolated staged first combat, actual 20Hz authority compact snapshots; real wall-clock, scripted input; Linux llvmpipe, no physical Windows or WAN","baseline_build":3257,"runtime_hash":FileAccess.get_sha256(OS.get_environment("RO_RECOVERY")+"/source-wip/trial_runtime.gd"),"helper_hash":FileAccess.get_sha256(OS.get_environment("RO_RECOVERY")+"/source-wip/shorebound_rake_presentation.gd"),"renderer":RenderingServer.get_video_adapter_name(),"wall_seconds":float(Time.get_ticks_msec()-start)/1000.,"sim_ticks":world.tick-initial_tick,"render_frames":render_count,"cold_v17_identity":durable,"events":events,"frames":rows},"  "));f.close()
 print("REALTIME DONE ",render_count," frames ",world.tick-initial_tick," ticks")
 await process_frame
 await RenderingServer.frame_post_draw
 g.get_viewport().get_texture().get_image().save_png(out+"/realtime-final.png")
 quit(0 if durable else 6)
