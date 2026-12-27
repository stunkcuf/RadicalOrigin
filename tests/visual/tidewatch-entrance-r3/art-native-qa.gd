extends SceneTree
const G=preload("res://game.gd")
const Reach=preload("res://reach_art.gd")
const Region=preload("res://region_art.gd")
const Before=preload("res://tests/tidewatch_lantern_baseline_region.gd")
const Land=preload("res://eldryth_land.gd")
const Sites=preload("res://settlement_sites.gd")
const Outpost=preload("res://realm_outpost.gd")
const Missing="res://assets/missing_lantern_r3.glb"
var checks:=0
var failures:=0
var info:Dictionary={}
func ck(ok:bool,msg:String):
 checks+=1
 if not ok:
  failures+=1
  if failures<=30:push_error(msg)
func xyz(v:Vector3)->Array:return [v.x,v.y,v.z]
func _initialize():run.call_deferred()
func count(m:Mesh)->int:
 var n:=0
 for i in m.get_surface_count():
  var a:=m.surface_get_arrays(i)
  n+=int((a[Mesh.ARRAY_INDEX].size() if a[Mesh.ARRAY_INDEX]!=null else a[Mesh.ARRAY_VERTEX].size())/3)
 return n
func material_surfaces(m:Mesh)->Dictionary:
 var out:Dictionary={}
 for i in m.get_surface_count():out[m.surface_get_material(i).resource_name]=i
 return out
func triangle_geometry(v:PackedVector3Array,idx:PackedInt32Array,adjust:bool)->Array:
 var rows:Array=[]
 for i in range(0,idx.size(),3):
  var line:Array=[]
  for j in range(3):
   var p:=v[idx[i+j]]
   if adjust and absf(p.y)<.000001:p.y=-.060
   line.append("%d,%d,%d"%[roundi(p.x*100000),roundi(p.y*100000),roundi(p.z*100000)])
  line.sort();rows.append("|".join(line))
 rows.sort()
 return rows
func same_triangles_approx(av:PackedVector3Array,ai:PackedInt32Array,bv:PackedVector3Array,bi:PackedInt32Array)->bool:
 if ai.size()!=bi.size():return false
 var buckets:Dictionary={}
 for i in range(0,bi.size(),3):
  var c:Vector3=(bv[bi[i]]+bv[bi[i+1]]+bv[bi[i+2]])/3.
  var k:=Vector3i(floori(c.x*100.),floori(c.y*100.),floori(c.z*100.))
  if not buckets.has(k):buckets[k]=[]
  buckets[k].append(i)
 for i in range(0,ai.size(),3):
  var c:Vector3=(av[ai[i]]+av[ai[i+1]]+av[ai[i+2]])/3.
  var k:=Vector3i(floori(c.x*100.),floori(c.y*100.),floori(c.z*100.))
  var match_found:=false
  for x in range(-1,2):
   for y in range(-1,2):
    for z in range(-1,2):
     var key:=k+Vector3i(x,y,z)
     if match_found or not buckets.has(key):continue
     for off in buckets[key]:
      var okay:=true
      for j in range(3):
       var best:=INF
       for l in range(3):best=minf(best,av[ai[i+j]].distance_squared_to(bv[bi[off+l]]))
       if best>.0002*.0002:okay=false
      if okay:
       buckets[key].erase(off);match_found=true;break
  if not match_found:return false
 return true
func mesh_qa(original:Mesh,revised:Mesh,kind:String):
 var old:=material_surfaces(original)
 var new:=material_surfaces(revised)
 var expected_surfaces:int={"StreetLantern":6,"EntrancePier":8,"Wall":3,"WallCrown":3}[kind]
 ck(old.size()==expected_surfaces and new.size()==expected_surfaces,"exact surface count")
 var expected_triangles:int={"StreetLantern":1072,"EntrancePier":2960,"Wall":1232,"WallCrown":1320}[kind]
 ck(count(original)==expected_triangles and count(revised)==expected_triangles,"exact triangles")
 ck(revised.get_aabb().position.is_equal_approx(original.get_aabb().position-Vector3.UP*.060),"lower 60 mm")
 ck(revised.get_aabb().end.is_equal_approx(original.get_aabb().end),"unchanged top and width")
 var rows:Array=[]
 for key in old:
  ck(new.has(key),"material mapping "+key)
  if not new.has(key):continue
  var a:=original.surface_get_arrays(old[key]);var b:=revised.surface_get_arrays(new[key])
  ck(original.surface_get_material(old[key])==revised.surface_get_material(new[key]),"exact shared original runtime PBR "+key)
  var v:PackedVector3Array=b[Mesh.ARRAY_VERTEX];var uv:PackedVector2Array=b[Mesh.ARRAY_TEX_UV];var normals:PackedVector3Array=b[Mesh.ARRAY_NORMAL];var tangents:PackedFloat32Array=b[Mesh.ARRAY_TANGENT];var idx:PackedInt32Array=b[Mesh.ARRAY_INDEX]
  ck(v.size()==uv.size() and v.size()==normals.size() and v.size()*4==tangents.size(),"normal/tangent/UV arrays")
  ck(idx.size()==a[Mesh.ARRAY_INDEX].size(),"same triangle index count")
  var finite:=true;var collapsed:=0;var uv_degen:=0
  for i in v.size():
   finite=finite and v[i].is_finite() and uv[i].is_finite() and normals[i].is_finite() and absf(normals[i].length()-1.0)<.02
  for i in range(0,idx.size(),3):
   var j:=idx[i];var k:=idx[i+1];var l:=idx[i+2]
   if (v[k]-v[j]).cross(v[l]-v[j]).length_squared()<1e-18:collapsed+=1
   if absf((uv[k]-uv[j]).cross(uv[l]-uv[j]))<1e-12:uv_degen+=1
  ck(finite and collapsed==0,"finite geometry "+key)
  var old_uv:PackedVector2Array=a[Mesh.ARRAY_TEX_UV];var old_idx:PackedInt32Array=a[Mesh.ARRAY_INDEX];var old_degen:=0
  for i in range(0,old_idx.size(),3):
   var j:=old_idx[i];var k:=old_idx[i+1];var l:=old_idx[i+2]
   if absf((old_uv[k]-old_uv[j]).cross(old_uv[l]-old_uv[j]))<1e-12:old_degen+=1
  ck(uv_degen==0,"no collapsed UV triangles "+key)
  if key.ends_with("slate") or key.ends_with("wave enamel"):
   ck(old_degen==idx.size()/3 and uv_degen==0,"recovered all original collapsed UVs "+key)
   ck(same_triangles_approx(a[Mesh.ARRAY_VERTEX],a[Mesh.ARRAY_INDEX],v,idx),"roof/enamel geometry unchanged within 0.2mm native quantization")
  elif not key.ends_with("stone"):
   ck(a[Mesh.ARRAY_VERTEX]==b[Mesh.ARRAY_VERTEX] and a[Mesh.ARRAY_INDEX]==b[Mesh.ARRAY_INDEX] and a[Mesh.ARRAY_TEX_UV]==b[Mesh.ARRAY_TEX_UV],"exact unchanged native nonstone geometry and UV "+key)
  else:
   var av:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
   var vv:=av.duplicate()
   for i in vv.size():
    if vv[i].y<({"StreetLantern":.00001,"EntrancePier":.03501,"Wall":.02501,"WallCrown":.02501}[kind]):vv[i].y-=.060
   ck(same_triangles_approx(vv,a[Mesh.ARRAY_INDEX],v,idx),"only lower native stone triangles moved within 0.2mm")
  rows.append({"material":key,"triangles":idx.size()/3,"uv_degenerate_original":old_degen,"uv_degenerate_revised":uv_degen})
 info[kind+"_surfaces"]=rows
 var old_lod:=0;var new_lod:=0
 for s in original.get("_surfaces"):
  if s.has("lods"):old_lod+=s.lods.size()
 for s in revised.get("_surfaces"):
  if s.has("lods"):new_lod+=s.lods.size()
 ck(new_lod>0,"native auto LOD data present")
 info[kind+"_lod_old_buffer_entries"]=old_lod;info[kind+"_lod_new_buffer_entries"]=new_lod
func capture(g:Node,i:int,street:bool,baseline:bool,path:String=Region.TIDEWATCH_ENTRANCE_R3_PATH,entrance:String=Region.TIDEWATCH_ENTRANCE_PATH)->Dictionary:
 var w:=Node3D.new();root.add_child(w);g.world=w;g.obstacles=[] as Array[Vector3]
 var roots:Array[Node3D]=Before.fortification(g,i,entrance,street) if baseline else Region.fortification(g,i,entrance,street,path)
 var arr:Array=[];var children:Array=[];var fixtures:Array=[];var labels:Array=[];var shared:Mesh=null;var gate:Array=[]
 for l in roots:
  arr.append(xyz(l.position))
  var lamp:=l.find_child("StreetLantern",false,false) as MeshInstance3D
  if lamp!=null:
   if shared==null:shared=lamp.mesh
   ck(shared==lamp.mesh,"eight lamps share one mesh")
   children.append([xyz(lamp.position),xyz(lamp.mesh.get_aabb().position),xyz(lamp.mesh.get_aabb().size)])
 for n:MeshInstance3D in w.find_children("*","MeshInstance3D",true,false):
  if n.name=="StreetLantern":continue
  if n.name in ["EntrancePier","Wall","WallCrown"]:
   gate.append([str(n.name),xyz(n.global_position),xyz(n.mesh.get_aabb().position),xyz(n.mesh.get_aabb().end),count(n.mesh)])
   continue
  fixtures.append([xyz(n.global_position),xyz(n.mesh.get_aabb().position),xyz(n.mesh.get_aabb().size),count(n.mesh)])
 for l:Label3D in w.find_children("*","Label3D",true,false):labels.append([l.text,xyz(l.global_position),l.visibility_range_end])
 ck(roots.size()==8 and w.find_children("*","CollisionObject3D",true,false).is_empty(),"same eight roots, no added collision")
 var result:={"roots":arr,"obstacles":g.obstacles.duplicate(),"children":children,"fixtures":fixtures,"labels":labels,"gate":gate}
 w.free()
 return result
func run():
 # Standalone exported revision contains exact embedded original PBR maps and mips.
 var kit:Node3D=(load(Region.TIDEWATCH_ENTRANCE_R3_PATH) as PackedScene).instantiate()
 var textures:Dictionary={}
 for n:MeshInstance3D in kit.find_children("*","MeshInstance3D",true,false):
  for i in n.mesh.get_surface_count():
   var m:=n.mesh.surface_get_material(i) as StandardMaterial3D
   ck(m!=null,"native PBR surface")
   if m==null:continue
   for t:Texture2D in [m.albedo_texture,m.roughness_texture,m.normal_texture]:
    if t==null:continue
    var im:=t.get_image()
    ck(im!=null and im.get_mipmap_count()==(10 if im.get_width()==1024 else 9),"full native mip chain")
    textures[t.resource_path]=im.get_mipmap_count()
 var partial:=Node3D.new()
 var lamp:=MeshInstance3D.new();lamp.name="StreetLantern";lamp.mesh=(kit.find_child("StreetLantern",true,false) as MeshInstance3D).mesh
 partial.add_child(lamp);lamp.owner=partial
 var pack:=PackedScene.new();pack.pack(partial);partial.free()
 var partial_path:="user://qa_entrance_partial_r3.tscn"
 ck(ResourceSaver.save(pack,partial_path)==OK,"construct partial QA fixture")
 kit.free()
 info["standalone_texture_objects"]=textures.size()
 var old:=Region.tidewatch_entrance_meshes()
 var new:=Region.tidewatch_entrance_r3(old)
 ck(new["StreetLantern"]!=old["StreetLantern"] and new["EntrancePier"]!=old["EntrancePier"] and new["Wall"]!=old["Wall"] and new["WallCrown"]!=old["WallCrown"],"complete R3 selected")
 if new["StreetLantern"]==old["StreetLantern"]:quit(1);return
 for kind in Region.TIDEWATCH_ENTRANCE_KINDS:mesh_qa(old[kind],new[kind],kind)
 for p in [Missing,Region.TIDEWATCH_ENTRANCE_PATH,"res://assets/tidewatch_r1/tidewatch_trade_cottage.glb",partial_path]:
  ck(Region.tidewatch_entrance_r3(old,p)==old,"absent/wrong/old/partial kit exact fallback")
 DirAccess.remove_absolute(partial_path)
 var g:=G.new()
 var contacts:Array=[]
 for i in range(7):
  for mode in [false,true]:
   var bef:=capture(g,i,mode,true)
   var aft:=capture(g,i,mode,false)
   var fallback:=capture(g,i,mode,false,Missing)
   ck(bef==fallback,"missing R3 is exact prior fortification")
   for key in ["roots","obstacles","fixtures","labels"]:ck(bef[key]==aft[key],"unchanged "+key)
   if i!=0 or not mode:
    ck(bef==aft,"unchanged other six towns and original slab path")
    continue
   ck(bef.gate.size()==6 and aft.gate.size()==6,"same original six gate meshes")
   for n in range(6):
    var og:Array=bef.gate[n];var ng:Array=aft.gate[n]
    ck(og[0]==ng[0] and og[1]==ng[1] and og[3]==ng[3] and og[4]==ng[4],"original gate identity/anchor/upper bounds/triangles")
    var p:=Sites.POINTS[0]+Vector3(og[1][0],0,og[1][2])
    var h:=Reach.cover_height(p)-.045
    ck(absf(og[2][1]-h-.045)<.0001 and absf(h-ng[2][1]-.015)<.0001,"actual gate terrain contact 15 mm")
    contacts.append({"kind":og[0],"world":xyz(p),"visual_ground_m":h,"old_bottom_m":og[2][1],"new_bottom_m":ng[2][1],"old_gap_m":og[2][1]-h,"seating_m":h-ng[2][1]})
   for n in range(8):
    var pos:Vector3=Sites.POINTS[0]+Vector3(bef.roots[n][0],0,bef.roots[n][2])
    var h:=Reach.cover_height(pos)-.045
    var base_old:float=bef.children[n][1][1]
    var base_new:float=aft.children[n][1][1]
    ck(absf(base_old-h-.045)<.0001 and absf(h-base_new-.015)<.0001,"actual sampled lamp surface seats 15 mm")
    ck(bef.children[n][0]==aft.children[n][0],"unchanged local mesh identity pivot")
    for x in [-.345,0.,.345]:
     for z in [-.345,0.,.345]:
      ck(absf(Reach.cover_height(pos+Vector3(x,0,z))-.045-h)<.0001,"footprint has flat sampled ground")
    contacts.append({"kind":"StreetLantern","world":xyz(pos),"visual_ground_m":h,"old_bottom_m":base_old,"new_bottom_m":base_new,"old_gap_m":base_old-h,"seating_m":h-base_new})
 var b_missing:=capture(g,0,true,true,Missing,Missing)
 var a_missing:=capture(g,0,true,false,Region.TIDEWATCH_ENTRANCE_R3_PATH,Missing)
 ck(a_missing==b_missing,"missing whole entrance kit keeps primitives")
 var world:=Node3D.new();root.add_child(world);g.world=world;g.obstacles=[] as Array[Vector3];world.set_meta("tidewatch_street_terrain",true)
 var all_roots:=Reach.towns(g)
 ck(all_roots.size()==70,"actual full Reach town assembly, original 70 roots")
 var t:=world.get_node("Town0")
 var lanterns:=t.find_children("StreetLantern","MeshInstance3D",true,false)
 ck(lanterns.size()==8 and t.get_meta("colliders")==Sites.original_town_obstacles(),"actual Tidewatch assembly and all 29 exact circles")
 for item in lanterns:ck(item.mesh==new["StreetLantern"] and item.get_parent() in all_roots,"shared selected R3, original camera-hide root")
 var piers:=t.find_children("EntrancePier","MeshInstance3D",true,false)
 ck(piers.size()==2 and piers.all(func(n):return n.mesh==new["EntrancePier"]),"two original piers share revised mesh")
 for kind in ["Wall","WallCrown"]:
  var walls:=t.find_children(kind,"MeshInstance3D",true,false)
  ck(walls.size()==2 and walls.all(func(n):return n.mesh==new[kind]),"two original wall pieces share revised mesh")
 if lanterns.size()>0:
  var l:Node3D=lanterns[0].get_parent()
  var p:=l.global_position
  Outpost.clear_view({"hearth_posts":all_roots},p+Vector3(0,1,-2),p+Vector3(0,1,2))
  ck(not l.visible,"original obstruction hide")
  Outpost.clear_view({"hearth_posts":all_roots},p+Vector3(0,1,90),p+Vector3(0,1,100))
  ck(l.visible,"original obstruction restores")
 world.free();g.free()
 info["contacts"]=contacts
 info["checks"]=checks;info["failures"]=failures;info["status"]="HEADLESS_TECHNICAL_ONLY"
 var f:=FileAccess.open("../Tidewatch-Entrance-R3-Native-QA.json",FileAccess.WRITE);f.store_string(JSON.stringify(info,"\t"));f.close()
 print("Entrance R3 headless checks ",checks," failures ",failures)
 quit(0 if failures==0 else 1)
