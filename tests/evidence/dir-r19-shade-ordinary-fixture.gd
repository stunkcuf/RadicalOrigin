extends SceneTree
const Game=preload("res://game.gd")
const Runtime=preload("res://trial_runtime.gd")
const World=preload("res://realm_world.gd")
const Store=preload("res://realm_store.gd")
const Story=preload("res://realm_story.gd")
const Protocol=preload("res://trial_protocol.gd")
const Sim=preload("res://trial_sim.gd")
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
var enabled=OS.get_environment("QA_CASE")=="candidate"
var foe_id=-1
var rows=[]
var ticks=[]
var failures=[]
var stage=""
var move_seq=0
var accepted={}
var last_snapshot_tick=-1
var render_number=0
var home:Vector3=Story.home(0,0)
var part_paths=[]
var other_id=-1
var rake_mounted:=false
const DT=1./60.
func _initialize():call_deferred("run")
func v(p:Vector3)->Array:return [p.x,p.y,p.z]
func need(ok:bool,msg:String):
 if not ok:failures.append(msg);push_error(msg)
func tx(id:int,op:String)->Dictionary:return ledger.transact(hashes[id],op) if hashes.has(id) else {}
func find_foe()->Dictionary:
 for e in world.zones[0].foes.values():
  if e.get("chapter",-1)==0 and e.get("site",-1)==0:return e
 return {}
func snap():
 var f=world.snapshot_for(1)
 f.story=world.players[1].story.duplicate()
 var d=Protocol.decode(Protocol.encode(f,true),true,true)
 need(not d.is_empty(),"exact compact recipient decode")
 if d.is_empty():return
 for k in ["story","chart","broad","provinces","towns","camp_hearths"]:d[k]=f[k]
 accepted=d.duplicate(true)
 t.receive_local(d)
 last_snapshot_tick=world.tick
func tf(x:Transform3D)->Array:return [v(x.basis.x),v(x.basis.y),v(x.basis.z),v(x.origin)]
func parts(model)->Dictionary:
 var p={}
 for mesh in model.model.find_children("*","MeshInstance3D",true,false):
  p[str(model.model.get_path_to(mesh))]=tf(mesh.transform)
 return p
func stock_parts(driver)->Dictionary:
 var p={}
 for path in driver.stock:p[str(path)]=tf(driver.stock[path])
 return p
func render_tick():
 for sub in range(3):
  render_number+=1
  t.last_snapshot_age=(world.tick-last_snapshot_tick)*.05+float(sub)*DT
  g.clock+=DT;t.render(DT)
  if not accepted.get("foes",{}).has(foe_id) or not t.foe_art.has(foe_id):continue
  var e:Dictionary=accepted.foes[foe_id]
  var n:Node3D=t.foe_art[foe_id]
  rake_mounted=rake_mounted or n.has_meta("shore_rake_driver") or t.shore_rake_library!=null
  var rig:=n.get_node_or_null("EncounterRig")
  if rig==null or not rig.has_meta("reviewed_body"):continue
  var model=rig.get_meta("reviewed_body")
  var driver=n.get_meta("qa_shore_ordinary_driver",null) if n.has_meta("qa_shore_ordinary_driver") else null
  var p=parts(model)
  if part_paths.is_empty():part_paths=p.keys()
  var extra={}
  for id in t.foe_art.keys():
   if id==foe_id:continue
   var other:Node3D=t.foe_art[id]
   var r=other.get_node_or_null("EncounterRig")
   if r!=null and r.has_meta("reviewed_body"):
    var m=r.get_meta("reviewed_body")
    if other_id<0:other_id=id
    if other_id==id:extra={"id":id,"p":v(other.position),"yaw":other.rotation.y,"mode":m.last_mode,"sample":m.last_sample,"pose":str(parts(m).hash())}
  rows.append({"n":render_number,"tick":world.tick,"accepted_tick":accepted.tick,"stage":stage,"sub":sub,"age":t.last_snapshot_age,"root":v(n.position),"yaw":n.rotation.y,"p":v(e.p),"ayaw":e.yaw,"seq":e.sequence,"cast":e.cast.get("kind",""),"release":e.get("motion_release",{}),"hp":e.hp,"stock_mode":model.last_mode,"stock_sample":model.last_sample,"stock_stride":model.stride,"stock_latch":model.travel_until,"stock_previous":v(model.previous),"stock_floor_error":model.shell.floor_error,"pose":p,"stock_pose":stock_parts(driver) if driver!=null else p,"driver":driver.diagnostic() if driver!=null else {},"feet":[v(model.shell.joints.Foot_L.global_position),v(model.shell.joints.Foot_R.global_position)],"other":extra})
func step(dir:Vector2,drop:=false):
 move_seq+=1
 need(world.movement(1,move_seq,dir),"bounded accepted move")
 world.step()
 var e=find_foe()
 if not e.is_empty():foe_id=int(e.id)
 var p:Dictionary=world.players[1]
 var receipts=[]
 for rec in p.get("combat_receipts",[]):receipts.append(Sim.Report.read(rec))
 ticks.append({"tick":world.tick,"stage":stage,"p":v(p.p),"hp":p.hp,"action":p.action_id,"input":[dir.x,dir.y],"foe":foe_id,"e":v(e.p) if not e.is_empty() else [],"yaw":e.get("yaw",0.),"ehp":e.get("hp",-1.),"seq":e.get("sequence",-1),"cast":e.get("cast",{}).get("kind",""),"release":e.get("motion_release",{}).duplicate(),"alert":e.get("alert",false),"receipts":receipts})
 if not drop:snap()
 render_tick()
func hold(name:String,count:int,dir:Vector2,drop:=false):
 stage=name
 for i in range(count):step(dir,drop)
func run():
 var path="user://r91-ordinary-v17.json"
 if not Store.atomic_json(path,{"version":17,"profiles":{}}) or not ledger.open(path):quit(2);return
 var h=ledger.create("Ordinary motion QA",0,0);hashes[1]=h.hash
 if not world.add_player(1,"Ordinary motion QA",0,0):quit(3);return
 world.apply_profile(world.players[1],h.profile);world.players[1].regional_quests=true
 world.realm_transact=tx
 # One explicit isolated setup, then only actual bounded movement intents.
 world.players[1].p=home+Vector3(-11.0,0.,0.)
 g=FixtureGame.new();root.add_child(g)
 t=FixtureRuntime.new(g);g.trial=t;g.add_child(t)
 need(not t.qa_shore_ordinary_enabled,"default OFF")
 t.qa_shore_ordinary_enabled=enabled
 t.sim=world;t.wants_realm=true;t.realm_build=3257;t.hosting=true;t.running=true;t.joined=true
 t.enter_world();t.distance=10.;t.yaw=-PI/2.
 hold("ordinary_patrol",85,Vector2.ZERO)
 hold("approach",20,Vector2(1,0))
 # Tangential circle near west side: keep player radius ~8m and actual
 # accepted pace around guardian. Natural turns, no foe/root teleport.
 stage="pursuit_orbit"
 for i in range(110):
  var p:Vector3=world.players[1].p
  var radial:=Vector2(p.x-home.x,p.z-home.z)
  var dir:=Vector2(radial.y,-radial.x).normalized()+radial.normalized()*clampf((8.-radial.length())*.45,-.6,.6)
  step(dir.normalized()*.62)
 hold("natural_stop_cast_release",86,Vector2.ZERO)
 # Actual away movement, followed by natural stop and return/patrol.
 stage="retreat"
 for i in range(85):
  var p:Vector3=world.players[1].p
  var away:=Vector2(p.x-home.x,p.z-home.z).normalized()
  step(away)
 hold("return_patrol",75,Vector2.ZERO)
 hold("snapshot_gap",6,Vector2.ZERO,true)
 hold("reacquire",30,Vector2.ZERO)
 need(not rake_mounted,"no Rake or Art library mounted")
 need(not rows.is_empty(),"actual integrated native foe render samples")
 need(part_paths.size()==24,"exact 24-part native body")
 var cold=Store.new()
 var durable=cold.open(path) and cold.profiles==ledger.profiles
 need(durable,"cold v17 ledger identity")
 var f=FileAccess.open(out+"/report.json",FileAccess.WRITE)
 f.store_string(JSON.stringify({"scope":"isolated exact compact World authority 20Hz / native stock source-time render 60Hz; no video, no physical Windows/GPU/WAN","enabled":enabled,"rows":rows,"ticks":ticks,"parts":part_paths,"failures":failures,"cold_v17":durable,"foe_id":foe_id,"rake_mounted":rake_mounted}));f.close()
 print("R91 rows=",rows.size()," ticks=",ticks.size()," parts=",part_paths.size()," failures=",failures)
 t.running=false;quit(0 if failures.is_empty() else 6)
