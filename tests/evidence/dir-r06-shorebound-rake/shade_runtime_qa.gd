extends SceneTree
const Game=preload("res://game.gd")
const Runtime=preload("res://trial_runtime.gd")
const World=preload("res://realm_world.gd")
const Store=preload("res://realm_store.gd")
const Story=preload("res://realm_story.gd")
const Protocol=preload("res://trial_protocol.gd")
const Rake=preload("res://shorebound_rake_presentation.gd")
class FixtureGame extends Game:
 func _ready():
  rng.seed=1001;volume=0.;ui=CanvasLayer.new();add_child(ui)
 func _process(_dt):pass
class FixtureRuntime extends Runtime:
 var viewer:=1
 func _ready():set_process(false)
 func local_id()->int:return viewer
var world=World.new()
var ledger=Store.new()
var hashes={}
var g:Node3D
var t:Node
var out=OS.get_environment("QA_SHOTS")
var baseline=OS.get_environment("QA_BASELINE")=="1"
var viewer=maxi(1,OS.get_environment("QA_VIEW").to_int())
var headless=DisplayServer.get_name()=="headless"
var failures=[]
var trace=[]
var caps=[]
var eid=-1
var seq=0
var start_tick=0
var last_mode=""
var last_status=""
var capture_frames=[8,9,11,12,15,18,20,24,25,26,27,28,29,30,32,54,55,57,60,64,68,71,72,74,77,82,90,99]
func _initialize():call_deferred("run")
func need(x:bool,msg:String):
 if not x:failures.append(msg);push_error(msg)
func v(a:Vector3)->Array:return [a.x,a.y,a.z]
func q(a:Quaternion)->Array:return [a.x,a.y,a.z,a.w]
func td(a:Transform3D)->Dictionary:return {"p":v(a.origin),"q":q(a.basis.get_rotation_quaternion()),"s":v(a.basis.get_scale())}
func tx(id:int,op:String)->Dictionary:return ledger.transact(hashes[id],op) if hashes.has(id) else {}
func write_json(name:String,data):
 var f=FileAccess.open(out+"/"+name,FileAccess.WRITE)
 f.store_string(JSON.stringify(data,"  "));f.close()
func snap():
 var f=world.snapshot_for(viewer)
 f.story=world.players[viewer].story.duplicate()
 var d=Protocol.decode(Protocol.encode(f,true),true,true)
 need(not d.is_empty(),"decoded real recipient snapshot")
 if d.is_empty():return
 for k in ["story","chart","broad","provinces","towns","camp_hearths"]: d[k]=f[k]
 t.receive_local(d)
func capture(label:String):
 await process_frame
 await RenderingServer.frame_post_draw
 var im=g.get_viewport().get_texture().get_image()
 need(not im.is_empty() and im.save_png(out+"/"+label+".png")==OK,"actual viewport "+label)
 caps.append(label)
func frame_row(i:int,sub:int,dt:float):
 var before=JSON.stringify(world.snapshot_for(viewer))
 var packet=JSON.stringify(t.frame)
 var profiles=JSON.stringify(ledger.profiles)
 var ix=t.input_seq;var ax=t.action_seq
 g.clock+=dt;t.render(dt)
 need(before==JSON.stringify(world.snapshot_for(viewer)) and packet==JSON.stringify(t.frame) and profiles==JSON.stringify(ledger.profiles) and ix==t.input_seq and ax==t.action_seq,"presentation changed authority or save")
 if not t.foe_art.has(eid):return
 var actor:Node3D=t.foe_art[eid]
 var e:Dictionary=t.frame.foes[eid]
 var rig=actor.get_node("EncounterRig")
 var model=rig.get_meta("reviewed_body")
 var body:Node3D=rig.get_node("ReviewedBody")
 var pose={}
 var stock={}
 var drv=actor.get_meta("shore_rake_driver",null) if actor.has_meta("shore_rake_driver") else null
 for n:MeshInstance3D in body.find_children("*","MeshInstance3D",true,false):
  pose[String(n.name)]=td(n.transform)
  if drv!=null:stock[String(n.name)]=td(drv.stock[body.get_path_to(n)])
 var rec=e.get("motion_release",{})
 var dr={"status":"stock","active":false,"exiting":false,"phase":-1.,"blocked":-1}
 if drv!=null:dr={"status":drv.status,"active":drv.active,"exiting":drv.exiting,"phase":drv.phase,"rendered_phase":drv.rendered_phase,"blocked":drv.blocked_seq,"blend":drv.blend_age}
 if drv!=null and drv.active:
  need(model.last_mode=="swipe" and (e.cast.get("kind","")=="swipe" or rec.get("kind","")=="swipe"),"active on unsupported mode")
  need(drv.rendered_phase<=drv.phase+.0001 and drv.rendered_phase>=0.,"visual phase predicted beyond receipt")
  if rec.get("kind","")=="swipe" and absf(float(rec.remaining)-1.45)<.0001:need(absf(drv.rendered_phase-.82)<.0001,"release pose not immediately exact")
 if drv!=null and model.last_mode=="walk":need(not drv.active and drv.phase<0.,"static clip not released to walk")
 var warned=t.warnings.has(eid)
 need(warned==not e.cast.is_empty(),"warning changed from real cast")
 var rel=world.zones[0].foes.get(eid,{})
 var p=world.players[1]
 var localp=world.players[viewer]
 trace.append({"i":i,"sub":sub,"tick":world.tick,"mode":model.last_mode,"sample":model.last_sample,"seq":e.sequence,"cast":e.cast.get("kind",""),"wind":e.wind,"release":rec,"authority_pos":v(rel.p),"authority_yaw":rel.yaw,"foe":td(actor.global_transform),"rig":td(rig.global_transform),"body":td(body.global_transform),"player1":v(p.p),"viewer":v(localp.p),"playerhp":p.hp,"remotehp":world.players.get(2,{}).get("hp",0.),"enemyhp":e.hp,"warning":warned,"warn_seq":t.warnings[eid].seq if warned else -1,"driver":dr,"pose":pose,"stock":stock,"camera":td(g.cam.global_transform),"support":t.realm_height(actor.position),"separation":p.p.distance_to(rel.p),"packet_site_missing":not e.has("site")})
func run():
 if not Store.atomic_json("user://r06-shade-v17.json",{"version":17,"profiles":{}}) or not ledger.open("user://r06-shade-v17.json"):quit(2);return
 for id in [1,2]:
  var h=ledger.create("Shade QA "+str(id),0 if id==1 else 4,0)
  hashes[id]=h.hash
  if not world.add_player(id,"Shade QA "+str(id),0 if id==1 else 4,0):quit(3);return
  world.apply_profile(world.players[id],h.profile)
  world.players[id].regional_quests=true
 world.realm_transact=tx
 var home=Story.home(0,0)
 # Explicit isolated setup immediately before first encounter; no claim of
 # traversal from spawn. Two heroes share one isolated simulation, actual
 # recipient packets. Hero2 remains outside chase range, in observation range.
 var p:Dictionary=world.players[1]
 p.p=home+Vector3(-2.30,0,0)
 world.players[2].p=home+Vector3(-7.8,0,5.)
 g=FixtureGame.new();root.add_child(g)
 t=FixtureRuntime.new(g);t.viewer=viewer;g.trial=t;g.add_child(t)
 t.sim=world;t.wants_realm=true;t.realm_build=3257;t.hosting=true;t.running=true;t.joined=true
 t.shore_rake_checked=baseline
 t.enter_world();t.yaw=-2.1
 for k in range(4):
  world.step();snap();g.clock+=.05;t.render(.05)
 for e in world.zones[0].foes.values():
  if e.get("chapter",-1)==0 and e.get("site",-1)==0 and t.foe_art.has(e.id):eid=e.id;break
 need(eid>=0,"actual chapter0 site0 foe")
 if eid<0:quit(4);return
 var actor:Node3D=t.foe_art[eid]
 if not baseline:
  need(actor.has_meta("shore_rake_driver"),"exact R1 driver installed on real mesh")
 else:need(not actor.has_meta("shore_rake_driver"),"baseline stock unchanged")
 start_tick=world.tick
 for i in range(150):
  var foe=world.zones[0].foes.get(eid,{})
  if foe.is_empty():break
  var dist=p.p.distance_to(foe.p)
  var move=Vector2(-1,0) if i>=9 and i<=13 and dist<2.30 else Vector2.ZERO
  seq+=1;world.movement(1,seq,move)
  world.step();snap()
  # Two rendered half-ticks; no wall extrapolation of the attack receipt.
  frame_row(i,0,.025)
  if not headless and i in [20,24,25,26,27,28,71,72]:await capture("%03da"%i)
  frame_row(i,1,.025)
  if not headless and i in capture_frames:await capture("%03d"%i)
  if i==106 and not baseline and actor.has_meta("shore_rake_driver"):
   # Explicit injected stale snapshot on existing same receipt, no mutation
   # of the world or packet. Observe reset, never mark as real WAN test.
   t.last_snapshot_age=.3
   frame_row(i,2,.025)
   need(not actor.get_meta("shore_rake_driver").active,"stale packet did not release plant")
   t.last_snapshot_age=0.
 var cold=Store.new()
 need(cold.open("user://r06-shade-v17.json") and cold.profiles==ledger.profiles,"cold isolated v17 profile identity")
 if not baseline:
  need(trace.any(func(r):return r.driver.status=="rake-supported"),"full exact R1 reached")
  need(trace.any(func(r):return r.driver.status=="moving-fallback" and r.mode=="walk"),"moving release live-stock blend exercised")
  need(trace.any(func(r):return r.driver.status=="unsafe-stock"),"explicit stale guard exercised")
  need(trace.any(func(r):return r.driver.active and r.release.get("kind","")=="swipe"),"stationary authoritative release exercised")
 write_json("trace.json",{"build":3257,"viewer":viewer,"baseline":baseline,"runtime_source":FileAccess.get_sha256(OS.get_environment("RO_RECOVERY")+"/source-wip/trial_runtime.gd"),"frames":trace,"captures":caps,"failures":failures,"cold_v17_identity":cold.profiles==ledger.profiles,"renderer":RenderingServer.get_video_adapter_name(),"fixture":"actual 20Hz isolated v17 authoritative two heroes, recipient protocol encode/decode, explicit pre-fight staging; 25ms source-time render samples; no physical Windows/WAN","camera_settings":{"distance":t.distance,"pitch":t.pitch,"yaw":t.yaw,"fov":g.cam.fov}})
 print("R06 SHADE ", "stock" if baseline else "R1", " viewer ",viewer," frames ",trace.size()," failures ",failures.size())
 t.running=false;quit(0 if failures.is_empty() else 6)
