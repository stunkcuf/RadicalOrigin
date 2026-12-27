extends RefCounted
## Test-only planar Tidewatch guard; no actor, camera, physics or authority writes.
## Even an admitted circle sweep is NOT clearance of animated skin/gear/terrain.
## On unsafe zero fallback report hold-required, never claim the root is safe.
const Trial=preload("res://pax_body_lag_trial.gd")
const Tide=preload("res://tidewatch_sites.gd")
const Sites=preload("res://settlement_sites.gd")
const Sim=preload("res://trial_sim.gd")
const RADIUS:=.55
var lag:RefCounted
var circles:Array[Vector3]=Sites.tidewatch_obstacles()
func _init(cap:=.60):
 lag=Trial.new(cap)
func local(p:Vector3)->Vector2:
 return Vector2(p.x-Tide.SITE.x,p.z-Tide.SITE.z)
func in_scope(p:Vector3)->bool:
 if not p.is_finite():return false
 var v:=local(p)
 return absf(v.x)<=42. and v.y>=16. and v.y<=62.
func segment(a:Vector3,b:Vector3)->bool:
 if not in_scope(a) or not in_scope(b):return false
 if not Tide.local_segment(local(a),local(b),RADIUS,circles,false):return false
 # Authority permits legacy penetration escape; strict sweep above forbids
 # it for the presentation layer. Test both directions through same map.
 return Sim.static_walk(a,b-a,"outpost",RADIUS).distance_to(b)<.0001 and Sim.static_walk(b,a-b,"outpost",RADIUS).distance_to(a)<.0001
func fallback(old_body:Vector3,root:Vector3,target:Vector3,reason:String)->Dictionary:
 lag.clear()
 return {"offset":Vector3.ZERO,"admitted":false,"reason":reason,"hold_required":not (segment(old_body,root) and segment(root,target))}
func check_candidate(old_root:Vector3,old_body:Vector3,root:Vector3,target:Vector3,offset:Vector3)->Dictionary:
 if not offset.is_finite() or absf(offset.y)>.00001 or offset.length()>lag.cap+.00001:
  return fallback(old_body,root,target,"invalid offset")
 if not segment(old_root,root) or not segment(root,target):
  return fallback(old_body,root,target,"base root path")
 var body:=root+offset
 if not segment(root,body):return fallback(old_body,root,target,"root to offset")
 if not segment(old_body,body):return fallback(old_body,root,target,"previous body sweep")
 if not segment(body,target):return fallback(old_body,root,target,"body to observed target")
 # A future reset must not require an unchecked lateral return at this frame.
 if not segment(old_body,root):return fallback(old_body,root,target,"zero fallback path")
 return {"offset":offset,"admitted":true,"reason":"planar proxy only","hold_required":false}
func update(old_root:Vector3,old_body:Vector3,root:Vector3,target:Vector3,sample:Dictionary,serial:int,elapsed:float,dt:float,phase:String)->Dictionary:
 if phase!="outpost" or sample.get("clear_history",true) or not [old_root,old_body,root,target].all(in_scope):
  return fallback(old_body,root,target,"scope or receipt reset")
 var offset:Vector3=lag.update(root-old_root,sample,serial,elapsed,dt)
 return check_candidate(old_root,old_body,root,target,offset)
