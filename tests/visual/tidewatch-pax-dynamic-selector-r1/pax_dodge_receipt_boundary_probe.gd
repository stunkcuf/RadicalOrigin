extends RefCounted
## Test-only interface for future one-owner PAX presentation. It MUST be
## called after TrialRuntime's validated, epoch-current decoded snapshot.
## Never gates gameplay actions, changes yaw/position, or starts an animation.
## Direction is reliable only on a consecutive tick containing the new
## committed action; later movement overwrites the wire yaw.
const InputCode=preload("res://combat_input.gd")
const Protocol=preload("res://trial_protocol.gd")
const COMBAT_PHASES=["outpost","wave","wilds","frontier","reservoir"]
var last:Dictionary={}
func clear():last.clear()

func observe(row:Dictionary,tick:int,epoch:int,phase:String,gear:Vector3i,build:int,
 rendered_yaw:float,rendered_pos:Vector3,displayed_serial:int,displayed_age:float,
 displayed_valid:bool,link_valid:bool)->Dictionary:
 # Validation here is additional conservative presentation guard only.
 # Existing authority/snapshot checks remain the authority boundary.
 var result:Dictionary={"clear_history":false,"receipt":false,"allow_upper_continuity":false,"direction_valid":false,"reason":"no new action"}
 if not link_valid or epoch<0 or tick<0 or phase not in COMBAT_PHASES or row.is_empty() or not row.get("p") is Vector3 or not row.p.is_finite() or not is_finite(float(row.get("yaw",NAN))) or not is_finite(float(row.get("hp",NAN))) or not is_finite(float(row.get("travel_lock",NAN))) or not rendered_pos.is_finite() or not is_finite(rendered_yaw) or int(row.get("id",0))<=0 or int(row.get("action_id",-1))<0 or int(row.get("style",-1)) not in [0,1,2,3] or row.get("people",-1)!=0 or gear.x<0 or gear.x>2 or gear.y<0 or gear.y>2 or gear.z<0 or gear.z>2:
  clear()
  result.clear_history=true;result.reason="invalid context"
  return result
 if row.hp<=0 or row.travel_lock>0.:
  clear();result.clear_history=true;result.reason="down or travel";return result
 # Ignore repeated display of a retained snapshot; do not overwrite the
 # last accepted context or let the same serial manufacture a new seam.
 var same_scope:bool=not last.is_empty() and epoch==last.epoch and row.id==last.id and phase==last.phase and gear==last.gear and row.style==last.style
 if same_scope and tick<last.tick:
  result.reason="older snapshot";return result
 # Check even a retained display snapshot: an independent presentation
 # reset cannot carry prior additive history into a root snap.
 if rendered_pos.distance_to(row.p)>4.:
  clear();result.clear_history=true;result.reason="root snap";return result
 if same_scope and tick==last.tick:
  if row.action_id!=last.serial or Protocol.visual_action(row,true)!=last.kind:
   clear();result.clear_history=true;result.reason="conflicting retained snapshot"
  return result
 var prior:=last
 last={"id":row.id,"epoch":epoch,"phase":phase,"gear":gear,"style":row.style,"tick":tick,"serial":row.action_id,"kind":Protocol.visual_action(row,true)}
 if prior.is_empty() or prior.id!=row.id or prior.epoch!=epoch or prior.phase!=phase or prior.gear!=gear or prior.style!=row.style:
  result.clear_history=true;result.reason="new identity, epoch, phase or fit";return result
 # Unknown travel / gap must never transport stale additive state.
 if tick!=int(prior.tick)+1:
  result.clear_history=true;result.reason="snapshot gap";return result
 if row.action_id==prior.serial:
  if Protocol.visual_action(row,true)!=prior.kind:
   clear();result.clear_history=true;result.reason="conflicting action serial"
  return result
 if row.action_id!=int(prior.serial)+1:
  result.clear_history=true;result.reason="serial gap or reset";return result
 if Protocol.visual_action(row,true)!=4:
  return result
 result.receipt=true
 # 3255 legacy behavior isn't signed directional receipt evidence. Also,
 # absence of a real preceding postmodifier sample is not a reason to
 # invent one from the current base.
 if build<InputCode.DIRECTIONAL_DODGE_BUILD:
  result.clear_history=true;result.reason="legacy directional build";return result
 var heading:=Vector3.FORWARD.rotated(Vector3.UP,float(row.yaw))
 var local:=heading.rotated(Vector3.UP,-rendered_yaw)
 result.direction_valid=true
 result["heading_world"]=heading
 result["heading_actor_local"]=Vector2(local.x,-local.z) # right+, forward+
 result["serial"]=row.action_id
 var age_ok:=is_finite(displayed_age) and displayed_age>=0. and displayed_age<=.08
 if prior.kind in [1,2,3,6] and displayed_valid and age_ok and displayed_serial==prior.serial:
  result.allow_upper_continuity=true;result.reason="observed adjacent commit and displayed previous pose"
 else:
  result.clear_history=true;result.reason="no matching displayed previous action"
 return result
