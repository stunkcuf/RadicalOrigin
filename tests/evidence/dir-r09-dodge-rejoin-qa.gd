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
var stock=false
var rows=[]
var events=[]
var failures=[]
var stage=""
var peer_seq=0
var peer_action_seq=0
var phase_index=0
var result={}
var keys_by_id={}
var ids={}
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
 t.hosting=false;t.receive_local(d);t.hosting=true

func render_one(sub:int):
 t.last_snapshot_age=float(sub)*RENDER_DT
 g.clock+=RENDER_DT;t.render(RENDER_DT)
 for id in [1,2]:
  if not t.player_art.has(id):continue
  var a=t.player_art[id]
  a.set_process(false);a.move_pose(RENDER_DT);a.anim.advance(RENDER_DT)
  var p=accepted.players[id]
  var d=a.get_meta("dodge_display").diagnostic()
  rows.append({"stage":stage,"tick":world.tick,"sub":sub,"id":id,"p":v(p.p),"fx":v(p.fx),"action":p.action,"serial":p.action_id,"dodge_cd":p.dodge,"display":v(a.position),"driver":d,"pose_skill":a.pose.skill,"pose_elapsed":a.pose.elapsed,"pose_duration":a.pose.duration,"clip":a.anim.current_animation,"rate":a.anim.speed_scale})
func step(do_render:=true, subs:=3):
 t.send_move(t.player_move())
 if world.players.has(2):
  peer_seq+=1
  need(world.movement(2,peer_seq,Vector2.ZERO),"remote input accepted")
 world.step()
 if not do_render:return
 snap()
 for sub in range(subs):render_one(sub)
func hold(name:String,n:int):
 stage=name
 for i in range(n):step()
func get_driver(id:int):return t.player_art[id].get_meta("dodge_display")
func send_both():
 keys([KEY_D]);tap(KEY_SHIFT);keys([])
 if world.players.has(2):
  peer_action_seq+=1
  need(world.action(2,peer_action_seq,Sim.CombatInput.dodge_code(Vector2(-1,0))),"remote directional dodge action queued")
func pos_xz(p:Vector3)->Vector2:return Vector2(p.x,p.z)
func settled(id:int):
 var a=t.player_art[id]
 var d=get_driver(id)
 need(d.active_serial==-1 and a.pose.elapsed>=a.pose.duration and a.anim.current_animation=="Idle","hero %d full recovery and idle"%id)
 need(pos_xz(a.position).distance_to(pos_xz(world.players[id].p))<.035,"hero %d settles to authority"%id)
func describe(n:Node3D,depth:int)->Dictionary:
 var d={"name":str(n.name),"class":n.get_class(),"local":v(n.position),"world":v(n.global_position)}
 if n is MeshInstance3D and n.mesh!=null:
  var box=n.get_aabb()
  d["aabb"]=[v(box.position),v(box.size)];d["surfaces"]=n.mesh.get_surface_count()
 if n is Label3D:d["label"]=n.text
 if depth>0:
  d["children"]=[]
  for c in n.get_children():
   if c is Node3D:d.children.append(describe(c,depth-1))
 return d
func scene_contract():
 var a=t.outpost_art
 event("outpost map keys",a.keys())
 var candidates=[]
 for k in a:
  var n=a[k]
  if n is Node3D and (n.global_position.distance_to(Sim.WORKSHOP)<9. or n.global_position.distance_to(Vector3(-8,0,11))<3. or n.global_position.distance_to(Vector3(184,0,58))<5.):
   candidates.append({"key":k,"scene":describe(n,3)})
 # Exact live-mounted stage roots; scan labels and meshes near actual workshop.
 var roots=[]
 var queue:Array=[g]
 while not queue.is_empty():
  var node=queue.pop_back()
  for c in node.get_children():queue.append(c)
  if not node is Node3D:continue
  var p:Vector3=node.global_position
  if node is Label3D and (p.distance_to(Sim.WORKSHOP)<9. or p.distance_to(Vector3(184,0,58))<8.):roots.append(describe(node,0))
  elif node is MeshInstance3D and p.distance_to(Sim.WORKSHOP)<3.5:roots.append(describe(node,0))
 result["scene_contract"]={"workshop":v(Sim.WORKSHOP),"use_reach":Sim.USE_REACH,"entries":candidates,"nearby_mesh_and_labels":roots}
 event("forge probe",{"workshop":v(Sim.WORKSHOP),"reach":Sim.USE_REACH,"entries":candidates.size(),"nearby":roots.size()})
func start_session():
 t.sim=world;t.wants_realm=true;t.realm_build=3257;t.hosting=true;t.running=true;t.joined=true;t.enter_world();t.yaw=0.;t.distance=10.
func admit(id:int,profile:Dictionary):
 need(world.add_player(id,"R09 QA "+str(id),0,0),"hero admitted "+str(id))
 world.apply_profile(world.players[id],profile)
 world.players[id].regional_quests=true
 # pad used only to isolate the motion regression from route combat.
 world.players[id].p=Vector3(80,0,28+float(id-1)*4.5)
func run():
 var path="user://r09-dodge-rejoin-v17.json"
 if not Store.atomic_json(path,{"version":17,"profiles":{}}) or not ledger.open(path):quit(2);return
 for id in [1,2]:
  var h=ledger.create("R09 QA "+str(id),0,0)
  hashes[id]=h.hash;keys_by_id[id]=h.key
  admit(id,h.profile)
 world.realm_transact=tx
 g=FixtureGame.new();root.add_child(g);t=FixtureRuntime.new(g);g.trial=t;g.add_child(t)
 start_session();hold("baseline",12)
 scene_contract()
 var orig={}
 for id in [1,2]:orig[id]=world.players[id].duplicate(true);ids[id]=t.player_art[id].get_instance_id()
 stage="first accepted"
 send_both();step(true,1)
 for id in [1,2]:
  var p=world.players[id]
  var d=get_driver(id)
  need(p.action==4 and p.action_id==orig[id].action_id+1 and p.dodge>0.,"actual accepted dodge "+str(id))
  need(d.starts==1 and d.active_serial==p.action_id,"single active display receipt "+str(id))
  need(pos_xz(p.p).distance_to(pos_xz(p.fx))>3.6,"expected open-pad displacement "+str(id))
  need(pos_xz(t.player_art[id].position).distance_to(pos_xz(p.p))>2.,"no instantaneous visual teleport "+str(id))
  need(p.hp==orig[id].hp,"HP unchanged "+str(id))
 var authority=world.snapshot_for(1).duplicate(true)
 render_one(1);render_one(2)
 for id in [1,2]:need(get_driver(id).starts==1,"duplicate render no repeat "+str(id))
 need(world.snapshot_for(1)==authority,"presentation never mutates authoritative snapshot")
 # Duplicate action request and a new request during existing cooldown.
 need(not world.action(2,peer_action_seq,Sim.CombatInput.dodge_code(Vector2(-1,0))),"replayed remote sequence rejected")
 var serial1=world.players[1].action_id;var serial2=world.players[2].action_id
 send_both();hold("full recovery",30)
 for id in [1,2]:
  need(get_driver(id).starts==1 and get_driver(id).finishes==1,"exact one full traversing receipt "+str(id))
  settled(id)
 need(world.players[1].action_id==serial1 and world.players[2].action_id==serial2,"cooldown blocks repeat")
 # Cooldown expiry, start a second flight then stall without modifying authority.
 hold("cooldown natural expiry",120)
 stage="second accepted";send_both();step(true,1)
 for id in [1,2]:need(get_driver(id).starts==2 and get_driver(id).active_serial==world.players[id].action_id,"new actual flight "+str(id))
 stage="stale abort";t.link_stalled=true;render_one(1);t.link_stalled=false
 for id in [1,2]:need(get_driver(id).active_serial==-1 and get_driver(id).cancels==1,"stale cancels active flight "+str(id))
 hold("fresh recovery",30)
 for id in [1,2]:
  need(get_driver(id).starts==2,"restored snap cannot replay prior accepted action "+str(id));settled(id)
 hold("cooldown expiry again",120)
 stage="third accepted before departure";send_both();step(true,1)
 for id in [1,2]:need(get_driver(id).starts==3 and get_driver(id).active_serial>=0,"in flight before removal "+str(id))
 world.remove_player(2);step();need(not t.player_art.has(2),"actual remote actor removed")
 await process_frame;await process_frame
 need(not is_instance_id_valid(ids[2]),"old remote actor freed")
 var cold=Store.new();need(cold.open(path) and cold.profiles==ledger.profiles,"cold v17 ledger preserved")
 var resumed=cold.resume(keys_by_id[2]);need(resumed.get("hash","")==hashes[2],"remote cold profile resume")
 admit(2,resumed.profile);peer_seq=0;peer_action_seq=0
 hold("remote rejoin cold",15)
 need(t.player_art[2].get_instance_id()!=ids[2] and get_driver(2).starts==0 and get_driver(2).active_serial==-1,"remote cold actor no replay")
 settled(2)
 # Local leave to actual preview while active on a fresh receipt.
 hold("local cooldown expiry",120)
 stage="local flight at leave";keys([KEY_A]);tap(KEY_SHIFT);keys([]);step(true,1)
 need(get_driver(1).active_serial>=0,"local flight active at leave")
 t.leave("",true);need(t.player_art.is_empty() and not t.running and not t.joined,"actual leave clears actor registry")
 await process_frame;await process_frame
 need(not is_instance_id_valid(ids[1]),"old local actor freed after preview")
 # The preview avatar uses the normal move_pose path, without a dodge driver.
 var queue:Array=[g];var preview=[]
 while not queue.is_empty():
  var n=queue.pop_back()
  for c in n.get_children():queue.append(c)
  if n.has_method("move_pose") and n.has_method("on_action"):
   need(not n.has_meta("dodge_display"),"preview has no in-world receipt driver")
   n.move_pose(RENDER_DT);n.anim.advance(RENDER_DT);preview.append({"id":n.get_instance_id(),"clip":n.anim.current_animation})
 need(not preview.is_empty(),"actual preview avatar exercised")
 event("preview",preview)
 var one=cold.resume(keys_by_id[1]);need(one.get("hash","")==hashes[1],"local cold profile resume")
 world=World.new();ledger=cold;world.realm_transact=tx
 admit(1,one.profile);admit(2,resumed.profile);peer_seq=0;peer_action_seq=0
 start_session();hold("local rejoin",20)
 for id in [1,2]:
  need(get_driver(id).starts==0 and get_driver(id).active_serial==-1,"new session cold no old receipt "+str(id));settled(id)
 # Rejoin is not a disabled-motion workaround: a new receipt must work.
 stage="new session accepted";send_both();step(true,1)
 for id in [1,2]:need(get_driver(id).starts==1 and get_driver(id).active_serial>=0,"new session accepted flight "+str(id))
 hold("new session complete",30)
 for id in [1,2]:settled(id)
 result.merge({"scope":"exact mounted 3257 + cumulative source, isolated deterministic source time only; no native visual playback / WAN / physical Windows acceptance","failures":failures,"events":events,"rows":rows,"v17_cold":cold.profiles==ledger.profiles})
 var f=FileAccess.open(out+"/report.json",FileAccess.WRITE);f.store_string(JSON.stringify(result,"  "));f.close()
 print("R09 TARGET QA failures ",failures)
 t.running=false;quit(0 if failures.is_empty() else 6)
