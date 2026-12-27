extends SceneTree
const Boundary=preload("res://pax_dodge_receipt_boundary_probe.gd")
const Continuity=preload("res://pax_equipped_continuity_r1.gd")
const Sim=preload("res://trial_sim.gd")
const Protocol=preload("res://trial_protocol.gd")
const InputCode=preload("res://combat_input.gd")
## Test-only corrected timing excerpt; never replaces Art source.
class ClockOnly extends Continuity:
 func advance(dt:float):
  if not is_finite(dt) or dt<0.:
   clear_continuity();return
  if dt>.08:
   clear_continuity()
   elapsed=minf(duration,elapsed+dt) # exact original GearCombatPose.advance
   return
  super.advance(dt)
var checks:=0
var failures:Array[String]=[]
var results:Array=[]
func _initialize():run.call_deferred()
func ck(ok:bool,msg:String):
 checks+=1
 if not ok:failures.append(msg);printerr(msg)
func wire(sim)->Dictionary:
 return Protocol.decode(bytes_to_var(var_to_bytes(Protocol.encode(sim.snapshot(),true))),false,true)
func get_case(dir:Vector2,yaw:float)->Dictionary:
 var sim:=Sim.new()
 ck(sim.add_player(1,"ReceiptBoundaryQA",0,0),"real PAX sim")
 sim.phase="wave";var p:Dictionary=sim.players[1];p.p=Vector3(0,0,8);p.yaw=yaw
 var at:Vector3=p.p+Vector3(0,0,-1.5)
 sim.foes={701:{"id":701,"profile":Sim.Combat.profile(2,0),"p":at,"home":at,"hp":5000.,"max_hp":5000.,"base_hp":5000.,"yaw":0.,"cast":{},"wind":0.,"cd":90.,"sequence":0,"alert":true,"site":0,"contributors":{}}}
 ck(sim.action(1,1,3),"prior action")
 sim.step()
 var before:=wire(sim)
 ck(sim.movement(1,1,-dir) and sim.action(1,2,InputCode.dodge_code(dir)),"opposite move plus explicit dodge")
 sim.step()
 var after:=wire(sim)
 ck(before.players[1].action==3 and after.players[1].action==4,"real decoded serial")
 sim.movement(1,2,Vector2.RIGHT);sim.step()
 var moved:=wire(sim)
 return {"before":before,"after":after,"moved":moved,"yaw":yaw,"dir":dir}
func observe(b:RefCounted,snap:Dictionary,gear:=Vector3i(1,1,1),epoch:=4,phase:="wave",rendered_yaw:=0.,rendered_pos:=Vector3.ZERO,displayed_serial:=1,age:=.016,valid:=true,link:=true,build:=InputCode.DIRECTIONAL_DODGE_BUILD)->Dictionary:
 return b.observe(snap.players[1],snap.tick,epoch,phase,gear,build,rendered_yaw,rendered_pos,displayed_serial,age,valid,link)
func seed_boundary(c:Dictionary)->RefCounted:
 var b:=Boundary.new()
 var r:=observe(b,c.before,Vector3i(1,1,1),4,"wave",c.yaw,c.before.players[1].p)
 ck(r.clear_history and not r.receipt,"first avatar isn't an interruption")
 return b
func test_case(dir:Vector2,yaw:float):
 var c:=get_case(dir,yaw);var old:Dictionary=c.before.players[1];var after:Dictionary=c.after.players[1]
 var b:=seed_boundary(c)
 var r:=observe(b,c.after,Vector3i(1,1,1),4,"wave",yaw,old.p,int(old.action_id))
 ck(r.receipt and r.allow_upper_continuity and r.direction_valid and not r.clear_history,"actual adjacent receipt + prior sampled state")
 var expect:=Vector3(dir.x,0,dir.y) if dir.length_squared()>.001 else Vector3.FORWARD.rotated(Vector3.UP,yaw)
 ck(r.heading_world.dot(expect)>.9999,"validated committed heading, not stale movement")
 var local:=expect.rotated(Vector3.UP,-yaw)
 ck(r.heading_actor_local.dot(Vector2(local.x,-local.z))>.9999,"relative to actual prior rendered actor yaw")
 ck(not observe(b,c.after,Vector3i(1,1,1),4,"wave",yaw,old.p).receipt,"same tick no dispatch")
 ck(not observe(b,c.before,Vector3i(1,1,1),4,"wave",yaw,old.p).receipt,"older snapshot no dispatch")
 ck(not observe(b,c.moved,Vector3i(1,1,1),4,"wave",yaw,after.p).receipt,"same serial later changed yaw no dispatch")
 var heading:Vector2=r.heading_actor_local
 results.append({"dir":[dir.x,dir.y],"prior_yaw":yaw,"receipt_yaw":after.yaw,"local_heading":[heading.x,heading.y],"serial":r.serial})
 # Later observed action differs but arrival tick is missing. Never infer
 # dodge heading from subsequent ordinary movement yaw.
 b=seed_boundary(c)
 var missed:=observe(b,c.moved,Vector3i(1,1,1),4,"wave",yaw,old.p)
 ck(missed.clear_history and not missed.direction_valid and not missed.receipt,"skipped receipt tick unknown")
 b=seed_boundary(c)
 var legacy:=observe(b,c.after,Vector3i(1,1,1),4,"wave",yaw,old.p,int(old.action_id),.016,true,true,3255)
 ck(legacy.receipt and legacy.clear_history and not legacy.direction_valid and not legacy.allow_upper_continuity,"3255 not asserted signed heading")
 b=seed_boundary(c)
 var stale:=observe(b,c.after,Vector3i(1,1,1),4,"wave",yaw,old.p,int(old.action_id),.12)
 ck(stale.direction_valid and stale.clear_history and not stale.allow_upper_continuity,"stale actual modifier sample")
 b=seed_boundary(c)
 var wrong:=observe(b,c.after,Vector3i(1,1,1),4,"wave",yaw,old.p,int(old.action_id)-1)
 ck(wrong.direction_valid and wrong.clear_history and not wrong.allow_upper_continuity,"wrong previous sampled serial")
 b=seed_boundary(c)
 var none:=observe(b,c.after,Vector3i(1,1,1),4,"wave",yaw,old.p,int(old.action_id),.016,false)
 ck(none.direction_valid and none.clear_history and not none.allow_upper_continuity,"no actual postmodifier sample")
 b=seed_boundary(c)
 ck(observe(b,c.after,Vector3i(2,1,1),4,"wave",yaw,old.p).clear_history,"weapon tier change invalidates even same choice")
 b=seed_boundary(c)
 ck(observe(b,c.after,Vector3i(1,1,2),4,"wave",yaw,old.p).clear_history,"armor refit invalidates")
 b=seed_boundary(c)
 ck(observe(b,c.after,Vector3i(1,1,1),5,"wave",yaw,old.p).clear_history,"epoch changed")
 b=seed_boundary(c)
 ck(observe(b,c.after,Vector3i(1,1,1),4,"wilds",yaw,old.p).clear_history,"phase changed")
 b=seed_boundary(c)
 ck(observe(b,c.after,Vector3i(1,1,1),4,"wave",yaw,old.p+Vector3(20,0,0)).clear_history and b.last.is_empty(),"presentation root snap")
 b=seed_boundary(c)
 ck(observe(b,c.before,Vector3i(1,1,1),4,"wave",yaw,old.p+Vector3(20,0,0)).clear_history and b.last.is_empty(),"retained snapshot but independent root snap")
 b=seed_boundary(c)
 var conflicted:Dictionary=c.before.duplicate(true);conflicted.players[1].action=2
 ck(observe(b,conflicted,Vector3i(1,1,1),4,"wave",yaw,old.p).clear_history and b.last.is_empty(),"conflicting retained snapshot")
 b=seed_boundary(c)
 conflicted=c.after.duplicate(true);conflicted.players[1].action_id=old.action_id
 ck(observe(b,conflicted,Vector3i(1,1,1),4,"wave",yaw,old.p).clear_history and b.last.is_empty(),"same serial but conflicting action")
 b=seed_boundary(c)
 ck(observe(b,c.after,Vector3i(1,1,1),4,"wave",yaw,old.p,1,.016,true,false).clear_history,"stalled/reconnect")
 b=seed_boundary(c)
 var bad:Dictionary=c.after.duplicate(true);bad.players[1].hp=0.
 ck(observe(b,bad,Vector3i(1,1,1),4,"wave",yaw,old.p).clear_history and b.last.is_empty(),"downed clears")
 b=seed_boundary(c);bad=c.after.duplicate(true);bad.players[1].travel_lock=.4
 ck(observe(b,bad,Vector3i(1,1,1),4,"wave",yaw,old.p).clear_history and b.last.is_empty(),"travel clears")
 b=seed_boundary(c);bad=c.after.duplicate(true);bad.players[1].action_id+=1
 ck(observe(b,bad,Vector3i(1,1,1),4,"wave",yaw,old.p).clear_history,"missed action serial")
 b=seed_boundary(c);bad=c.after.duplicate(true);bad.players[1].yaw=NAN
 ck(observe(b,bad,Vector3i(1,1,1),4,"wave",yaw,old.p).clear_history and b.last.is_empty(),"malformed pose context")
func test_clock()->Dictionary:
 var data:Array=[]
 for start in [0.,.16,.35]:
  for dt in [.008333333333,.01666666667,.03333333333,.08,.081,.12,.25,.50]:
   var orig:=AvatarPose.new();orig.trigger(0,4,2,0);orig.elapsed=start
   var corrected:=ClockOnly.new();corrected.trigger(0,4,2,0);corrected.elapsed=start
   corrected.last_additive.append(Quaternion.IDENTITY)
   orig.advance(dt);corrected.advance(dt)
   ck(is_equal_approx(orig.elapsed,corrected.elapsed),"finite hitch direct clock parity")
   ck(corrected.last_additive.is_empty()==(dt>.08),"clear uncertain history only beyond stress boundary")
   data.append({"start":start,"dt":dt,"original":orig.elapsed,"corrected":corrected.elapsed})
   orig.free();corrected.free()
 return {"clock_only_rows":data}
const AvatarPose=preload("res://gear_combat_pose.gd")
func run():
 var args:=OS.get_cmdline_user_args()
 if args.size()!=2 or args[0]!="--isolated-boundary-qa":quit(2);return
 for yaw in [0.,PI*.5,PI,PI*1.5]:
  for dir in [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT,Vector2(-1,-1).normalized(),Vector2(1,-1).normalized(),Vector2(-1,1).normalized(),Vector2(1,1).normalized(),Vector2.ZERO]:
   test_case(dir,yaw)
 var clock:=test_clock()
 var f:=FileAccess.open(args[1],FileAccess.WRITE);f.store_string(JSON.stringify({"status":"test-only presentation boundary/clock excerpt, no runtime mount, actual decoded receipt inputs, no authority mutation","checks":checks,"failures":failures,"cases":results,"clock":clock},"  ",true)+"\n");f.close()
 print("RECEIPT BOUNDARY ",checks-failures.size(),"/",checks," directions/yaws=",results.size())
 quit(2 if not failures.is_empty() else 0)
