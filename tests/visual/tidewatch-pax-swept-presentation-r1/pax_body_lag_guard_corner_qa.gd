extends SceneTree
const Guard=preload("res://pax_body_lag_guard_trial.gd")
const Tide=preload("res://tidewatch_sites.gd")
var g=Guard.new(.85)
var count:=0
var failures:Array[String]=[]
func ck(ok:bool,msg:String):
 count+=1
 if not ok:failures.append(msg);printerr(msg)
func vec(v:Vector3)->Array:return [v.x,v.y,v.z]
func v3(p:Vector2)->Vector3:return Tide.SITE+Vector3(p.x,0,p.y)
func _initialize():
 var rows:Array=[]
 # Convex corner clearance is not transitive: every point may be clear,
 # and both routes via an outside root clear, while their direct chord clips.
 for rect:Rect2 in Tide.BOXES:
  for corner:Vector2 in [rect.position,rect.end,Vector2(rect.position.x,rect.end.y),Vector2(rect.end.x,rect.position.y)]:
   var outward:Vector2=(corner-rect.get_center()).sign()
   for size in [.60,.64,.70]:
    var a:=v3(corner+Vector2(outward.x*size,0))
    var b:=v3(corner+Vector2(0,outward.y*size))
    var c:=v3(corner+outward*.65)
    if not g.segment(a,c) or not g.segment(c,b) or g.segment(a,b) or a.distance_to(c)>.85 or b.distance_to(c)>.85:continue
    var sweep:Dictionary=g.check_candidate(c,a,c,c,b-c)
    var target:Dictionary=g.check_candidate(c,c,c,b,a-c)
    var zero:Dictionary=g.check_candidate(c,a,b,b,c-b)
    var base:Dictionary=g.check_candidate(a,a,b,b,Vector3.ZERO)
    ck(not sweep.admitted and sweep.reason=="previous body sweep" and sweep.offset==Vector3.ZERO and not sweep.hold_required,"previous mesh proxy chord")
    ck(not target.admitted and target.reason=="body to observed target" and target.offset==Vector3.ZERO and not target.hold_required,"to observed target chord")
    ck(not zero.admitted and zero.reason=="zero fallback path" and zero.offset==Vector3.ZERO and zero.hold_required,"zero fallback unresolved")
    ck(not base.admitted and base.reason=="base root path" and base.hold_required,"original root crossing unresolved")
    rows.append({"old_body_or_target_a":vec(a),"candidate_or_target_b":vec(b),"outside_root_c":vec(c),"size_m":size,"rejections":[sweep.reason,target.reason,zero.reason,base.reason]})
 ck(rows.size()>0,"nontransitive corner cases exist")
 var result={"status":"Synthetic exact Tidewatch geometry convex corner counterexamples; no actual skin/terrain/rendering.","corner_cases":rows.size(),"checks":count,"failures":failures,"rows":rows}
 var f:=FileAccess.open(OS.get_cmdline_user_args()[0],FileAccess.WRITE);f.store_string(JSON.stringify(result,"  "));f.close()
 print(JSON.stringify({"corner_cases":rows.size(),"checks":count,"failures":failures}));quit(0 if failures.is_empty() else 1)
