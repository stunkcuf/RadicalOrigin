extends SceneTree
const Cover=preload("res://ground_cover.gd")
const Base=preload("res://tests/tidewatch_baseline_cover.gd")
const ArtR2=preload("res://tests/tidewatch_art_r2_cover.gd")
const Reach=preload("res://reach_art.gd")
const Land=preload("res://eldryth_land.gd")
const Sim=preload("res://trial_sim.gd")
var checks:=0
var failures:=0
func check(valid:bool,why:String):
 checks+=1
 if not valid:
  failures+=1
  push_error(why)
func _initialize(): run.call_deferred()
func count_near(placements:Array,p:Vector3)->int:
 var n:=0
 for site in placements:
  var xz:=Vector3(site[0].x,0,site[0].z)
  if xz.distance_to(p)<=16.:n+=1
 return n
func triangles(mesh:Mesh)->int:
 var sum:=0
 for i in range(mesh.get_surface_count()):
  var a:=mesh.surface_get_arrays(i)
  sum+=int((a[Mesh.ARRAY_INDEX].size() if a[Mesh.ARRAY_INDEX]!=null and not a[Mesh.ARRAY_INDEX].is_empty() else a[Mesh.ARRAY_VERTEX].size())/3)
 return sum
func run():
 var locations:=[Land.START,Vector3(135,0,-36),Vector3(150,0,-20),Vector3(165,0,0),Land.SITES[0],Vector3(204,0,2),Land.SITES[0]+Sim.Story.GUIDE]
 var compare_cells:Dictionary={}
 for p:Vector3 in locations+[Land.SITES[1],Land.SITES[2],Land.SITES[3],Land.SITES[4],Land.SITES[5],Land.SITES[6],Vector3.ZERO,Vector3(-100,0,180)]:
  var k:=Cover.key_at(p)
  for x in range(k.x-2,k.x+3):
   for z in range(k.y-2,k.y+3):compare_cells[Vector2i(x,z)]=true
 print("Unique cells ",compare_cells.size())
 var host:=Cover.new()
 root.add_child(host)
 host.ensure_meshes()
 host.ensure_coastal_meshes()
 for modern in [false,true]:
  var sample:=func(p:Vector3):return Reach.cover_height(p,modern)
  var old_all:Array=[]
  var combined_all:Array=[]
  var extra_all:Array=[]
  var seen:Dictionary={}
  var counts:Dictionary={}
  for k:Vector2i in compare_cells:
   var original:=Base.sites(k,sample,modern)
   var art:=ArtR2.sites(k,sample,modern)
   var added:=Cover.pocket_sites(k,sample,modern)
   var actual:=Cover.sites(k,sample,modern)
   check(original==art,"Art candidate unchanged seeded scatter "+str(k))
   check(actual==original+added,"original seed placement exactly retained "+str(k))
   check(added==Cover.pocket_sites(k,sample,modern),"deterministic extra "+str(k))
   old_all.append_array(original)
   combined_all.append_array(actual)
   extra_all.append_array(added)
   for site in added:
    var spot:=Vector3(site[0].x,0,site[0].z)
    check(Cover.key_at(spot)==k,"correct cell")
    check(not seen.has(spot),"one cell/point")
    seen[spot]=true
    check(Base.protected(spot,modern),"previously blank protected apron")
    check(not Cover.protected(spot,modern,true),"all inherited protections")
    check(Land.Sites.nearby(spot,78.)==0 and Land.Wild.edge(spot)<0,"Tidewatch dry basin only")
    check(Land.Wild.Trails.nearest(spot,12.,modern)>=8.,"road reserve")
    check(not Sim.FieldJobs.clear(spot,5.) and Sim.Camps.nearby(spot,21.)<0,"resource job and camp reserve")
    check(Sim.Land.Wild.Bridge.crossing(spot)<0,"no crossing")
    check(spot.distance_to(Sim.Herbs.point(Sim.Herbs.cell(spot)))>=4.5 and spot.distance_to(Sim.Veins.point(Sim.Veins.cell(spot)))>=5.,"gatherable protected")
    for s in Sim.Story.SHARDS:check(spot.distance_to(Land.SITES[0]+s)>=7.,"witness clear")
    for s in Sim.Story.HOMES:check(spot.distance_to(Land.SITES[0]+s)>=12.,"guardian area clear")
    var a:=Vector2(Land.START.x,Land.START.z)
    var b:=Vector2(Land.SITES[0].x,Land.SITES[0].z)
    var q:=Vector2(spot.x,spot.z)
    check(Geometry2D.get_closest_point_to_segment(q,a,b).distance_to(q)>=8.,"arrival sightline")
    check(spot.distance_to(Land.START)>=12.,"arrival platform clear")
    var l:=spot-Land.SITES[0]
    check(not (absf(l.x)<42. and l.z>=16. and l.z<=62.),"town core not planted")
    for rect in Land.Sites.Tidewatch.BOXES:check(not rect.grow(1.2).has_point(Vector2(l.x,l.z)),"approved building footprint clear")
    for ob in Land.Sites.tidewatch_obstacles():check(Vector2(l.x,l.z).distance_to(Vector2(ob.x,ob.z))>=ob.y+1.2,"settlement collision clearance")
    check(absf(float(site[0].y)-float(sample.call(spot))+.045)<.00002 and sample.call(spot)>=-.02,"actual triangle height dry")
    check(site[2]<=Cover.POCKET_SCALE_MAX and site[2]>=.54,"bounded scale")
    check(Sim.static_walk(spot,Vector3(.1,0,0),"outpost")==spot+Vector3(.1,0,0),"authority walk remains clear")
    for pocket in Cover.TIDEWATCH_POCKETS:
     if Vector2(pocket.x,pocket.z).distance_to(q)<=pocket.y:
      counts[pocket]=counts.get(pocket,0)+1
      break
  print("Mode ",modern," baseline ",old_all.size()," extras ",extra_all.size()," pockets ",counts)
  check(extra_all.size()<=Cover.TIDEWATCH_POCKETS.size()*Cover.POCKET_ATTEMPTS,"hard extra cap")
  check(extra_all.size()>=50 and counts.size()>=5,"meaningful additions across pockets")
  for loc in locations:
   print("Camera anchor ",loc," radius16 original ",count_near(old_all,loc)," candidate ",count_near(combined_all,loc))
  check(count_near(old_all,Vector3(150,0,-20))<count_near(combined_all,Vector3(150,0,-20)),"approach gains cover")
  check(count_near(old_all,Vector3(165,0,0))<count_near(combined_all,Vector3(165,0,0)),"midway gains cover")
  host.set_crossings(modern,sample)
  for loc:Vector3 in locations:
   host.follow(loc,true)
   await process_frame
   check(host.patches.size()==25 and host.get_child_count()==25,"actual stream bounded")
   var tris:=0
   var old_tris:=0
   var instances:=0
   var groups:=0
   for k in host.patches.keys():
    var node:Node3D=host.patches[k]
    var actual:=Cover.sites(k,sample,modern)
    var base:=Base.sites(k,sample,modern)
    var expected_counts:=[0,0,0]
    for p in actual:expected_counts[p[1]]+=1
    for p in base:old_tris+=triangles(host.coastal_meshes[p[1]] if Cover.coastal_patch(k) else host.meshes[p[1]])
    for child in node.get_children():
     check(child is MultiMeshInstance3D,"no collision/interaction child")
     check(child.get_child_count()==0,"vegetation purely visual")
     var mm:MultiMesh=child.multimesh
     var family:=-1
     for i in range(3):
      if mm.mesh==(host.coastal_meshes[i] if Cover.coastal_patch(k) else host.meshes[i]):family=i
     check(family>=0,"actual exact imported family")
     if family<0:continue
     check(mm.instance_count==expected_counts[family],"all placements represented")
     check(child.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and child.visibility_range_end==56.,"existing culling and shadow")
     instances+=mm.instance_count
     groups+=1
     tris+=mm.instance_count*triangles(mm.mesh)
   print("Stream ",loc," ",groups," groups ",instances," instances, prior R2 tris ",old_tris," pocket R2 tris ",tris," delta ",tris-old_tris)
   check(groups<=75,"draw group upper bound")
   check(tris-old_tris<=Cover.TIDEWATCH_POCKETS.size()*Cover.POCKET_ATTEMPTS*248,"bounded incremental potential triangle cost")
  host.follow(Vector3(-1200,0,-1800),true)
  await process_frame
  check(host.patches.size()==25 and host.get_child_count()==25,"long return cap")
 host.queue_free()
 await process_frame
 print("Tidewatch pocket QA ",checks," checks; ",failures," failures; no rendered GPU claims")
 quit(0 if failures==0 else 2)
