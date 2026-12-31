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
var scenario=OS.get_environment("QA_CASE")
var foe_id=-1
var rig_meta={}
var before_entry={}
var soles={}
var input_local=Vector2.ZERO
var input_peer=Vector2.ZERO
var stock=scenario=="stock"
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
var gate_rows=[]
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
var zone:RefCounted
var event_cursor:=0
var contact_samples=[]
var receipts=[]
var departures=[]
var posed={}
var pose_rows_log=[]
var geometry_cache={}
var tick_rows=[]
var departure_active:=false
var target_hp_before:=0.
var rig_binding={}
var trial_script:GDScript
func canonical(n:Node3D,p:Vector3,yaw:float)->Transform3D:
 var p3:=Vector3(p.x,t.realm_height(p),p.z)
 return Transform3D(Basis(Vector3.UP,yaw).scaled(n.global_basis.get_scale()),p3)
func observe_contact(p:Dictionary,e:Dictionary,age:int,seq:int):
 # Source-time rig query, diagnostic ONLY. Both authority roots are live,
 # exactly at this actual action slot; prior rendered pose is NOT server
 # authority. Never return or feed hit permission.
 var a:Node3D=t.player_art.get(p.id)
 var n:Node3D=t.foe_art.get(e.id)
 if not is_instance_valid(a) or not is_instance_valid(n):
  contact_samples.append({"tick":zone.tick,"id":p.id,"error":"missing bound node"});return
 var b:Skeleton3D=a.bones
 var rig=n.get_node_or_null("EncounterRig")
 if rig==null or a.pose==null:
  contact_samples.append({"tick":zone.tick,"id":p.id,"error":"missing rig/pose"});return
 var hand:=b.find_bone("Hand.R")
 if not rig_binding.has(p.id):
  rig_binding[p.id]={"avatar_scene":a.body.scene_file_path,"review":a.get_meta("review_key"),"bones":b.get_bone_count(),"hand_bone":hand,"weapon_choice":a.equipped.y,"mount":[v(a.pose.mount.basis.x),v(a.pose.mount.basis.y),v(a.pose.mount.basis.z),v(a.pose.mount.origin)],"enemy_scene":n.scene_file_path,"enemy_rig":str(n.get_path_to(rig)),"target_profile":e.profile.id,"chapter":e.chapter,"site":e.site,"guide_blade_local":[[0,.19,0],[0,.93,0]]}
 var stored=[]
 for i in range(b.get_bone_count()):stored.append(b.get_bone_pose(i))
 a.pose.call("_process_modification");b.force_update_all_bone_transforms()
 var avatar_map:=canonical(a,p.p,p.yaw)*a.global_transform.affine_inverse()
 var blade:Transform3D=avatar_map*b.global_transform*b.get_bone_global_pose(hand)*a.pose.mount
 var lo:Vector3=blade*Vector3(0,.19,0)
 var hi:Vector3=blade*Vector3(0,.93,0)
 var target_map:=canonical(n,e.p,e.yaw)*n.global_transform.affine_inverse()
 var hits=[]
 var evaluated:=0
 for m in rig.find_children("*","MeshInstance3D",true,false):
  if not m.is_visible_in_tree() or m.mesh==null or m.skin!=null:continue
  var transform:Transform3D=target_map*m.global_transform
  var inv:=transform.affine_inverse()
  var from:Vector3=inv*lo
  var end:Vector3=inv*hi
  var faces:PackedVector3Array=m.mesh.get_faces()
  evaluated+=1
  for j in range(0,faces.size(),3):
   var hit=Geometry3D.segment_intersects_triangle(from,end,faces[j],faces[j+1],faces[j+2])
   if hit!=null:
    hits.append({"part":str(n.get_path_to(m)),"point":v(transform*hit)});break
 for i in range(stored.size()):b.set_bone_pose(i,stored[i])
 b.force_update_all_bone_transforms()
 contact_samples.append({"tick":zone.tick,"prior_source_tick":accepted.get("tick",-1),"age":age,"id":p.id,"seq":seq,"target":e.id,"hp":e.hp,"p":v(p.p),"target_p":v(e.p),"player_yaw":p.yaw,"target_yaw":e.yaw,"pose_elapsed":a.pose.elapsed,"pose_duration":a.pose.duration,"blade":[v(lo),v(hi)],"rig_parts":evaluated,"segment_hits":hits,"range":p.p.distance_to(e.p),"authority_line_clear":zone.combat_line_clear(p.p,e.p),"authority_reachable":zone.foe_reachable(p.p,e,Sim.Target.reach(p.style,1)),"foe_cast_kind":e.get("cast",{}).get("kind",""),"foe_sequence":e.get("sequence",-1)})
func phase_events():
 while event_cursor<zone.r19_events.size():
  var ev:Dictionary=zone.r19_events[event_cursor]
  event_cursor+=1
  if not t.player_art.has(ev.id):continue
  var a=t.player_art[ev.id]
  if ev.event=="start":
   # Fixture-only local and replicated presentation experiment. No new net
   # event or production on_action path; stock hit serial is unchanged.
   a.pose.trigger(0,1,1000000+ev.seq,a.equipped.y)
   posed[ev.id]=true
  if ev.event=="cancel" and ev.reason!="accepted_competing_action":
   # Let the already started stock movement pose finish naturally.
   pass
func render_tick():
 for sub in range(3):
  t.last_snapshot_age=float(sub)*RENDER_DT
  g.clock+=RENDER_DT;t.render(RENDER_DT)
  for id in [1,2,3]:
   if not t.player_art.has(id) or not accepted.players.has(id):continue
   var a=t.player_art[id]
   a.set_process(false);a.move_pose(RENDER_DT);a.anim.advance(RENDER_DT);a.bones.force_update_all_bone_transforms()
   if sub==2 and (posed.has(id) or stock):
    pose_rows_log.append({"tick":accepted.tick,"id":id,"pose_skill":a.pose.skill,"elapsed":a.pose.elapsed,"duration":a.pose.duration,"clip":a.anim.current_animation,"speed":a.speed,"serial":a.pose.previous_action,"actual_action":accepted.players[id].action,"actual_serial":accepted.players[id].action_id,"p":v(accepted.players[id].p),"display":v(a.position)})
func step(dir2:=Vector2.INF):
 var dir=t.player_move()
 input_local=dir;t.send_move(dir)
 var remote=dir if peer_active else Vector2.ZERO
 if dir2.is_finite():remote=dir2
 input_peer=remote
 if world.players.has(2):
  peer_seq+=1;need(world.movement(2,peer_seq,remote),"peer input accepted")
 var prior=at_home_foe().duplicate(true)
 var before=prior.get("hp",-1.)
 world.step()
 if not stock:phase_events()
 var e=at_home_foe()
 var pr=[]
 for p in world.players.values():
  var rlist=[]
  for rec in p.get("combat_receipts",[]):
   var r=Sim.Report.read(rec)
   rlist.append(r);receipts.append({"tick":world.tick,"id":p.id,"receipt":r})
  pr.append({"id":p.id,"p":v(p.p),"yaw":p.yaw,"move":[p.move.x,p.move.y],"hp":p.hp,"action_id":p.action_id,"action":p.action,"last_action":p.last_action,"cooldown":p.basic,"dodge":p.dodge,"receipts":rlist})
 tick_rows.append({"tick":world.tick,"stage":stage,"foe_hp_before":before,"foe_hp":e.get("hp",-1.),"foe_prior_p":v(prior.p) if not prior.is_empty() else [],"foe_cast":e.get("cast",{}).get("kind",""),"foe_sequence":e.get("sequence",-1),"foe_p":v(e.p) if not e.is_empty() else [],"actors":pr})
 snap();render_tick();phase_index+=1
func mark(name:String):
 stage=name;phase_index=0
func hold(name:String,codes:Array,ticks:int,dir2:=Vector2.INF):
 mark(name);keys(codes)
 for j in range(ticks):step(dir2)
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
func run():
 var path="user://r19-phase-"+scenario+"-v17.json"
 trial_script=GDScript.new()
 trial_script.source_code=FileAccess.get_file_as_string(OS.get_environment("QA_SIM_SOURCE"))
 if trial_script.reload()!=OK:quit(10);return
 zone=trial_script.new()
 zone.realm=true;zone.managed=true;zone.capacity=Sim.REALM_CAPACITY;zone.phase="outpost"
 zone.realm_travel=world.request_travel;zone.realm_recall=world.request_recall;zone.realm_hearthway=world.request_hearthway
 world.zones[0]=zone
 need(not zone.r19_phase_enabled,"experiment defaults OFF")
 if not stock:
  zone.r19_phase_enabled=true
  zone.r19_contact_observer=observe_contact
 if not Store.atomic_json(path,{"version":17,"profiles":{}}) or not ledger.open(path):quit(2);return
 for id in [1,2]:
  var h=ledger.create("Motion QA "+str(id),0,0)
  hashes[id]=h.hash
  if not world.add_player(id,"Motion QA "+str(id),0,0):quit(3);return
  world.apply_profile(world.players[id],h.profile);world.players[id].regional_quests=true
 world.realm_transact=tx
 var home=Story.home(0,0)
 # Explicit fixture placement once; both approach under unmodified actual input.
 world.players[1].p=home+Vector3(-8.5,0,-1.1)
 world.players[2].p=home+Vector3(-8.5,0,1.1)
 g=FixtureGame.new();root.add_child(g)
 t=FixtureRuntime.new(g);g.trial=t;g.add_child(t)
 t.sim=world;t.wants_realm=true;t.realm_build=3257;t.hosting=true;t.running=true;t.joined=true
 t.enter_world();t.distance=10.;t.yaw=-PI/2.
 hold("seeded_idle",[],15,Vector2.ZERO)
 var e=at_home_foe()
 need(not e.is_empty(),"real first enemy exists")
 if e.is_empty():quit(4);return
 foe_id=int(e.id)
 event("first enemy",{"id":foe_id,"p":v(e.p),"hp":e.hp,"home":v(home)})
 mark("approach")
 for j in range(100):
  e=at_home_foe()
  if e.is_empty():break
  var d:Vector3=e.p-world.players[1].p
  var dr:Vector3=e.p-world.players[2].p
  if d.length()<2.65 and dr.length()<2.75:break
  t.yaw=atan2(-d.x,-d.z);keys([KEY_W] if d.length()>2.15 else [])
  var peer_dir:=Vector2(dr.x,dr.z).normalized() if dr.length()>2.15 else Vector2.ZERO
  step(peer_dir)
 e=at_home_foe()
 if e.is_empty():quit(5);return
 # Actual target selection on local player. Peer uses its own targeted intent.
 var got=pick(e)
 event("target selection",{"expected":foe_id,"selected":got})
 need(got==foe_id,"actual projected click selects first enemy")
 # Preserve moving predecessor before yaw changes: one fresh direction-facing input
 # toward each target, then lateral travel on action tick.
 mark("predecessor")
 var d:Vector3=e.p-world.players[1].p
 var dr:Vector3=e.p-world.players[2].p
 t.yaw=atan2(-d.x,-d.z)
 keys([KEY_W]);step(Vector2(dr.x,dr.z).normalized())
 var prev1=int(world.players[1].action_id)
 var prev2=int(world.players[2].action_id)
 var hp0=foe_hp()
 var dr2:Vector3=e.p-world.players[2].p
 var peer_lateral=Vector2(-dr2.z,dr2.x).normalized()
 keys([KEY_A]);mark("basic")
 if scenario=="pursuit":
  # Let the previous original guardian wind-up complete without either
  # player hit, then enter the normal chase with voluntary lateral reversal.
  hold("unhit_guardian_windup",[KEY_A],10,peer_lateral)
  hold("unhit_turn_back",[KEY_D],5,-peer_lateral)
  e=at_home_foe()
  hp0=foe_hp()
  mark("pursuit_basic")
  peer_lateral=-peer_lateral
 target_hp_before=hp0
 # Both real input paths: local selected Basic via existing runtime, remote
 # bounded targeted action via World. Explicit attacker/target selection.
 t.send_action(1)
 peer_action_seq+=1
 var code=Sim.Target.encode(1,foe_id)
 need(world.action(2,peer_action_seq,code),"peer initial intent")
 need(not world.action(2,peer_action_seq,code),"duplicate queued seq rejected")
 need(not world.action(1,t.action_seq,code),"local duplicate queued seq rejected")
 step(peer_lateral)
 if stock:
  need(foe_hp()<hp0,"default OFF original actual damage")
 else:
  need(foe_hp()==hp0 and world.players[1].action_id==prev1 and world.players[2].action_id==prev2,"no HP or hit serial at start")
  need(zone.r19_reservations.size()==2,"both phase starts")
  need(not world.action(2,peer_action_seq,code),"stale seq after start rejected")
  peer_action_seq+=1
  need(world.action(2,peer_action_seq,code),"new competing Basic queued for bounded rejection")
  t.send_action(1)
 if scenario=="continuation":
  hold("continuous_left_3sec",[KEY_A],60,peer_lateral)
  hold("natural_stop_between",[],5,Vector2.ZERO)
  hold("turn_right_3sec",[KEY_D],60,-peer_lateral)
 elif scenario=="interrupt":
  step(peer_lateral)
  keys([KEY_S]);tap(KEY_SHIFT);keys([])
  peer_action_seq+=1
  need(world.action(2,peer_action_seq,Sim.CombatInput.dodge_code(-peer_lateral)),"peer intentional dodge queued")
  hold("dodge_interrupt",[],20,Vector2.ZERO)
  need(world.players[1].action_id==prev1+1 and world.players[1].action==4,"local actual dodge")
  need(world.players[2].action_id==prev2+1 and world.players[2].action==4,"peer actual dodge")
 elif scenario=="depart":
  step(peer_lateral)
  world.remove_player(2)
  need(not zone.r19_reservations.has(2),"departure retires reservation")
  need(not world.action(2,peer_action_seq+1,code),"departed id cannot replay")
  hold("after_departure",[],15,Vector2.ZERO)
  need(world.add_player(3,"Motion QA 2",0,0),"isolated new peer admission")
  hashes[3]=hashes[2];world.apply_profile(world.players[3],ledger.profiles[hashes[3]])
  need(not zone.r19_reservations.has(3),"no reservation in resumed profile")
  departures.append({"old_id":2,"new_id":3,"new_serial":world.players[3].action_id,"new_cooldown":world.players[3].basic})
 else:
  hold("natural_stop",[],24,Vector2.ZERO)
 hold("release_to_idle",[],30,Vector2.ZERO)
 if not stock:
  need(foe_hp()==hp0,"no cancellation damage")
  need(receipts.is_empty(),"no fake stock hit receipt")
  need(zone.r19_reservations.is_empty(),"all reservations recovered or departed")
  for id in [1,2]:
   if world.players.has(id):
    var a=t.player_art[id]
    need(a.pose.elapsed>=a.pose.duration and a.anim.current_animation=="Idle","complete source-time idle recovery "+str(id))
  var starts=zone.r19_events.filter(func(e):return e.event=="start")
  var cancels=zone.r19_events.filter(func(e):return e.event=="cancel")
  need(starts.size()==2 and cancels.size()==2,"exactly one start/cancel per actor")
  need(zone.r19_events.filter(func(e):return e.event=="rejected").size()==2,"both new Basic blocked during reservation")
  if scenario=="interrupt":need(cancels.all(func(e):return e.reason=="accepted_competing_action"),"both accepted dodge cancels")
 var cold=Store.new()
 var durable=cold.open(path) and cold.profiles==ledger.profiles
 need(durable,"cold v17 ledger identity")
 var f=FileAccess.open(out+"/report.json",FileAccess.WRITE)
 f.store_string(JSON.stringify({"scope":"isolated headless 20Hz authority/60Hz source-time exact mounted frozen3257+R13; diagnostic stock source poses only; no graphical target or WAN","scenario":scenario,"experiment_sha":FileAccess.get_sha256(OS.get_environment("QA_SIM_SOURCE")),"fixture_sha":FileAccess.get_sha256(OS.get_environment("RO_QA_SCRIPT")),"rig_binding":rig_binding,"stock_default_off":stock,"cold_v17":durable,"failures":failures,"events":zone.r19_events,"contact_observations":contact_samples,"combat_receipts":receipts,"departures":departures,"ticks":tick_rows,"pose":pose_rows_log,"target_hp_before":hp0,"target_hp_after":foe_hp()}));f.close()
 print("R19 result ",scenario," events=",zone.r19_events.size()," contacts=",contact_samples.size()," actual receipts=",receipts.size()," failures=",failures)
 t.running=false;quit(0 if failures.is_empty() else 6)
