extends SceneTree
# Actual combined Outpost scene and imported MultiMeshes; estimates before
# culling/shadows/importer implicit LOD, not frame time or GPU buffer readback.
const Game=preload("res://game.gd")
const Outpost=preload("res://realm_outpost.gd")
const Reach=preload("res://reach_art.gd")
var checks:=0
var failures:Array=[]
func _initialize():run.call_deferred()
func ck(ok:bool,why:String):
 checks+=1
 if not ok:failures.append(why);push_error(why)
func triangles(m:Mesh)->int:
 var n:=0
 for i in m.get_surface_count():
  var a:=m.surface_get_arrays(i)
  n+=a[Mesh.ARRAY_INDEX].size()/3 if a[Mesh.ARRAY_INDEX]!=null and a[Mesh.ARRAY_INDEX].size()>0 else a[Mesh.ARRAY_VERTEX].size()/3
 return n
func sum_tree(node:Node3D)->Dictionary:
 var tiers:=[0,0,0]
 var total:=0
 var groups:=0
 for c in node.cells:
  ck(c.mm.instance_count==c.rows,"unchanged tree group count")
  ck(c.mm.mesh==c.meshes[c.lod],"actual active tier resource")
  ck(c.mm.custom_aabb==c.custom_bounds,"stable native CPU AABB")
  total+=triangles(c.mm.mesh)*c.rows
  tiers[c.lod]+=c.rows
  groups+=1
 return {"triangles":total,"tiers":tiers,"groups":groups}
func sum_cover(node:Node3D)->Dictionary:
 var count:=0
 var groups:=0
 var total:=0
 for patch in node.patches.values():
  for child:MultiMeshInstance3D in patch.get_children():
   count+=child.multimesh.instance_count
   groups+=1
   total+=triangles(child.multimesh.mesh)*child.multimesh.instance_count
 return {"triangles":total,"instances":count,"groups":groups}
func run():
 var args:=OS.get_cmdline_user_args()
 if not "--isolated-local-qa" in args or not OS.get_user_data_dir().contains("macro-tree-qa"):quit(3);return
 var budget:="--budget" in args
 var g:=Game.new()
 var scene:=Node3D.new();root.add_child(scene);g.world=scene;g.atmosphere(0)
 var world:=g.node(scene,Vector3.ZERO);world.name="Windreach";g.world=world
 Outpost.create(g,false,true)
 var tree:=world.get_node_or_null("TidewatchOrganicCanopiesR2")
 var cover:=world.get_node_or_null("NaturalGroundCover")
 ck(tree!=null and cover!=null,"actual scene mounts both tree and ground cover")
 if tree==null or cover==null:quit(1);return
 tree.set_process(false)
 cover.set_process(false)
 var proto:=tree.has_method("sample_camera")
 ck(not budget or proto,"optional profile only on prototype")
 if proto:tree.set_budget_profile(budget)
 ck(tree.cells.size()==20 and Reach.cached_tree_plan.roots.size()==32,"32 retained tree roots / 20 actual groups")
 var pins=JSON.parse_string(FileAccess.get_file_as_string("res://tests/macro_tree_route_camera_pins.json"))
 var rows:Array=[]
 for p in pins:
  var eye:=Vector3(p.eye[0],p.eye[1],p.eye[2])
  tree.update_for_camera(Vector3(2000,0,2000))
  tree.update_for_camera(eye)
  cover.follow(eye,true)
  ck(cover.patches.size()==25,"cover stream cap")
  var t:=sum_tree(tree)
  var c:=sum_cover(cover)
  ck(t.tiers[0]+t.tiers[1]+t.tiers[2]==32,"all 32 roots in selected tiers")
  if not budget and p.has("expect_art_triangles"):ck(t.triangles==p.expect_art_triangles,"exact independent Art camera budget")
  rows.append({"name":p.name,"tree":t,"cover":c,"total_potential":t.triangles+c.triangles})
 if proto:
  tree.set_budget_profile(false)
  var c:Dictionary=tree.cells[0]
  var center:Vector3=c.center
  tree.update_for_camera(center+Vector3(100,0,0))
  tree.camera_sampled=false
  ck(tree.sample_camera(center,.001) and c.lod==0,"first active camera settles immediately")
  ck(not tree.sample_camera(center+Vector3(.1,0,0),.001),"small movement respects cadence")
  ck(tree.sample_camera(center+Vector3(80,0,0),.001) and c.lod==2,"large camera cut settles immediately")
  ck(tree.sample_camera(center,.001) and c.lod==0,"return cut settles immediately")
  tree.set_budget_profile(true)
  ck(tree.sample_camera(center+Vector3(13,0,0),.001),"profile switch processed immediately")
  # Far->mid->near, near->mid->far with conservative hysteresis.
  for cell in tree.cells:
   var at:Vector3=cell.center
   tree.update_for_camera(at+Vector3(90,0,0))
   for spec in [[30.,2],[27.,1],[12.,1],[10.,0],[16.,0],[18.,1],[33.,1],[35.,2]]:
    tree.update_for_camera(at+Vector3(spec[0],0,0))
    ck(cell.lod==spec[1] and cell.mm.instance_count==cell.rows,"budget hysteresis at "+str(spec[0]))
  tree.set_budget_profile(false)
  ck(tree.sample_camera(center,.001) and c.lod==0,"restore normal profile")
 var report={"status":"HEADLESS_CPU_GEOMETRY_ESTIMATE_ONLY","checks":checks,"failures":failures,"profile":"budget" if budget else "normal","prototype":proto,"cameras":rows}
 var f:=FileAccess.open("user://macro-tree-route-budget.json",FileAccess.WRITE);f.store_string(JSON.stringify(report,"  "));f.close()
 print("Combined macro tree + cover ",checks," checks; ",failures.size()," failures; ",rows.size()," exact camera positions; ",report.profile)
 scene.free();g.world=null;g.free()
 quit(0 if failures.is_empty() else 1)
