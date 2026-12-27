extends SceneTree
const Sim=preload("res://trial_sim.gd")
const Sites=preload("res://settlement_sites.gd")
const Tide=preload("res://tidewatch_sites.gd")
const RADIUS:=.55
const CAPS:=[.35,.60,.85]
func _initialize():
 var circles=Sites.tidewatch_obstacles()
 var totals:=[0,0,0]
 var risk:=[0,0,0]
 var examples:=[]
 var accepted_steps:=0
 var start_count:=0
 for rect:Rect2 in Tide.BOXES:
  var anchors:=[Vector2(rect.position.x,rect.get_center().y),Vector2(rect.end.x,rect.get_center().y),Vector2(rect.get_center().x,rect.position.y),Vector2(rect.get_center().x,rect.end.y),rect.position,rect.end,Vector2(rect.position.x,rect.end.y),Vector2(rect.end.x,rect.position.y)]
  for anchor:Vector2 in anchors:
   var side:=(anchor-rect.get_center()).normalized()
   for extra:float in [.02,.15,.5]:
    var root:=anchor+side*(RADIUS+extra)
    if not Tide.local_segment(root,root,RADIUS,circles,false):continue
    start_count+=1
    var r3:=Tide.SITE+Vector3(root.x,0,root.y)
    for i in range(8):
     var heading:=Vector2.from_angle(i*TAU/8.)
     var lateral:=Vector2(-heading.y,heading.x)
     # Sample admitted small same-heading correction while a previous
     # body debt is still owed. This is a static geometry counterexample
     # search, not a live action path or character mesh collision test.
     for along:float in [.05,.10,.20]:
      for drift:float in [-.11,.0,.11]:
       var old:=root-heading*along-lateral*drift
       if not Tide.local_segment(old,root,RADIUS,circles,false):continue
       var old3:=Tide.SITE+Vector3(old.x,0,old.y)
       if Sim.static_walk(old3,r3-old3,"outpost",RADIUS).distance_to(r3)>0.0001:continue
       accepted_steps+=1
       for c in range(CAPS.size()):
        var body:Vector2=root-heading*float(CAPS[c])
        totals[c]+=1
        if not Tide.local_segment(root,body,RADIUS,circles,false):
         risk[c]+=1
         if examples.size()<12:
          examples.append({"cap":CAPS[c],"old":[old.x,old.y],"root":[root.x,root.y],"body":[body.x,body.y],"heading":[heading.x,heading.y],"along":along,"drift":drift})
 var result={"status":"Static Tidewatch native geometry counterexample search only; not action trajectory, terrain height, skinned body, physics, or rendered clearance.","radius":RADIUS,"clear_root_samples":start_count,"authority_admitted_small_steps":accepted_steps,"caps":CAPS,"candidate_checks":totals,"blocked_root_to_body":risk,"examples":examples,"conclusion":"A production body lag must not use the offset unconditionally. Guard swept clearance and actual character contact before any use."}
 var f=FileAccess.open(OS.get_cmdline_user_args()[0],FileAccess.WRITE)
 f.store_string(JSON.stringify(result,"  "))
 print(JSON.stringify(result))
 quit(0 if accepted_steps>0 and risk[0]>0 and risk[1]>0 and risk[2]>0 else 1)
