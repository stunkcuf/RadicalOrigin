extends SceneTree
const Game=preload("res://game.gd")
const Runtime=preload("res://trial_runtime.gd")
const World=preload("res://realm_world.gd")
const Store=preload("res://realm_store.gd")
const Story=preload("res://realm_story.gd")
const Protocol=preload("res://trial_protocol.gd")
const Sim=preload("res://trial_sim.gd")
const Atlas=preload("res://realm_atlas.gd")
const Receipt=preload("res://realm_locomotion_receipt.gd")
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
var stock=OS.get_environment("QA_BASELINE")=="1"
var rows=[]
var events=[]
var failures=[]
var stage=""
var peer_seq=0
var peer_action_seq=0
var phase_index=0
var peer_active=true
var last_hp={}
var last_action={}
var accepted={}
var previous_display={}
var mover_id=1
const SIM_DT=.05
const RENDER_DT=1./60.
const INPUT_KEYS=[KEY_W,KEY_A,KEY_S,KEY_D]
const DIRS=[["W",[KEY_W],Vector2(0,-1)],["S",[KEY_S],Vector2(0,1)],["A",[KEY_A],Vector2(-1,0)],["D",[KEY_D],Vector2(1,0)],["WA",[KEY_W,KEY_A],Vector2(-1,-1)],["SD",[KEY_S,KEY_D],Vector2(1,1)],["WD",[KEY_W,KEY_D],Vector2(1,-1)],["SA",[KEY_S,KEY_A],Vector2(-1,1)]]
func _initialize():call_deferred("run")
func v(p:Vector3)->Array:return [p.x,p.y,p.z]
func need(ok:bool,msg:String):
 if not ok:failures.append(msg);push_error(msg)
func event(kind:String,detail):
 events.append({"tick":world.tick,"stage":stage,"kind":kind,"detail":detail});print("EVENT ",JSON.stringify(events.back()))
func tx(id:int,op:String)->Dictionary:return ledger.transact(hashes[id],op) if hashes.has(id) else {}
func key(code:int,down:bool):
 var e=InputEventKey.new();e.keycode=code;e.physical_keycode=code;e.pressed=down
 if code in INPUT_KEYS:Input.parse_input_event(e);Input.flush_buffered_events()
 else:t.input_event(e)
func tap(code:int):key(code,true);key(code,false)
func keys(codes:Array):
 for k in INPUT_KEYS:key(k,k in codes)

# Same accepted packet used for the bound local PAX and the remote PAX.
# The peer is an isolated authority actor, not an actual second Windows home.
func snap():
 var f=world.snapshot_for(1)
 f.story=world.players[1].story.duplicate()
 var d=Protocol.decode(Protocol.encode(f,true),true,true)
 need(not d.is_empty(),"exact compact recipient decode")
 if d.is_empty():return
 for k in ["story","chart","broad","provinces","towns","camp_hearths"]:d[k]=f[k]
 accepted=d.duplicate(true)
 t.receive_local(d)
func render_tick():
 # Real bound avatar runtime at deterministic 20Hz receipt / 60Hz source time.
 # Headless only; no assertion about real frame rate or playback.
 for sub in range(3):
  t.last_snapshot_age=float(sub)*RENDER_DT
  g.clock+=RENDER_DT;t.render(RENDER_DT)
  for id in [1,2]:
   if not t.player_art.has(id):continue
   var a=t.player_art[id]
   a.set_process(false)
   a.move_pose(RENDER_DT);a.anim.advance(RENDER_DT);a.bones.force_update_all_bone_transforms()
   var p=accepted.players[id]
   var m={"valid":false,"family":"stock","reason":"legacy","speed":0.,"velocity":Vector3.ZERO,"relative":Vector3.ZERO,"alignment":0.}
   var using=false
   if not stock and a.motion_receipt!=null:
    m=a.motion_receipt.diagnostic();using=a.using_accepted_motion
   var measured=0.
   if previous_display.has(id):
    var delta:Vector3=a.position-previous_display[id]
    measured=Vector2(delta.x,delta.z).length()/RENDER_DT
   previous_display[id]=a.position
   var d=a.get_meta("dodge_display").diagnostic()
   rows.append({"stage":stage,"index":phase_index,"tick":accepted.tick,"sub":sub,"id":id,"local":id==1,"p":v(p.p),"yaw":p.yaw,"hp":p.hp,"action":p.action,"serial":p.action_id,"basic":p.basic,"power":p.power,"atlas":p.atlas,"display":v(a.position),"display_yaw":a.rotation.y,"display_step_speed":measured,"speed":a.speed,"clip":a.anim.current_animation,"rate":a.anim.speed_scale,"pose_skill":a.pose.skill,"pose_elapsed":a.pose.elapsed,"pose_duration":a.pose.duration,"valid":m.valid,"family":m.family,"reason":m.reason,"accepted_speed":m.speed,"velocity":v(m.velocity),"relative":v(m.relative),"alignment":m.alignment,"using_receipt":using,"dodge_active":d.active_serial,"dodge_reason":d.reason,"rig_bones":a.bones.get_bone_count(),"rig_meshes":a.meshes.size()})
func step(dir2:=Vector2.INF):
 var dir=t.player_move()
 t.send_move(dir)
 peer_seq+=1
 var remote=dir if peer_active else Vector2.ZERO
 if dir2.is_finite():remote=dir2
 need(world.movement(2,peer_seq,remote),"peer input accepted")
 world.step();snap();render_tick()
 phase_index+=1
 for id in [1,2]:
  var p=world.players[id]
  if last_hp.get(id,-1.)!=p.hp:
   last_hp[id]=p.hp;event("hero hp",{"id":id,"hp":p.hp})
  if last_action.get(id,-1)!=p.action_id:
   last_action[id]=p.action_id;event("action receipt",{"id":id,"serial":p.action_id,"action":p.action,"p":v(p.p),"yaw":p.yaw,"fx":v(p.fx),"basic":p.basic})
func mark(name:String):
 stage=name;phase_index=0
 event("stage",{"p1":v(world.players[1].p),"p2":v(world.players[2].p),"yaw":t.yaw})
func hold(name:String,codes:Array,ticks:int,dir2:=Vector2.INF):
 mark(name);keys(codes)
 for j in range(ticks):step(dir2)

# Choose a clear existing flat movement envelope using the exact static
# geometry, never deleting blockers or suppressing living enemies.
func clear_envelope(at:Vector3,yaw:float)->bool:
 for spec in DIRS:
  var di:Vector2=spec[2]
  var delta:=Vector3(di.x,0,di.y).normalized().rotated(Vector3.UP,yaw)*Atlas.speed(Atlas.COMPLETE)*SIM_DT
  for offset in [Vector3.ZERO,Vector3(0,0,4.5)]:
   var p:Vector3=at+offset
   for j in range(65):
    if Sim.Land.Wild.River.force(p)>0.:return false
    var next=Sim.static_walk(p,delta,"outpost",.55)
    if next.distance_to(p+delta)>.001:return false
    p=next
 return true
func safe_pad(yaw:float)->Vector3:
 for x in [80.,90.,100.,110.,70.,60.,50.]:
  for z in [28.,18.,38.,8.,48.,58.,-2.]:
   var p=Vector3(x,0,z)
   if clear_envelope(p,yaw):return p
 return Vector3.INF
func at_home_foe()->Dictionary:
 for e in world.zones[0].foes.values():
  if e.get("chapter",-1)==0 and e.get("site",-1)==0:return e
 return {}
func foe_hp()->float:return float(at_home_foe().get("hp",0.))
func pick(e:Dictionary)->int:
 if e.is_empty() or not t.foe_art.has(e.id):return 0
 var node:Node3D=t.foe_art[e.id]
 var a=g.cam.unproject_position(node.global_position+Vector3.UP*.2)
 var b=g.cam.unproject_position(node.to_global(Vector3.UP*float(t.frame.foes[e.id].profile.plate)))
 return t.click_target((a+b)*.5)
func guard_probe():
 # Source unit scenarios supplement actual authoritative receipt traces.
 var r=Receipt.new()
 var p={"p":Vector3(1,0,1),"yaw":0.,"action_id":0,"action":0,"hp":100.,"travel_lock":0.,"atlas":0}
 r.observe(p,1,"outpost",false,SIM_DT,false)
 need(not r.valid,"cold guard")
 p.p.z-=.28;r.observe(p,2,"outpost",false,SIM_DT,false)
 need(r.valid and r.family=="forward" and absf(r.speed-5.6)<.001,"fresh forward guard")
 for k in range(10):r.observe(p,2,"outpost",false,.02,false)
 need(not r.valid,"repeat guard")
 p.p.z-=.28;r.observe(p,4,"outpost",false,SIM_DT,false)
 need(not r.valid,"packet gap")
 p.p.z-=.28;r.observe(p,5,"outpost",false,SIM_DT,false)
 need(r.valid,"fresh recovery")
 p.action_id=1;p.action=4;p.p.z-=3.8;r.observe(p,6,"outpost",false,SIM_DT,true)
 need(not r.valid,"dodge no gait")
 p.action_id=2;p.action=1;p.p.z-=.28;p.yaw=PI/2.;r.observe(p,7,"outpost",false,SIM_DT,false)
 need(not r.valid,"new attack face")
 p.p.z-=.28;r.observe(p,8,"outpost",false,SIM_DT,false)
 need(r.valid and r.family=="variable","different facing")
 p.travel_lock=1.;r.observe(p,9,"outpost",false,SIM_DT,false)
 need(not r.valid and r.prior.is_empty(),"travel")
 p.travel_lock=0.;r.observe(p,10,"outpost",false,SIM_DT,false)
 p.p.z-=.28;r.observe(p,11,"outpost",true,SIM_DT,false)
 need(not r.valid and r.prior.is_empty(),"stale")
 p.hp=0.;r.observe(p,12,"outpost",false,SIM_DT,false)
 need(not r.valid,"down")
 event("guard probes complete",{"failures":failures.duplicate()})
func run():
 var path="user://r07-motion-v17.json"
 if not Store.atomic_json(path,{"version":17,"profiles":{}}) or not ledger.open(path):quit(2);return
 for id in [1,2]:
  var h=ledger.create("Motion QA "+str(id),0,0)
  hashes[id]=h.hash
  if not world.add_player(id,"Motion QA "+str(id),0,0):quit(3);return
  world.apply_profile(world.players[id],h.profile);world.players[id].regional_quests=true
 world.realm_transact=tx
 var camera_yaw=.68
 var pad=safe_pad(camera_yaw)
 if not pad.is_finite():quit(4);return
 world.players[1].p=pad
 world.players[2].p=pad+Vector3(0,0,4.5)
 g=FixtureGame.new();root.add_child(g)
 t=FixtureRuntime.new(g);g.trial=t;g.add_child(t)
 t.sim=world;t.wants_realm=true;t.realm_build=3257;t.hosting=true;t.running=true;t.joined=true
 t.enter_world();t.yaw=camera_yaw;t.distance=10.
 event("staged clear existing envelope",{"pos":v(pad),"peer_offset":[0,0,4.5],"camera_yaw":camera_yaw})
 hold("fresh_idle",[],15)
 for spec in DIRS:
  hold("fresh_"+spec[0],spec[1],65)
  hold("fresh_stop_"+spec[0],[],15)
 # Deliberate continuous direction changes, distinct from individually held
 # cardinal/diagonal slices, with actual 20Hz input and rotation.
 hold("turn_W",[KEY_W],20)
 hold("turn_D",[KEY_D],20)
 hold("turn_S",[KEY_S],20)
 hold("turn_A",[KEY_A],20)
 hold("turn_stop",[],15)
 # This is an explicit isolated progressed fixture, not an earned Atlas claim.
 for id in [1,2]:world.players[id].atlas=Atlas.COMPLETE
 hold("atlas_setup",[],15)
 hold("atlas_W",[KEY_W],65)
 hold("atlas_stop",[],15)
 hold("atlas_S",[KEY_S],65)
 hold("atlas_stop2",[],15)
 # A single staged first guardian trial. Preserve spawn/attack/HP/cooldown rules;
 # no enemy teleport, damage override, or live state. Test target selection
 # and complete actual local/remote basic action and a moving action receipt.
 peer_active=false
 var home=Story.home(0,0)
 world.players[1].p=home+Vector3(-6.8,0,0)
 world.players[2].p=home+Vector3(-6.8,0,3.)
 for id in [1,2]:world.players[id].atlas=0
 t.yaw=-PI/2.
 hold("first_fight_staged",[],15)
 var e=at_home_foe()
 need(not e.is_empty(),"first actual enemy exists")
 if e.is_empty():quit(5);return
 var id=int(e.id)
 var got=pick(e)
 event("click first guardian",{"expected":id,"selected":got,"hp":e.hp})
 need(got==id,"projected target selection")
 # Target remains selected during lateral movement; accepted body faces travel.
 hold("target_A",[KEY_A],65)
 hold("target_stop",[],15)
 e=at_home_foe()
 if not e.is_empty():
  event("after target movement",{"selected":t.target_id,"enemy":e.id,"hero":v(world.players[1].p),"enemy_p":v(e.p)})
 # Approach via actual input, not teleport. Keep peer within local zone but
 # use its own movement intent, not client-side root modifications.
 mark("first_fight_approach")
 for j in range(160):
  e=at_home_foe()
  if e.is_empty():break
  var d:Vector3=e.p-world.players[1].p
  var dr:Vector3=e.p-world.players[2].p
  if d.length()<2.7 and dr.length()<2.7:break
  t.yaw=atan2(-d.x,-d.z);keys([KEY_W] if d.length()>2.45 else [])
  var peer_dir:=Vector2(dr.x,dr.z).normalized() if dr.length()>2.45 else Vector2.ZERO
  step(peer_dir)
 hold("attack_ready",[],5)
 e=at_home_foe()
 if not e.is_empty():
  if t.target_id!=int(e.id):pick(e)
  mark("local_basic_complete")
  var pre=world.players[1].action_id
  var hp=e.hp
  tap(KEY_1)
  for j in range(22):step()
  event("local basic outcome",{"before":pre,"after":world.players[1].action_id,"enemy_hp_before":hp,"enemy_hp_after":foe_hp(),"hero_hp":world.players[1].hp})
  need(world.players[1].action_id>pre,"actual local accepted basic")
  e=at_home_foe()
 if not e.is_empty():
  mark("remote_basic_complete")
  var pre=world.players[2].action_id
  var hp=e.hp
  peer_action_seq+=1
  need(world.action(2,peer_action_seq,Sim.Target.encode(1,int(e.id))),"remote scripted basic queued")
  for j in range(22):step()
  event("peer basic outcome",{"before":pre,"after":world.players[2].action_id,"enemy_hp_before":hp,"enemy_hp_after":foe_hp(),"peer_hp":world.players[2].hp})
  need(world.players[2].action_id>pre,"actual remote accepted basic")
  e=at_home_foe()
 # One accepted targeted action while moving, then complete recovery and stop.
 # Actual yaw on action tick is the foe direction; next tick faces held motion.
 if not e.is_empty() and world.players[1].hp>0:
  mark("moving_basic")
  var before=world.players[1].action_id
  t.yaw=atan2(-(e.p-world.players[1].p).x,-(e.p-world.players[1].p).z)
  keys([KEY_A]);tap(KEY_1);step();step()
  keys([])
  for j in range(20):step()
  event("moving basic outcome",{"before":before,"after":world.players[1].action_id})
  # Cooldown may reject; report actual outcome instead of forging an action.
 # Full existing accepted dodge and recovery only, not an authored R1 mount.
 if world.players[1].hp>0:
  mark("accepted_dodge_and_recovery");keys([KEY_S]);tap(KEY_SHIFT);keys([])
  for j in range(20):step()
 keys([])
 # Actual dropped receive and stale view: no movement/control trick, only
 # observe after unrendered authority steps, preserving original simulation.
 mark("gap_guard")
 for j in range(3):world.step()
 snap();render_tick()
 hold("gap_recover",[],4)
 if not stock:guard_probe()
 var cold=Store.new()
 var durable=cold.open(path) and cold.profiles==ledger.profiles
 need(durable,"cold v17 ledger identity")
 var f=FileAccess.open(out+"/report.json",FileAccess.WRITE)
 f.store_string(JSON.stringify({"scope":"exact mounted 3257+R06 C/B+R07 with original bound PAX, headless deterministic 20Hz receipts/60Hz source-time display, no footage/physical performance or WAN proof, no Art R1 import","stock":stock,"runtime_sha":FileAccess.get_sha256(OS.get_environment("RO_RECOVERY")+"/source-wip/trial_runtime.gd"),"avatar_sha":FileAccess.get_sha256(OS.get_environment("RO_RECOVERY")+"/source-wip/realm_avatar.gd"),"cold_v17":durable,"failures":failures,"events":events,"rows":rows},"  "));f.close()
 print("MOTION QA COMPLETE stock=",stock," rows=",rows.size()," failures=",failures)
 t.running=false;quit(0 if failures.is_empty() else 6)
