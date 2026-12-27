extends RefCounted
## TEST ONLY: separate authoritative ordinary-motion observations from the
## one-tick evade displacement. Never writes actor pose/root/yaw, gameplay,
## cooldowns or saves. Caller must supply VALIDATED current snapshot/epoch.
## Pass derived velocity only to the one existing locomotion selector.
const Boundary=preload("res://pax_dodge_receipt_boundary_probe.gd")
const Protocol=preload("res://trial_protocol.gd")
const InputCode=preload("res://combat_input.gd")
const Sim=preload("res://trial_sim.gd")
const MAX_ORDINARY_MPS=10.0 # presentation outlier fence, not movement authority
const MAX_RETAINED_SECONDS=.15
var boundary=Boundary.new()
var last:Dictionary={}
var velocity:=Vector3.ZERO
var retained_seconds:=0.
func clear():
 boundary.clear()
 last.clear()
 velocity=Vector3.ZERO
 retained_seconds=0.
func observe(row:Dictionary,tick:int,epoch:int,phase:String,gear:Vector3i,build:int,rendered_yaw:float,rendered_pos:Vector3,displayed_serial:int,displayed_age:float,displayed_valid:bool,link_valid:bool,dt:float)->Dictionary:
 var result:Dictionary={"velocity":Vector3.ZERO,"clear_history":true,"direction_valid":false,"allow_upper_continuity":false,"accepted_dodge":false,"ordinary":false,"reason":"invalid context"}
 if not is_finite(dt) or dt<0. or dt>.08 or build<InputCode.DIRECTIONAL_DODGE_BUILD:
  clear();return result
 var b:Dictionary=boundary.observe(row,tick,epoch,phase,gear,build,rendered_yaw,rendered_pos,displayed_serial,displayed_age,displayed_valid,link_valid)
 if boundary.last.is_empty():
  clear();result.reason=b.reason;return result
 var same:bool=not last.is_empty() and epoch==last.epoch and int(row.id)==last.id and phase==last.phase and gear==last.gear and row.style==last.style and build==last.build
 if same and tick<last.tick:
  retained_seconds+=dt
  if retained_seconds>MAX_RETAINED_SECONDS:
   clear();result.reason="stale context";return result
  result.velocity=velocity;result.clear_history=false;result.reason="older snapshot ignored";return result
 if same and tick==last.tick:
  if row.p!=last.p or row.yaw!=last.yaw or row.action_id!=last.serial or row.hp!=last.hp or row.travel_lock!=last.travel_lock:
   clear();result.reason="conflicting retained observation";return result
  retained_seconds+=dt
  if retained_seconds>MAX_RETAINED_SECONDS:
   clear();result.reason="stale retained snapshot";return result
  result.velocity=velocity;result.clear_history=false;result.reason="retained snapshot";return result
 var previous:=last
 last={"p":row.p,"yaw":row.yaw,"hp":row.hp,"travel_lock":row.travel_lock,"tick":tick,"epoch":epoch,"id":int(row.id),"phase":phase,"gear":gear,"style":row.style,"build":build,"serial":row.action_id}
 retained_seconds=0.
 if not same or tick!=int(previous.tick)+1 or row.action_id<int(previous.serial) or row.action_id>int(previous.serial)+1:
  velocity=Vector3.ZERO;result.reason=b.reason;return result
 var displacement:Vector3=row.p-previous.p
 displacement.y=0.
 if b.receipt:
  # Do not count the entire one-tick evade teleport as running. Carry the
  # last measured ordinary velocity for this ONE accepted receipt only.
  # Subsequent adjacent ordinary receipts replace it immediately.
  result.accepted_dodge=true
  result.velocity=velocity
  result.direction_valid=b.direction_valid and displacement.length()>.02 and displacement.normalized().dot(b.get("heading_world",Vector3.ZERO))>.70
  if result.direction_valid:
   result["heading_actor_local"]=b.heading_actor_local
   result["heading_world"]=b.heading_world
  result.allow_upper_continuity=b.allow_upper_continuity
  result.clear_history=b.clear_history
  result.reason="adjacent dodge; ordinary velocity retained, direction known" if result.direction_valid else "adjacent dodge; zero/ambiguous displacement, direction unknown"
  return result
 var measured:=displacement/Sim.TICK
 if measured.length()>MAX_ORDINARY_MPS:
  velocity=Vector3.ZERO;result.reason="ordinary displacement outlier";return result
 velocity=measured
 result.velocity=velocity
 result.ordinary=true
 result.clear_history=b.clear_history
 result.reason="adjacent ordinary movement"
 return result
