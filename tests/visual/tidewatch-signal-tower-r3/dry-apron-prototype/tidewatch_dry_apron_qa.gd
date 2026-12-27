extends SceneTree
## Exact native resource binding/terrain comparison + independent CPU reference
## for the candidate scalar weights. No render or GL shader execution claim.
const Game=preload("res://game.gd")
const Reach=preload("res://reach_art.gd")
const Path=preload("res://wilderness_paths.gd")
const Old="res://tests/east_exact_qa.gdshader"
const New=Reach.TIDEWATCH_EAST_SHADER
const Points=[Vector2(14,24),Vector2(26,24),Vector2(82,17),Vector2(134,24),Vector2(188,24),Vector2(188,46)]
var checks:=0
var failures:=0
func ck(ok:bool,m:String):
 checks+=1
 if not ok:failures+=1;push_error(m)
func _initialize():run.call_deferred()
func dist(q:Vector2,a:Vector2,b:Vector2)->float:
 return q.distance_to(Geometry2D.get_closest_point_to_segment(q,a,b))
func east(q:Vector2)->float:
 if not (q.x> -16. and q.x<218. and q.y> -13. and q.y<76.):return 0.
 var d:=1000.
 for i in range(Points.size()-1):d=minf(d,dist(q,Points[i],Points[i+1]))
 return 1.-smoothstep(14.,30.,d)
func weights(q:Vector2,y:float,d:float)->Vector2:
 var e:=east(q)
 var region:=maxf(e,1.-smoothstep(44.,76.,dist(q,Vector2(121,-52),Vector2(188,24))))
 var window:=e*smoothstep(108.,132.,q.x)*(1.-smoothstep(188.,210.,q.x))
 var old:=smoothstep(-.23,.12,y)
 var new:=lerpf(old,maxf(old,smoothstep(-.19,-.075,y)),window)
 var detail:=1.-smoothstep(50.,110.,d)
 return Vector2(old,new)*region*detail
func run():
 var args:=OS.get_cmdline_user_args()
 if not "--isolated-local-qa" in args or not OS.get_user_data_dir().contains("dry-apron-qa-"):
  quit(3);return
 var g:=Game.new()
 var w:=Node3D.new();root.add_child(w);g.world=w
 Reach.ground(g,true,Reach.TIDEWATCH_STREET_DIR,Old)
 var a:=w.get_node("BasinGround") as MeshInstance3D
 Reach.ground(g,true,Reach.TIDEWATCH_STREET_DIR,New)
 var b:=w.get_child(1) as MeshInstance3D
 var ma:=a.material_override as ShaderMaterial
 var mb:=b.material_override as ShaderMaterial
 ck(ma.shader.resource_path==Old and mb.shader.resource_path==New,"both exact shader resources loaded")
 ck(a.mesh==b.mesh and a.mesh.surface_get_arrays(0)==b.mesh.surface_get_arrays(0),"identical geometry, surface arrays, UV2")
 ck(a.transform==b.transform,"same native placement")
 for name in ["trail_albedo","trail_normal","trail_roughness","meadow_albedo","meadow_normal","meadow_roughness","paving_albedo","paving_normal","paving_roughness"]:
  var tex:Texture2D=ma.get_shader_parameter(name)
  ck(tex!=null and tex==mb.get_shader_parameter(name),"exact existing texture parameter "+name)
  ck(tex.get_image()!=null and tex.get_image().has_mipmaps(),"existing mips "+name)
 var increased:=0
 var unchanged:=0
 for x in range(-20,241,2):
  for z in range(-20,83,2):
   var q:=Vector2(x,z)
   for y in [-.28,-.23,-.19,-.12,-.045,.12,1.]:
    for d in [0.,35.,65.,110.,140.]:
     var v:=weights(q,y,d)
     ck(v.x>=0. and v.y<=1. and v.y>=v.x-.000001,"weight range, no weakening")
     var changed:=absf(v.x-v.y)>.000001
     if changed:increased+=1
     else:unchanged+=1
     if x<=108 or x>=210 or east(q)==0. or y<=-.19 or y>=.12 or d>=110.:
      ck(not changed,"unchanged protected band/height/distance")
 var samples:Array=[]
 for p in [Vector3(82,0,17),Vector3(108,0,20.5),Vector3(120,0,22.1),Vector3(134,0,24),Vector3(152,0,24),Vector3(176,0,24),Vector3(188,0,24),Vector3(188,0,40),Vector3(206,0,20),Vector3(188,0,-24)]:
  var y:=Reach.cover_height(p,true)-.045
  var u:=weights(Vector2(p.x,p.z),y,8.)
  samples.append({"p":[p.x,y,p.z],"road_axis_m":Path.nearest(p,32.),"old":u.x,"prototype":u.y})
  if p.x>=134 and p.x<=188 and p.z in [24.,40.]:
   if absf(y+.045)<.001:ck(u.y>u.x+.25,"actual level later road has stronger detail")
   else:ck(absf(u.y-u.x)<.000001,"elevated turn already receives full PBR; no correction needed")
  if y<=-.19:ck(absf(u.y-u.x)<.000001,"actual wet crest remains unchanged")
 var r:Dictionary={"status":"native bindings + CPU reference only; no GPU execution or scene fidelity clearance","checks":checks,"failures":failures,"increased":increased,"unchanged":unchanged,"samples":samples}
 var f:=FileAccess.open(args[-1],FileAccess.WRITE);f.store_string(JSON.stringify(r,"  "));f.close()
 print("DRY APRON ",checks," checks; ",failures," failures; ",increased," increased; ",unchanged," unchanged")
 w.free();g.free();quit(0 if failures==0 else 1)
