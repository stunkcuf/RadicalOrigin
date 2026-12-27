extends SceneTree
const Base=preload("res://tests/crossroads_baseline_cover.gd")
const Cover=preload("res://ground_cover.gd")
const Reach=preload("res://reach_art.gd")
var errors:Array=[]
var checks:=0
func _initialize():run.call_deferred()
func check(ok:bool,msg:String):
 checks+=1
 if not ok:errors.append(msg)
func counts(n:Node3D)->Dictionary:
 var list:Dictionary={}
 for child:MultiMeshInstance3D in n.get_children():
  var m:=child.multimesh
  var a:=m.mesh.surface_get_arrays(0)
  var idx:Variant=a[Mesh.ARRAY_INDEX]
  list[str(child.get_meta("coastal_kind",-1))+"/"+str(child.get_index())]=[m.instance_count,idx.size() if idx!=null else a[Mesh.ARRAY_VERTEX].size(),a[Mesh.ARRAY_VERTEX].size(),child.visibility_range_end,child.visibility_range_end_margin]
 return list
func run():
 if not "--isolated-local-qa" in OS.get_cmdline_user_args() or not OS.get_user_data_dir().contains("crossroads-qa"):quit(3);return
 var old:=Base.new();root.add_child(old)
 var new:=Cover.new();root.add_child(new)
 var ok:=Cover.new();root.add_child(ok)
 var height:Callable=func(p:Vector3):return Reach.cover_height(p,true)
 for n in [old,new,ok]:n.set_crossings(true,height)
 old.ensure_coastal_lod("res://absent-old-kit.glb")
 new.ensure_coastal_lod("res://absent-new-kit.glb")
 for k in [Vector2i(5,0),Vector2i(5,1),Vector2i(6,0),Vector2i(6,1),Vector2i(8,0),Vector2i(8,1)]:
  var a:=old.make_patch(k,false)
  var b:=new.make_patch(k,false)
  var c:=ok.make_patch(k,false)
  var additions:=Cover.turn_sites(k,height,true)
  check(not additions.is_empty(),"no candidate roots in tested cell "+str(k))
  check(not b.has_meta("coastal_far"),"partial kit tiered")
  check(c.has_meta("coastal_far"),"exact kit not tiered")
  check(counts(a)==counts(b),"fallback group mesh/count/range mismatch "+str(k))
  check(b.find_children("*","CollisionObject3D",true,false).is_empty() and c.find_children("*","CollisionObject3D",true,false).is_empty(),"unexpected collider")
  var full:=0;var baseline:=0
  for ch:MultiMeshInstance3D in c.get_children():full+=ch.multimesh.instance_count
  for ch:MultiMeshInstance3D in b.get_children():baseline+=ch.multimesh.instance_count
  check(full-baseline==additions.size(),"partial candidate or incorrect count")
  print(k," prior fallback == candidate fallback ",counts(a)==counts(b)," active roots ",baseline," -> ",full)
 print("Checks ",checks," failures ",errors.size()," ",errors)
 old.free();new.free();ok.free();quit(0 if errors.is_empty() else 1)
