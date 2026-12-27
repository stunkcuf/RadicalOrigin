extends RefCounted
## TEST ONLY. Bounded, planar, body-only lag hypothesis for a validated adjacent
## accepted directional receipt. Does not set actor/root/authority/pose/camera.
## Offset is not collision-aware: must not be enabled as production code.
const WINDOW:=.38
const ACCRUE:=.15
var cap:float
var pace:float
var debt:=0.
var active:=false
var heading:=Vector3.ZERO
var action_serial:=-1
var resets:=0
func _init(max_offset:=.50, pace_limit:=10.):
 cap=max_offset
 pace=pace_limit
func clear():
 if active or debt>0.:resets+=1
 debt=0.;active=false;heading=Vector3.ZERO;action_serial=-1
func update(delta:Vector3,sample:Dictionary,serial:int,elapsed:float,dt:float)->Vector3:
 if not delta.is_finite() or delta.length()>4. or not is_finite(elapsed) or not is_finite(dt) or dt<=0. or dt>.08 or elapsed<0. or sample.get("clear_history",true):
  clear();return Vector3.ZERO
 if sample.get("accepted_dodge",false):
  clear()
  if not sample.get("direction_valid",false):return Vector3.ZERO
  var h:Vector3=sample.get("heading_world",Vector3.ZERO)
  h.y=0.
  if not h.is_finite() or h.length()<.9:return Vector3.ZERO
  heading=h.normalized();active=true;action_serial=serial
 if not active:return Vector3.ZERO
 if action_serial!=serial or elapsed>=WINDOW:
  clear();return Vector3.ZERO
 var planar:=Vector3(delta.x,0.,delta.z)
 var forward:=planar.dot(heading)
 var side:=planar-heading*forward
 # A sharp lateral correction is not an extension of the initial evade.
 if side.length()>.12:
  clear();return Vector3.ZERO
 if elapsed<=ACCRUE:
  debt=clampf(debt+forward-pace*dt,0.,cap)
 else:
  # Pay down bounded lag during original action recovery, never carry it
  # past .38. Debt cannot become negative or pull presentation ahead.
  debt=maxf(0.,debt-maxf(2.5,debt/maxf(.001,WINDOW-elapsed))*dt)
 if debt<=.00001 and elapsed>ACCRUE:
  clear();return Vector3.ZERO
 return -heading*debt
