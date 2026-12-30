extends SceneTree
const Game=preload("res://game.gd")
const Runtime=preload("res://trial_runtime.gd")
const World=preload("res://realm_world.gd")
const Store=preload("res://realm_store.gd")
const Story=preload("res://realm_story.gd")
const Protocol=preload("res://trial_protocol.gd")
const Sim=preload("res://trial_sim.gd")
const Report=Sim.Report
class FixtureGame extends Game:
 func _ready():
  rng.seed=1001;volume=0.;ui=CanvasLayer.new();add_child(ui)
 func _process(_dt):pass
class FixtureRuntime extends Runtime:
 func _ready():set_process(false)
 func local_id()->int:return 1
 var fx_events=[]
 func play_fx(p:Dictionary,n:Node3D):
  fx_events.append({"actor":int(p.id),"action":int(p.action),"serial":int(p.action_id),"tick":int(frame.tick),"clock":g.clock})
  super.play_fx(p,n)
var world=World.new()
var ledger=Store.new()
var hashes={}
var g:Node3D
var t:Node
var out=OS.get_environment("QA_SHOTS")
var scenario=OS.get_environment("QA_CASE")
var foe_id=-1
var rows=[]
var failures=[]
var peer_seq=0
var peer_action_seq=0
var last_decoded={}
var last_packet=[]
var last_hit_packet=PackedInt32Array()
var time_source=0.
var active=false
const DT=1./60.
const KEYS=[KEY_W,KEY_A,KEY_S,KEY_D]
func _initialize():call_deferred("run")
func need(ok:bool,msg:String):
 if not ok:failures.append(msg);push_error(msg)
func v(p:Vector3)->Array:return [p.x,p.y,p.z]
func key(code:int,down:bool):
 var e=InputEventKey.new();e.keycode=code;e.physical_keycode=code;e.pressed=down
 if code in KEYS:Input.parse_input_event(e);Input.flush_buffered_events()
 else:t.input_event(e)
func tap(k:int):key(k,true);key(k,false)
func keys(codes:Array):
 for k in KEYS:key(k,k in codes)
func tx(id:int,op:String)->Dictionary:return ledger.transact(hashes[id],op) if hashes.has(id) else {}
func find_foe()->Dictionary:
 for e in world.zones[0].foes.values():
  if e.get("chapter",-1)==0 and e.get("site",-1)==0:return e
 return {}
func brief(p:Dictionary)->Dictionary:
 if p.is_empty():return {}
 var r={}
 for k in ["id","last_action","action_id","action","basic","power","dodge","travel_lock","hp","hits","yaw","combat_sequence","queued"]:
  if p.has(k):r[k]=p[k].duplicate(true) if p[k] is Array or p[k] is Dictionary else p[k]
 for k in ["p","fx"]:
  if p.has(k):r[k]=v(p[k])
 return r
func enemy_hp(d:Dictionary)->float:return float(d.get("foes",{}).get(foe_id,{}).get("hp",-1))
func decoded_actors(d:Dictionary)->Dictionary:
 return {"1":brief(d.get("players",{}).get(1,{})),"2":brief(d.get("players",{}).get(2,{})),"hp":enemy_hp(d),"tick":d.get("tick",-1)}
func actor_pose(id:int)->Dictionary:
 if not t.player_art.has(id):return {}
 var n=t.player_art[id]
 return {"serial":n.get_meta("action_id",-1),"pose_serial":n.pose.previous_action,"skill":n.pose.skill,"elapsed":n.pose.elapsed,"duration":n.pose.duration,"clip":n.anim.current_animation,"display":v(n.position),"display_yaw":n.rotation.y,"speed":n.speed}
func combat_controller()->Dictionary:
 var result={}
 for k in ["held_key","queued_skill","queued_context","queued_until","held_context"]:
  var props=t.combat_input.get_property_list()
  if props.any(func(d):return d.name==k):result[k]=t.combat_input.get(k)
 return result
func logged(label:String,extra:Dictionary={}):
 if not active:return
 var own=world.players[1];var peer=world.players[2]
 var e=find_foe()
 var target_view=t.foe_art.get(foe_id)
 var enemy_visual={}
 if is_instance_valid(target_view):
  for k in ["prior_hp","feedback_hp","hp","last_hp"]:
   if target_view.has_meta(k):enemy_visual[k]=target_view.get_meta(k)
 var row={"label":label,"authority_tick":world.tick,"source_time":time_source,"render_clock":g.clock,"world":{"1":brief(own),"2":brief(peer),"hp":e.get("hp",-1)},"frame":decoded_actors(t.frame),"controller":combat_controller(),"client_seq":t.action_seq,"sent_tick":t.combat_sent_tick,"selected":t.target_id,"local_pose":actor_pose(1),"peer_pose":actor_pose(2),"private_report":t.last_combat_report.duplicate(true),"combat_notice":t.combat_notice,"fx_events":t.fx_events.duplicate(true),"enemy_visual_meta":enemy_visual,"extra":extra}
 rows.append(row)
func decode_for(id:int)->Dictionary:
 var f=world.snapshot_for(id)
 f.story=world.players[id].story.duplicate()
 var wire=Protocol.encode(f,true)
 var d=Protocol.decode(wire,true,true)
 for k in ["story","chart","broad","provinces","towns","camp_hearths"]:
  d[k]=f[k]
 return d
func packet_for(id:int)->Array:
 var raw:Array=world.players[id].get("combat_receipts",[]).duplicate(true)
 var out_=[]
 for packet in raw:out_.append({"decoded":Report.read(packet),"wire":Array(packet)})
 return out_
# Local input fixture uses a hosted queue, while receipt delivery must run
# the actual non-host receiver guard; temporarily switch role only for this
# synchronous receive_map call, with no network, tick, render or input inside.
func receive_report(packet:PackedInt32Array):
 var host=t.hosting
 t.hosting=false
 t.receive_map(packet)
 t.hosting=host
func deliver_receipts(id:int):
 for packet in world.players[id].get("combat_receipts",[]):
  if id==1:
   receive_report(packet)
   if int(Report.read(packet).get("result",-1))==Report.DAMAGE and last_hit_packet.is_empty():last_hit_packet=packet
  # Peer private report retained as actual packet, never routed to the local HUD.
 world.players[id].combat_receipts=[]
func render_one(sub:int):
 t.last_snapshot_age=float(sub)*DT
 g.clock+=DT;time_source+=DT;t.render(DT)
 for id in [1,2]:
  if not t.player_art.has(id):continue
  var a=t.player_art[id];a.set_process(false);a.move_pose(DT);a.anim.advance(DT);a.bones.force_update_all_bone_transforms()
 logged("rendered",{"sub":sub})
func snapshot_and_render(report_first:bool):
 var d=decode_for(1);var remote=decode_for(2)
 need(not d.is_empty() and not remote.is_empty(),"both compact recipient views")
 logged("encoded both recipients",{"recipient1":decoded_actors(d),"recipient2":decoded_actors(remote),"local_receipts":packet_for(1),"peer_receipts":packet_for(2)})
 if report_first:
  deliver_receipts(1);deliver_receipts(2);logged("private report delivered before snapshot")
 t.receive_local(d)
 logged("snapshot delivered (before render)")
 if not report_first:
  # Real dedicated server sends private report before snapshot, but different
  # transport channels have no cross-channel arrival guarantee. Diagnostic
  # alternative deliberately delivers the snapshot and first render first.
  render_one(0);deliver_receipts(1);deliver_receipts(2);logged("private report delivered after snapshot first render")
 else:render_one(0)
 render_one(1);render_one(2)
 last_decoded=d.duplicate(true)
func step(peer_dir:=Vector2.ZERO,report_first:=true):
 t.send_move(t.player_move())
 peer_seq+=1;need(world.movement(2,peer_seq,peer_dir),"peer movement")
 logged("before authority step")
 world.step()
 logged("after authority step")
 snapshot_and_render(report_first)
func pick(e:Dictionary)->int:
 var node:Node3D=t.foe_art[e.id]
 var a=g.cam.unproject_position(node.global_position+Vector3.UP*.2)
 var b=g.cam.unproject_position(node.to_global(Vector3.UP*float(t.frame.foes[e.id].profile.plate)))
 return t.click_target((a+b)*.5)
func peer_attack(skill:int)->bool:
 peer_action_seq+=1;return world.action(2,peer_action_seq,Sim.Target.encode(skill,foe_id))
func id_action(id:int)->int:return int(world.players[id].action_id)
func current_hp()->float:return float(find_foe().get("hp",-1))
func run():
 var file="user://r15-causal-"+scenario+"-v17.json"
 if not Store.atomic_json(file,{"version":17,"profiles":{}}) or not ledger.open(file):quit(2);return
 for id in [1,2]:
  var h=ledger.create("Causal QA "+str(id),0,0);hashes[id]=h.hash
  if not world.add_player(id,"Causal QA "+str(id),0,0):quit(3);return
  world.apply_profile(world.players[id],h.profile);world.players[id].regional_quests=true
 world.realm_transact=tx
 var home=Story.home(0,0)
 world.players[1].p=home+Vector3(-8.5,0,-1.1);world.players[2].p=home+Vector3(-8.5,0,1.1)
 g=FixtureGame.new();root.add_child(g)
 t=FixtureRuntime.new(g);g.trial=t;g.add_child(t)
 t.sim=world;t.wants_realm=true;t.realm_build=3257;t.hosting=true;t.running=true;t.joined=true;t.enter_world();t.distance=10.;t.yaw=-PI/2.
 keys([])
 for j in range(15):step()
 var e=find_foe();need(not e.is_empty(),"first guardian exists")
 if e.is_empty():quit(4);return
 foe_id=int(e.id)
 for j in range(100):
  e=find_foe()
  var d:Vector3=e.p-world.players[1].p
  var dr:Vector3=e.p-world.players[2].p
  if d.length()<2.65 and dr.length()<2.75:break
  t.yaw=atan2(-d.x,-d.z);keys([KEY_W] if d.length()>2.15 else [])
  step(Vector2(dr.x,dr.z).normalized() if dr.length()>2.15 else Vector2.ZERO)
 e=find_foe()
 need(pick(e)==foe_id,"actual click target")
 var d:Vector3=e.p-world.players[1].p
 var dr:Vector3=e.p-world.players[2].p
 t.yaw=atan2(-d.x,-d.z);keys([KEY_W]);active=true;step(Vector2(dr.x,dr.z).normalized())
 var before_tick=world.tick
 var hp0=current_hp()
 var dr2:Vector3=e.p-world.players[2].p
 var lateral=Vector2(-dr2.z,dr2.x).normalized()
 keys([KEY_A]);logged("before first key press")
 var old=last_decoded.duplicate(true)
 need(world.players[1].queued.is_empty() and world.players[2].queued.is_empty(),"prior queues empty")
 tap(KEY_1);logged("after local input/real send_action")
 need(world.players[1].queued.size()==1 and id_action(1)==0 and current_hp()==hp0,"local input queues; zero early hit")
 need(peer_attack(1),"peer first target intent");logged("after peer authority queue")
 if scenario=="reject":
  var b1=world.players[1].queued.duplicate();var b2=world.players[2].queued.duplicate()
  var x=world.action(1,t.action_seq,Sim.Target.encode(1,foe_id))
  var y=world.action(2,peer_action_seq,Sim.Target.encode(1,foe_id))
  need(not x and not y and world.players[1].queued==b1 and world.players[2].queued==b2,"duplicate sequence rejected before step")
  logged("duplicate input sequence rejected",{"local_accepted":x,"peer_accepted":y})
 step(lateral,scenario!="snapshot_first")
 need(world.tick==before_tick+1 and id_action(1)==1 and id_action(2)==1 and current_hp()==hp0-56.,"same next authority step double damage/serial")
 need(not last_hit_packet.is_empty() and t.last_combat_report.get("result",-1)==Report.DAMAGE and t.last_combat_report.get("damage",0)==28.,"local actual private damage report consumed")
 need(t.fx_events.any(func(r):return r.actor==1 and r.serial==1 and r.action==1) and t.fx_events.any(func(r):return r.actor==2 and r.serial==1 and r.action==1),"accepted local and peer FX on receipt render")
 logged("first accepted receipt settled")
 if scenario=="reject":
  var before_report=t.last_combat_report.duplicate(true)
  var tick_now=int(t.frame.tick);var current_notice=t.combat_notice
  t.receive_local(old);receive_report(last_hit_packet)
  need(int(t.frame.tick)==tick_now and t.last_combat_report==before_report and t.combat_notice==current_notice,"old frame and duplicate private report ignored")
  logged("old snapshot and duplicate report ignored")
  # Fresh local/peer press during cooldown: accepted queue is not a hit.
  tap(KEY_1);need(peer_attack(1),"peer fresh cooldown press queued");logged("fresh cooldown presses")
  step(lateral)
  need(id_action(1)==1 and id_action(2)==1 and current_hp()==hp0-56. and t.last_combat_report.result==Report.COOLDOWN,"cooldown no second damage or action serial")
  # Actual directional dodge away; then wait out Basic cooldown. No forced root.
  var away:Vector3=world.players[1].p-find_foe().p
  t.yaw=atan2(-away.x,-away.z);keys([KEY_W]);tap(KEY_SHIFT);keys([])
  logged("local actual Shift queued")
  step(Vector2.ZERO)
  need(id_action(1)==2 and world.players[1].action==4,"accepted dodge supersedes Basic")
  # Stay moving away to maintain actual out-of-range, no teleport.
  keys([KEY_W])
  for j in range(18):step(Vector2.ZERO)
  keys([])
  var foe=find_foe();var dist:float=world.players[1].p.distance_to(foe.p)
  var priorhp=current_hp();var serial=id_action(1)
  need(dist>Sim.Target.reach(0,1),"naturally out of Basic reach")
  # Still selected if within select range; otherwise actual targeted queue uses the
  # authority's target code directly, not a client-side pretend hit.
  if t.selected_target().is_empty():
   t.target_id=foe_id
  tap(KEY_1);logged("out-of-range actual local press",{"distance":dist,"reach":Sim.Target.reach(0,1)})
  step(Vector2.ZERO)
  need(id_action(1)==serial and current_hp()==priorhp and t.last_combat_report.result==Report.RANGE,"range denial no contact/damage/serial")
 elif scenario in ["buffer","buffer_send"]:
  keys([])
  # Wait until actual current Basic cooldown is inside the controller's near
  # ready window but nonzero. Use a signature with its own cooldown.
  tap(KEY_2);logged("first signature press")
  # Authority may have target at range; require actual cast only if result.
  step(Vector2.ZERO)
  var sig_serial=id_action(1)
  need(sig_serial==2,"first signature accepted")
  # Maintain target distance until cooldown close, without synthetic cooldown.
  # This may be interrupted by damage; move toward first guardian if needed.
  for j in range(160):
   if float(world.players[1].power)<=.18 and float(world.players[1].power)>.05:break
   var foe=find_foe()
   if foe.is_empty():break
   var dd:Vector3=foe.p-world.players[1].p
   t.yaw=atan2(-dd.x,-dd.z);keys([KEY_W] if dd.length()>2.6 else [])
   step(Vector2.ZERO)
   if world.players[1].hp<=0:break
  keys([])
  logged("before near-ready signature buffer")
  if world.players[1].hp>0 and not find_foe().is_empty():
   var seq=t.action_seq
   tap(KEY_2);logged("near-ready signature press")
   if t.combat_input.queued_skill==2:
    need(t.action_seq==seq,"buffer has no wire action")
    if scenario=="buffer":
     tap(KEY_X);logged("target clear cancels local buffered intent")
     need(t.combat_input.queued_skill==0 and t.action_seq==seq,"cancel clears buffer and sends nothing")
     for j in range(8):t.update_combat_input();step(Vector2.ZERO)
     need(id_action(1)==sig_serial,"cancelled buffer never accepted")
    else:
     for j in range(8):
      t.update_combat_input();logged("buffer poll")
      step(Vector2.ZERO)
      if t.action_seq>seq:break
     need(t.action_seq==seq+1 and id_action(1)==sig_serial+1,"buffer dispatched once and accepted")
     logged("buffer accepted once")
     # Render full signature recovery to idle below.
   else:need(false,"actual near-ready buffer not established")
  else:need(false,"signature fixture guardian/player unavailable")
 else:
  step(lateral,scenario!="snapshot_first")
  keys([])
  if scenario=="interrupt":
   keys([KEY_S]);tap(KEY_SHIFT);keys([])
   peer_action_seq+=1;need(world.action(2,peer_action_seq,Sim.CombatInput.dodge_code(-lateral)),"peer dodge")
   logged("both intentional dodge inputs queued")
   step(Vector2.ZERO)
   need(id_action(1)==2 and id_action(2)==2 and world.players[1].action==4 and world.players[2].action==4,"dodge supersedes Basic serial")
  for j in range(24):step(Vector2.ZERO,scenario!="snapshot_first")
 # No fabricated recovery; observe actual pose until idle.
 keys([])
 for j in range(28):step(Vector2.ZERO)
 logged("final idle/recovery")
 for id in [1,2]:
  var a=t.player_art[id]
  need(a.pose.elapsed>=a.pose.duration and a.anim.current_animation=="Idle","full idle "+str(id))
 var cold=Store.new()
 var durable=cold.open(file) and cold.profiles==ledger.profiles
 need(durable,"cold isolated v17 identity")
 var f=FileAccess.open(out+"/causal-"+scenario+".json",FileAccess.WRITE)
 f.store_string(JSON.stringify({"case":scenario,"runtime_sha":FileAccess.get_sha256(OS.get_environment("RO_RECOVERY")+"/source-wip/trial_runtime.gd"),"avatar_sha":FileAccess.get_sha256(OS.get_environment("RO_RECOVERY")+"/source-wip/realm_avatar.gd"),"cadence":{"authority":Sim.TICK,"source_display":DT,"actual_viewport":[g.cam.get_viewport().get_visible_rect().size.x,g.cam.get_viewport().get_visible_rect().size.y]},"cold_v17":durable,"failures":failures,"rows":rows}));f.close()
 print("CAUSAL ",scenario," rows=",rows.size()," faults=",failures)
 t.running=false;quit(0 if failures.is_empty() else 6)
