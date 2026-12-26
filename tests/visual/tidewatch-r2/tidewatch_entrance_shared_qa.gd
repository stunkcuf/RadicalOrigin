extends SceneTree
const Game=preload("res://game.gd")
const Art=preload("res://entrance_art_r2_region_art.gd")
const Base=preload("res://entrance_baseline_region_art.gd")
const Eng=preload("res://region_art.gd")
const Cover=preload("res://ground_cover.gd")
const Reach=preload("res://reach_art.gd")
const Land=preload("res://eldryth_land.gd")
const Sim=preload("res://trial_sim.gd")
var checks:=0
var failures:=0
var host:Node3D
func _initialize():run.call_deferred()
func check(ok:bool,label_:String):
 checks+=1
 if not ok:
  failures+=1
  push_error(label_)
func describe(world:Node3D,lamps:Array,g:Node)->Dictionary:
 var d:={"models":[],"colliders":g.obstacles.duplicate(),"lamps":[],"labels":[],"triangles":0,"surfaces":0,"textures":{},"materials":{},"mesh_ids":{},"lights":0}
 for lamp:Node3D in lamps:d.lamps.append(lamp.global_position)
 for l:Label3D in world.find_children("*","Label3D",true,false):d.labels.append([l.text,l.global_transform,l.visibility_range_end])
 for n:MeshInstance3D in world.find_children("*","MeshInstance3D",true,false):
  if n.mesh==null:continue
  if str(n.name) in Eng.TIDEWATCH_ENTRANCE_KINDS:
   d.models.append([str(n.name),n.global_transform,n.mesh.get_aabb(),n.cast_shadow])
   if not d.mesh_ids.has(str(n.name)):d.mesh_ids[str(n.name)]={}
   d.mesh_ids[str(n.name)][n.mesh.get_instance_id()]=true
   for i in range(n.mesh.get_surface_count()):
    var m:=n.mesh.surface_get_material(i) as StandardMaterial3D
    if m!=null:
     d.materials[m.get_instance_id()]=true
     for tex in [m.albedo_texture,m.normal_texture,m.roughness_texture]:
      if tex!=null:d.textures[tex.get_instance_id()]=true
   check(n.transform.is_equal_approx(Transform3D.IDENTITY),"unchanged local mesh transform")
  for i in range(n.mesh.get_surface_count()):
   var a=n.mesh.surface_get_arrays(i)
   var ids=a[Mesh.ARRAY_INDEX]
   d.triangles+=int((ids.size() if ids!=null and not ids.is_empty() else a[Mesh.ARRAY_VERTEX].size())/3)
   d.surfaces+=1
 d.lights=world.find_children("*","Light3D",true,false).size()
 return d
func fixture(g:Node,script:GDScript,path:="",whole:=false)->Dictionary:
 var w:=Node3D.new();w.position=Land.SITES[0];host.add_child(w)
 g.world=w;g.obstacles=[] as Array[Vector3]
 if whole:script.settlement(g,0)
 var lamps:Array[Node3D]=script.fortification(g,0,path) if not path.is_empty() else script.fortification(g,0)
 var d:=describe(w,lamps,g)
 # Preserve the temporary town until next-call resource identity is verified.
 return {"desc":d,"world":w}
func equals_geometry(a:Dictionary,b:Dictionary):
 for key in ["models","colliders","lamps","labels","triangles","surfaces","lights"]:check(a[key]==b[key],"exact "+key)
func run():
 if not OS.get_environment("XDG_DATA_HOME").contains("entrance-share-qa-"):
  push_error("isolated fixture required");quit(3);return
 var g:=Game.new()
 host=Node3D.new();root.add_child(host)
 var old:=fixture(g,Art)
 var new:=fixture(g,Eng)
 equals_geometry(old.desc,new.desc)
 check(new.desc.models.size()==14,"all fourteen exact mounts")
 check(new.desc.mesh_ids.size()==4,"four types")
 for k in new.desc.mesh_ids:check(new.desc.mesh_ids[k].size()==1,"single mesh identity for "+k)
 check(new.desc.textures.size()==15,"shared fifteen textures")
 check(new.desc.materials.size()==9,"expected nine shared material identities")
 print("Art-only mesh IDs by kind ",old.desc.mesh_ids,"; engineering shared by kind ",new.desc.mesh_ids,"; shared material ",new.desc.materials.size(),", textures ",new.desc.textures.size())
 var base:=fixture(g,Base)
 var missing:=fixture(g,Eng,"res://assets/tidewatch_entrance_r2/Missing.glb")
 equals_geometry(base.desc,missing.desc)
 check(missing.desc.models.is_empty() and missing.desc.triangles==3192,"missing kit complete primitive fallback")
 # An incomplete packed scene is only an isolated negative QA fixture.
 var partial:=Node3D.new()
 var piece:=MeshInstance3D.new();piece.name="EntrancePier";piece.mesh=BoxMesh.new()
 partial.add_child(piece);piece.owner=partial
 var ps:=PackedScene.new()
 check(ps.pack(partial)==OK,"pack partial fixture")
 partial.free()
 var p:="user://qa_partial_entrance.tscn"
 check(ResourceSaver.save(ps,p)==OK,"write isolated partial kit")
 check(Eng.tidewatch_entrance_meshes(p).is_empty(),"partial kit rejected atomically")
 var invalid:=fixture(g,Eng,p)
 equals_geometry(base.desc,invalid.desc)
 check(invalid.desc.models.is_empty(),"partial kit complete primitive fallback")
 # Real town including the original R1 houses/monument/labels, exact
 # fortification anchors. No authority or collision changes in this patch.
 var town_art:=fixture(g,Art,"",true)
 var town_eng:=fixture(g,Eng,"",true)
 equals_geometry(town_art.desc,town_eng.desc)
 check(town_eng.desc.models.size()==14,"full Tidewatch keeps all replacements")
 var expected:=Land.Sites.original_town_obstacles()
 check(town_eng.desc.colliders.size()==expected.size(),"complete original town collision metadata")
 for shape:Vector3 in expected:
  var match_:bool=false
  for actual:Vector3 in town_eng.desc.colliders:
   if actual.is_equal_approx(shape):match_=true;break
  check(match_,"exact authority circle") 
 print("Town collision circles ",town_eng.desc.colliders.size()," vs ",expected.size())
 # Actually load all retained R1 cottage and tower LODs from exact files.
 for world:Node3D in [town_art.world,town_eng.world]:
  var anchors:=world.find_children("TidewatchStream","Node3D",true,false)
  check(anchors.size()==11,"eleven original cottage and signal tower anchors")
  for anchor in anchors:
   anchor.stream_at(anchor.global_position+Vector3(0,2,10))
   check(is_instance_valid(anchor.model) and not anchor.distant,"exact near approved model loaded")
   anchor.stream_at(anchor.global_position+Vector3(0,2,80))
   check(is_instance_valid(anchor.model) and anchor.distant,"exact far approved model loaded")
   anchor.stream_at(anchor.global_position+Vector3(0,2,10))
   check(is_instance_valid(anchor.model) and not anchor.distant,"near model restored")
   anchor.stream_at(anchor.global_position+Vector3(0,0,400))
   check(not is_instance_valid(anchor.model),"far unload boundary")
 # The gateway center and street are passable in both directions via real authority walk.
 for x in [-1.5,0.,1.5]:
  for dir in [-1.,1.]:
   var pos:=Land.SITES[0]+Vector3(x,0,14. if dir>0. else 57.)
   for i in range(172):
    var dest:=pos+Vector3(0,0,.25*dir)
    check(Sim.static_walk(pos,Vector3(0,0,.25*dir),"outpost").is_equal_approx(dest),"central gate street traversal")
    pos=dest
 # Portal approach obstacles remain blocked; no new topology.
 for x in [-7.3,-4.9,-3.65,3.65,4.9,7.3]:
  var from:Vector3=Land.SITES[0]+Vector3(x,0,20.)
  check(not Sim.static_walk(from,Vector3(0,0,2.),"outpost").is_equal_approx(from+Vector3(0,0,2.)),"gate wall or pier collision")
 # Confirm no combined plant dressing sites intrude on any mounted gate/lamp
 # and deterministic 25-patch stream continues across the route.
 var cover:=Cover.new();host.add_child(cover)
 var total:=0
 for modern in [false,true]:
  var h:=func(p_:Vector3):return Reach.cover_height(p_,modern)
  cover.set_crossings(modern,h)
  for at:Vector3 in [Land.START,Vector3(150,0,-20),Land.SITES[0],Vector3(188,0,46),Vector3(188,0,63)]:
   cover.follow(at,true)
   await process_frame
   check(cover.patches.size()==25,"bounded actual cover stream")
   for k:Vector2i in cover.patches:
    for site in Cover.pocket_sites(k,h,modern):
     var q:Vector3=site[0]
     for m in town_eng.desc.models:
      var local_:Vector3=q-m[1].origin
      check(Vector2(local_.x,local_.z).length()>1.4,"pocket clear of entrance kit")
      total+=1
 print("Combined entrance checks ",checks," failures ",failures," pocket/model pair checks ",total)
 g.free()
 host.queue_free()
 await process_frame
 quit(0 if failures==0 else 2)
