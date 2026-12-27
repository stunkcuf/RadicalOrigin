extends RefCounted
## Test-only presentation gate. Reads decoded roster snapshots and displayed root;
## never writes gameplay state, movement, position, animation, saves or network.
## Owner of current native Run pose must supply compatible/busy context.
const MAX_AGE:=.18
const MAX_TICK_GAP:=2
const MAX_FRAME:=.08
const MIN_FORWARD_DISTANCE:=1.12
const EPS:=.001
var tick:=-1
var epoch:=""
var target:=Vector3.ZERO
var yaw:=0.
var action_id:=-1
var peer_id:=-1
var style:=-1
var hp:=0.
var distance:=0.
var straight:=true
var spent:=false
var active:=false
var prior_root:=Vector3.ZERO
var last_root:=Vector3.ZERO
var plan_origin:=Vector3.ZERO
var elapsed:=0.
var start_yaw:=0.
var had_motion:=false
var have_root:=false

func clear()->void:
 tick=-1;epoch="";peer_id=-1;style=-1;distance=0.;straight=true;spent=false;active=false
 had_motion=false;have_root=false;elapsed=0.
func finish()->void:
 active=false;spent=true
func result(status:String,reason:String="")->Dictionary:
 return {"status":status,"reason":reason,"elapsed":elapsed,"distance":distance}
func abandon(reason:String)->Dictionary:
 var was:=active
 clear()
 return result("cancel" if was else "reject",reason)
func angle_wrap(x:float)->float:
 return fposmod(x+PI,TAU)-PI
func valid_pose(p:Dictionary,root_:Vector3,ground:Vector3,rig_yaw:float,dt:float,age:float)->bool:
 if not root_.is_finite() or not ground.is_finite() or not is_finite(rig_yaw) or not is_finite(dt) or not is_finite(age):return false
 if p.is_empty() or not p.get("p") is Vector3 or not p.p.is_finite():return false
 if not is_finite(float(p.get("yaw",NAN))) or not is_finite(float(p.get("hp",NAN))) or not is_finite(float(p.get("travel_lock",NAN))):return false
 return dt>0. and dt<=MAX_FRAME and age>=0. and age<=MAX_AGE and p.get("people",-1)==0 and p.get("id",-1)>0 and p.get("action_id",-1)>=0 and p.hp>0. and p.travel_lock==0. and Vector2(p.p.x-ground.x,p.p.z-ground.z).length()<EPS
func observe(p:Dictionary,tick_:int,epoch_:String,ground:Vector3,root_:Vector3,rig_yaw:float,dt:float,age:float,compatible:bool,busy:bool,local_requested:bool)->Dictionary:
 if not valid_pose(p,root_,ground,rig_yaw,dt,age) or tick_<0 or epoch_.is_empty() or not compatible or busy:
  return abandon("invalid_or_incompatible_context")
 if tick>=0 and epoch_!=epoch:return abandon("epoch_change")
 if tick_ < tick:return abandon("receipt_rewind")
 if tick_<0 or (tick_>tick and tick_-tick>MAX_TICK_GAP):
  if tick>=0:return abandon("receipt_gap")
  tick=tick_;epoch=epoch_;target=ground;yaw=float(p.yaw);action_id=int(p.action_id);hp=float(p.hp);peer_id=int(p.id);style=int(p.get("style",-1))
  prior_root=root_;last_root=root_;have_root=true
  return result("none","baseline")
 if int(p.id)!=peer_id or int(p.get("style",-1))!=style:return abandon("actor_identity_change")
 if int(p.action_id)!=action_id or absf(float(p.hp)-hp)>EPS:return abandon("action_or_health_change")
 # Exact current presentation interpolation. Any large jump or unexpected
 # correction resets, not a synthetic replacement of authoritative root.
 var expected:=last_root.lerp(ground,minf(1.,dt*14.))
 if last_root.distance_to(ground)>4. or root_.distance_to(expected)>.002:return abandon("root_discontinuity")
 if active and local_requested:return abandon("local_movement_resumed")
 var new_receipt:=tick_>tick
 if not new_receipt and (target!=ground or absf(angle_wrap(float(p.yaw)-yaw))>.0001):return abandon("inconsistent_duplicate")
 var delta:=ground-target
 if new_receipt:
  tick=tick_
  if active and (delta!=Vector3.ZERO or absf(angle_wrap(float(p.yaw)-yaw))>.0001):return abandon("authority_changed")
  if delta!=Vector3.ZERO:
   var local_delta:=Basis(Vector3.UP,float(p.yaw)+PI).inverse()*delta
   # Flat, straight forward ONLY. Turning, river current, slopes, strafes
   # and reversals remain excluded until complete observed stationary run.
   if spent:
    distance=0.;straight=true;spent=false;had_motion=false
   if not had_motion:start_yaw=float(p.yaw)
   if absf(local_delta.x)>.005 or absf(local_delta.y)>.005 or local_delta.z<=0. or absf(angle_wrap(float(p.yaw)-start_yaw))>.003:
    straight=false
   distance+=Vector2(delta.x,delta.z).length()
   had_motion=true
  else:
   if not active and not spent and had_motion:
    # This is observed stationary root target, NOT observed input release.
    # First repeated target in a DISTINCT accepted packet; same render
    # snapshot/frame (or duplicate packet) never counts.
    var tail:=Basis(Vector3.UP,rig_yaw).inverse()*(ground-root_)
    var ready:=straight and distance>=MIN_FORWARD_DISTANCE and not local_requested and absf(angle_wrap(rig_yaw-(float(p.yaw)+PI)))<=.003 and absf(angle_wrap(float(p.yaw)-start_yaw))<=.003 and absf(tail.x)<=.015 and absf(tail.y)<=.005 and tail.z>=-.005 and tail.length()<=.32
    spent=true
    if ready:
     active=true;elapsed=0.;plan_origin=root_;start_yaw=rig_yaw
     prior_root=last_root;last_root=root_;target=ground;yaw=float(p.yaw)
     return result("offer","distinct_stationary_target")
    prior_root=last_root;last_root=root_;target=ground;yaw=float(p.yaw)
    return result("reject","unsupported_stop")
  target=ground;yaw=float(p.yaw)
 if active:
  if absf(angle_wrap(rig_yaw-start_yaw))>.003:return abandon("displayed_yaw_change")
  var basis:=Basis(Vector3.UP,start_yaw).inverse()
  var offset:=basis*(root_-plan_origin)
  var last_offset:=basis*(last_root-plan_origin)
  if offset.z<last_offset.z-.001:return abandon("root_rewind")
  elapsed+=dt
 prior_root=last_root;last_root=root_
 return result("active" if active else "none")
