extends SceneTree
const Game=preload("res://game.gd")
const Runtime=preload("res://trial_runtime.gd")
const World=preload("res://realm_world.gd")
const Store=preload("res://realm_store.gd")
const Protocol=preload("res://trial_protocol.gd")
const Sim=preload("res://trial_sim.gd")
const Reach=preload("res://reach_art.gd")
const Trails=preload("res://wilderness_paths.gd")
const DT=0.05
class FixtureGame extends Game:
 func _ready():
  rng.seed=1001;volume=0.;ui=CanvasLayer.new();add_child(ui)
 func _process(_dt):pass
class FixtureRuntime extends Runtime:
 func _ready():set_process(false)
 func local_id()->int:return 1
var world=World.new()
var ledger=Store.new()
var hash_key:String
var g:Node3D
var t:Node
var sign:Node3D
var label:Label3D
var ground:MeshInstance3D
var grid={}
var rows=[]
var failures=[]
var out=OS.get_environment("QA_SHOTS")
var stage="initial"
var last_pos=Vector3.ZERO
var distance_travelled=0.
var ground_mesh_checks={}
var wip=OS.get_environment("QA_ROUTE_WIP")=="1"
func _initialize():call_deferred("run")
func v(p:Vector3)->Array:return [p.x,p.y,p.z]
func v2(p:Vector2)->Array:return [p.x,p.y]
func need(ok:bool,msg:String):
 if not ok:failures.append(msg);push_error(msg)
func tx(id:int,op:String)->Dictionary:
 return ledger.transact(hash_key,op) if id==1 else {}
func set_key(code:int,down:bool):
 var e=InputEventKey.new();e.keycode=code;e.physical_keycode=code;e.pressed=down
 Input.parse_input_event(e);Input.flush_buffered_events()
func snap():
 var f=world.snapshot_for(1)
 f.story=world.players[1].story.duplicate()
 var d=Protocol.decode(Protocol.encode(f,true),true,true)
 need(not d.is_empty(),"exact compact recipient decode")
 if d.is_empty():return
 for k in ["story","chart","broad","provinces","towns","camp_hearths"]:d[k]=f[k]
 t.hosting=false;t.receive_local(d);t.hosting=true
func step():
 t.send_move(t.player_move())
 world.step();snap()
 for i in range(3):
  g.clock+=1./60.;t.last_snapshot_age=float(i)/60.;t.render(1./60.)
 if is_instance_valid(sign):
  sign.get_node("TrailStream").stream_at(g.cam.global_position)
 var p:Vector3=world.players[1].p
 distance_travelled+=p.distance_to(last_pos);last_pos=p
func mat_info(m:Material)->Dictionary:
 if m==null:return {}
 var d={"type":m.get_class(),"path":m.resource_path}
 if m is BaseMaterial3D:
  d.merge({"albedo":m.albedo_color.to_html(),"roughness":m.roughness,"metallic":m.metallic,"transparency":m.transparency,"tex_paths":[]})
  for k in [BaseMaterial3D.TEXTURE_ALBEDO,BaseMaterial3D.TEXTURE_NORMAL,BaseMaterial3D.TEXTURE_ROUGHNESS,BaseMaterial3D.TEXTURE_METALLIC,BaseMaterial3D.TEXTURE_AMBIENT_OCCLUSION]:
   var tex=m.get_texture(k)
   if tex!=null:d.tex_paths.append({"path":tex.resource_path,"size":v2(Vector2(tex.get_size())),"class":tex.get_class()})
 return d
func sign_contract()->Dictionary:
 var aabb=AABB();var count=0;var tris=0;var surfaces=0;var materials=[];var meshes=[];var collider_count=0
 for child in sign.find_children("*","CollisionObject3D",true,false):collider_count+=1
 for m in sign.find_children("*","MeshInstance3D",true,false):
  if m.mesh==null:continue
  var b:AABB=sign.global_transform.affine_inverse()*m.global_transform*m.get_aabb()
  aabb=b if count==0 else aabb.merge(b);count+=1
  var tr:int=m.mesh.get_faces().size()/3
  var ss:int=m.mesh.get_surface_count()
  tris+=tr;surfaces+=ss
  var mm=[]
  for i in range(ss):
   var mt=mat_info(m.get_active_material(i))
   mm.append(mt)
   if not materials.has(mt):materials.append(mt)
  meshes.append({"name":str(m.name),"local_min":v(b.position),"local_max":v(b.end),"world_pos":v(m.global_position),"triangles":tr,"surfaces":ss,"material":mm,"draw":m.visibility_range_end,"margin":m.visibility_range_end_margin,"lod_bias":m.lod_bias})
 return {"root":v(sign.global_position),"yaw":sign.global_rotation.y,"local_bounds":[v(aabb.position),v(aabb.end)],"mesh_count":count,"triangles":tris,"surfaces":surfaces,"materials":materials,"meshes":meshes,"collision_nodes":collider_count,"label":{"position":v(label.position),"global":v(label.global_position),"text":label.text,"fixed_size":label.fixed_size,"pixel_size":label.pixel_size,"font_size":label.font_size,"outline_size":label.outline_size,"range_begin":label.visibility_range_begin,"range_end":label.visibility_range_end,"range_margin":label.visibility_range_end_margin,"billboard":label.billboard,"modulate":label.modulate.to_html()},"stream_blades":sign.get_node("TrailStream").blades}
func ground_compare()->Dictionary:
 var stock=Reach.ground_mesh(true)
 var a=stock.surface_get_arrays(0)
 var b=ground.mesh.surface_get_arrays(0)
 var equal={}
 for i in range(Mesh.ARRAY_MAX):
  if i==Mesh.ARRAY_COLOR:continue
  equal[str(i)]=a[i]==b[i]
 var ac:PackedColorArray=a[Mesh.ARRAY_COLOR]
 var bc:PackedColorArray=b[Mesh.ARRAY_COLOR]
 var verts:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
 var changed=0;var max_error=0.;var min_p=Vector3(INF,INF,INF);var max_p=Vector3(-INF,-INF,-INF)
 var along=[]
 for i in range(verts.size()):
  var expected:Color=ac[i]
  var c=bc[i]
  max_error=maxf(max_error,maxf(maxf(absf(c.r-expected.r),absf(c.g-expected.g)),maxf(absf(c.b-expected.b),absf(c.a-expected.a))))
  if ac[i]!=bc[i]:
   changed+=1;min_p=min_p.min(verts[i]);max_p=max_p.max(verts[i])
  var p=verts[i]
  if Vector2(p.x,p.z) in [Vector2(14,22),Vector2(18,24),Vector2(26,24),Vector2(40,22),Vector2(56,20),Vector2(70,18),Vector2(80,18),Vector2(0,0),Vector2(40,32)]:
   along.append({"at":v(p),"stock":ac[i].to_html(),"current":c.to_html()})
 need(equal.values().all(func(x):return x),"non-color mesh arrays identical to exact stock")
 need(max_error<=.0041,"only intended color palette within byte quantization")
 need(changed==0,"all stock colors unchanged; road candidate excluded")
 need(ground.mesh.get_surface_count()==stock.get_surface_count(),"same surface count")
 need(ground.mesh.surface_get_material(0)==stock.surface_get_material(0),"same stock material")
 var m=ground.mesh
 t.apply_crossing_view()
 need(ground.mesh==m,"repeat crossing view uses cached same mesh")
 need(not ground.has_meta("first_route_palette"),"no additional mesh cache")
 return {"unchanged_arrays":equal,"changed_vertices":changed,"bounds":[v(min_p),v(max_p)] if changed else [],"max_color_error":max_error,"samples":along,"material_path":ground.material_override.resource_path,"stock_mesh_id":stock.get_instance_id(),"same_mesh":stock==ground.mesh,"surface_material_same":ground.mesh.surface_get_material(0)==stock.surface_get_material(0)}
func ground_grid()->Dictionary:
 var ar=ground.mesh.surface_get_arrays(0)
 var vertices:PackedVector3Array=ar[Mesh.ARRAY_VERTEX]
 var normals:PackedVector3Array=ar[Mesh.ARRAY_NORMAL]
 var colors:PackedColorArray=ar[Mesh.ARRAY_COLOR]
 var sample_count=0
 var error=0.
 var index_map={}
 for i in range(vertices.size()):
  var q:Vector3=vertices[i]
  if q.x< -16. or q.x>100. or q.z< -14. or q.z>50.:continue
  var p=ground.to_global(q)
  var k=Vector2i(roundi(p.x),roundi(p.z))
  grid[k]={"height":p.y,"color":colors[i].to_html()}
  var expected=Reach.height_at(Vector3(p.x,0,p.z),true)-.045
  error=maxf(error,absf(p.y-expected));sample_count+=1
 var indices:PackedInt32Array=ar[Mesh.ARRAY_INDEX]
 return {"vertices":vertices.size(),"normals":normals.size(),"indices":indices.size(),"triangles":indices.size()/3,"surfaces":ground.mesh.get_surface_count(),"sample_count":sample_count,"max_mounted_vertex_height_error":error,"material":ground.material_override.get_class(),"texture_material":false}
# Exact mounted basin vertices, piecewise planar interpolation (actual mesh grid).
func terrain_y(p:Vector3)->float:
 var x=floori(p.x/2.)*2;var z=floori(p.z/2.)*2
 var a=grid.get(Vector2i(x,z),{});var b=grid.get(Vector2i(x+2,z),{});var c=grid.get(Vector2i(x,z+2),{});var d=grid.get(Vector2i(x+2,z+2),{})
 if a.is_empty() or b.is_empty() or c.is_empty() or d.is_empty():return INF
 var u=(p.x-x)*.5;var w=(p.z-z)*.5
 if u+w<=1.:return float(a.height)*(1.-u-w)+float(b.height)*u+float(c.height)*w
 return float(d.height)*(u+w-1.)+float(b.height)*(1.-w)+float(c.height)*(1.-u)
func terrain_ray(from:Vector3,to:Vector3)->Dictionary:
 var min_clear=INF;var samples=0;var outside=0
 var n=maxi(2,ceili(from.distance_to(to)/.12))
 for i in range(1,n):
  var p=from.lerp(to,float(i)/float(n));var y=terrain_y(p)
  if not is_finite(y):outside+=1;continue
  samples+=1;min_clear=minf(min_clear,p.y-y)
 return {"min_clear":min_clear if is_finite(min_clear) else null,"samples":samples,"outside":outside,"clear":samples>0 and outside==0 and min_clear>0.}
func sample():
 var cam:Camera3D=g.cam
 var p:Vector3=world.players[1].p
 var s:Vector3=label.global_position
 var view=cam.get_viewport().get_visible_rect().size
 var projected=cam.unproject_position(s)
 var q:Vector3=cam.to_local(s)
 var half=tan(deg_to_rad(cam.fov)*.5)
 var logical=Vector2(1280.,720.)
 var aspect=logical.x/logical.y
 var hh=half*aspect if cam.keep_aspect==Camera3D.KEEP_HEIGHT else half
 var hv=half if cam.keep_aspect==Camera3D.KEEP_HEIGHT else half/aspect
 var uv=Vector2(.5+q.x/(-q.z*hh)*.5,.5-q.y/(-q.z*hv)*.5)
 var square=Vector2(.5+q.x/(-q.z*half)*.5,.5-q.y/(-q.z*half)*.5)
 var projection_error=(square*view).distance_to(projected)
 need(projection_error<.025,"logical projection verified against actual square camera")
 var d=cam.global_position.distance_to(s)
 var in_frame=not cam.is_position_behind(s) and projected.x>=0. and projected.y>=0. and projected.x<=view.x and projected.y<=view.y
 # Native camera/render state, not a claim that pixels are actually visible.
 var ranges=d>=label.visibility_range_begin and d<=label.visibility_range_end
 var hits=[]
 for m in t.coast_root.find_children("*","MeshInstance3D",true,false):
  if m==ground or sign.is_ancestor_of(m) or t.player_art[1].is_ancestor_of(m) or not m.is_visible_in_tree() or m.mesh==null:continue
  var b: AABB=m.global_transform*m.get_aabb()
  if b.size.y<.25 or b.size.length()>150.:continue
  var hit:Variant=b.intersects_segment(cam.global_position,s)
  if hit!=null:
   var near_dist=cam.global_position.distance_to(m.global_position)
   if m.visibility_range_end>0. and near_dist>m.visibility_range_end+m.visibility_range_end_margin:continue
   if hits.size()<12:hits.append({"name":str(m.name),"center":v(b.get_center()),"bounds":[v(b.position),v(b.end)]})
 rows.append({"stage":stage,"tick":world.tick,"hero":v(p),"camera":v(cam.global_position),"yaw":t.yaw,"viewport":v2(view),"projection":v2(projected),"logical_1280x720":v2(uv*logical),"logical_1024x576":v2(uv*Vector2(1024.,576.)),"logical_in_frame":q.z<0. and uv.x>=0. and uv.x<=1. and uv.y>=0. and uv.y<=1.,"square_projection_error":projection_error,"label_distance":d,"in_frame":in_frame,"in_range":ranges,"terrain":terrain_ray(cam.global_position,s),"prop_aabb_hits":hits,"hp":world.players[1].hp,"guidance":t.starter_quest_directions})
func travel(target:Vector3,stage_:String):
 stage=stage_;var previous=world.players[1].p
 var stagnant=0
 set_key(KEY_W,true)
 for i in range(1500):
  var p:Vector3=world.players[1].p
  var d=target-p;d.y=0
  if d.length()<.30:break
  t.yaw=atan2(-d.x,-d.z)
  step()
  if i%8==0:sample()
  var moved:Vector3=world.players[1].p
  stagnant=stagnant+1 if previous.distance_to(moved)<.001 else 0
  previous=moved
  if stagnant>12:need(false,"blocked exact existing route "+stage_);break
 set_key(KEY_W,false)
 for i in range(24):step()
 sample()
 need(world.players[1].p.distance_to(target)<.50,"authority reaches "+stage_)
# DIR-R10 scope only: exact existing stock slots, no new geometry installed.
const Cover=preload("res://ground_cover.gd")
const Land=preload("res://eldryth_land.gd")
const ROUTE=[Vector3(-5.513914,0,10.619697),Vector3(14,0,24),Vector3(26,0,24),Vector3(82,0,17)]
func unpack(a:Array)->Vector3:return Vector3(a[0],a[1],a[2])
func bounds(b:AABB)->Array:return [v(b.position),v(b.end)]
func ground_flat(p:Vector3)->Vector3:return Vector3(p.x,0,p.z)
func road_dist(p:Vector3)->float:
 var best=INF
 for i in range(1,ROUTE.size()):
  best=minf(best,ground_flat(p).distance_to(Geometry3D.get_closest_point_to_segment(ground_flat(p),ROUTE[i-1],ROUTE[i])))
 return best
func road_bound(b:AABB)->float:
 # Conservative projected sphere around AABB; excludes route tube even on diagonals.
 return road_dist(b.get_center())-Vector2(b.size.x,b.size.z).length()*.5
func ray_delta(stock:AABB,candidate:AABB,label_only:=false)->Dictionary:
 var changed_label=0;var changed_boom=0
 for row in rows:
  var camera=unpack(row.camera);var hero=unpack(row.hero)
  # Only forward in-frame label rays, and camera-to-hero boom plus conservative buffer.
  if row.logical_in_frame:
   if stock.intersects_segment(camera,label.global_position)==null and candidate.intersects_segment(camera,label.global_position)!=null:changed_label+=1
  if not label_only:
   for offset in [Vector3.ZERO,Vector3(.25,0,0),Vector3(-.25,0,0),Vector3(0,0,.25),Vector3(0,0,-.25)]:
    var focus=hero+Vector3.UP*1.3+offset
    if stock.intersects_segment(camera+offset,focus)==null and candidate.intersects_segment(camera+offset,focus)!=null:changed_boom+=1
 return {"new_label_rays":changed_label,"new_boom_rays":changed_boom}
func road_sweep()->Dictionary:
 var failed=[];var count=0;var maxerr=0.
 for i in range(1,ROUTE.size()):
  var a:Vector3=ROUTE[i-1];var b:Vector3=ROUTE[i]
  var dir=(b-a).normalized();var lateral=Vector3(-dir.z,0,dir.x)
  var steps=ceili(a.distance_to(b)/.4)
  for offset in [-1.5,-1.,0.,1.,1.5]:
   for j in range(steps):
    var p=a.lerp(b,float(j)/steps)+lateral*offset
    var q=a.lerp(b,float(j+1)/steps)+lateral*offset
    var d=Sim.static_walk(p,q-p,"outpost",.55)
    var e=ground_flat(d).distance_to(q);maxerr=maxf(maxerr,e);count+=1
    if e>.02 and failed.size()<12:failed.append({"from":v(p),"wanted":v(q),"got":v(d),"error":e})
 return {"center_and_shoulders_segments":count,"max_error_m":maxerr,"failure_examples":failed,"radius_m":.55,"offset_m":1.5}
func scope_plants()->Dictionary:
 var cover=t.coast_root.get_node("NaturalGroundCover")
 cover.ensure_meshes()
 var candidate=[];var stock_total=0;var cell_counts={};var considered=0;var rejected={"terrain":0,"clearance":0,"rays":0}
 for x in range(1,4):
  for z in range(0,2):
   var key=Vector2i(x,z)
   # Inspect actual existing native MultiMesh created in place by the mounted renderer.
   var patch=cover.make_patch(key)
   var slots=Cover.sites(key,cover.sampler,true)
   var groups=[[],[],[]]
   for s in slots:groups[s[1]].append(s)
   var batches=patch.get_children();var bi=0
   for kind in range(3):
    if groups[kind].is_empty():continue
    var node:MultiMeshInstance3D=batches[bi];bi+=1
    var mm=node.multimesh
    need(mm.instance_count==groups[kind].size(),"exact deterministic patch slot count")
    stock_total+=mm.instance_count
    if kind==2:continue
    var tri=mm.mesh.get_faces().size()/3
    for index in range(mm.instance_count):
     var site=groups[kind][index]
     # Dummy RenderingServer getter returns default transforms; derive exact
     # setter arguments from mounted Cover.sites and stock make_patch formula.
     var tr=node.global_transform*Transform3D(Basis(Vector3.UP,float(site[3])).scaled_local(Vector3.ONE*float(site[2])),site[0]-patch.position)
     var p=tr.origin
     need(p.distance_to(site[0])<.001,"deterministic setter root matches mounted placement")
     if p.x<36. or p.x>86. or road_dist(p)<6. or road_dist(p)>15.:continue
     considered+=1
     var stock=tr*mm.mesh.get_aabb()
     # Preserve exact root and ground contact. Modest but nontrivial shape volume;
     # replace individual existing ground-cover shapes, no extra placements.
     var delta=Vector3(.18,0,.18)
     var bb=AABB(stock.position-delta,stock.size+2*delta+Vector3(0,.15,0))
     var terrain=terrain_y(p)
     if not is_finite(terrain) or bb.end.y-terrain>1.10 or absf(p.y-terrain)>.23:
      rejected.terrain+=1;continue
     if road_bound(bb)<5.5 or Cover.protected(ground_flat(p),true):
      rejected.clearance+=1;continue
     var clear=true
     for corner in [bb.position,Vector3(bb.end.x,0,bb.position.z),Vector3(bb.position.x,0,bb.end.z),bb.end]:
      if Cover.protected(ground_flat(corner),true):clear=false
     if not clear:rejected.clearance+=1;continue
     var rays=ray_delta(stock,bb)
     if rays.new_label_rays or rays.new_boom_rays:rejected.rays+=1;continue
     var cell_id="%d,%d"%[x,z]
     cell_counts[cell_id]=int(cell_counts.get(cell_id,0))+1
     candidate.append({"cell":[x,z],"kind":kind,"kind_local_index":index,"root":v(p),"scale":site[2],"yaw":site[3],"color":site[4].to_html(),"stock_aabb":bounds(stock),"max_world_aabb":bounds(bb),"actual_ground_m":terrain,"clearance_m":road_bound(bb),"stock_triangles":tri,"near_triangle_cap":tri*2,"far_triangle_cap":tri,"rays":rays})
   patch.free()
 return {"slots":candidate,"transform_evidence":"mounted Cover.sites and exact stock make_patch setter formula; mounted patch counts verified; dummy getter unavailable","total_native_slots_in_six_cells":stock_total,"considered":considered,"rejected":rejected,"counts_by_cell":cell_counts,"colliders_added":0,"mesh_budget":"existing shader/surface, no new maps; near max 2x stock triangles, far max original; at most 2 extra split batches per affected active patch and same culling/shadow policy; remove the corresponding stock slots; no duplicate draw"}
func stock_vegetation_setter_trace()->Array:
 # Exact recovered source, QA-only trace of the arguments to stock setters.
 # Never replace the runtime's mounted script or alter placement/rng/draw.
 var path=OS.get_environment("RO_RECOVERY")+"/../recovery43/export/reach_art.gd"
 if FileAccess.get_sha256(path)!="f9bc876ff72e11f8c474b92db7736af1ca1c6a5c9df2d7afb0a3027fbd9a9372":
  need(false,"exact recovered Reach source sha");return []
 var source=FileAccess.get_file_as_string(path)
 var old="\t\t\tmm.set_instance_transform(j,Transform3D(b,entry[0]))"
 if source.count(old)!=1:
  need(false,"single stock transform write trace");return []
 source=source.replace("static var cached_scatter:Array[MultiMesh]=[]","static var cached_scatter:Array[MultiMesh]=[]\nstatic var qa_setters:Array=[[],[],[],[]]")
 source=source.replace(old,old+"\n\t\t\tqa_setters[k].append([Transform3D(b,entry[0]),entry[2]])")
 var script=GDScript.new();script.source_code=source
 if script.reload()!=OK:
  need(false,"stock Reach setter trace compile");return []
 script.vegetation()
 var result:Array=script.qa_setters
 return result
func scope_canopies()->Dictionary:
 var node:MultiMeshInstance3D=null
 var trunks:MultiMeshInstance3D=null
 for n in t.coast_root.get_children():
  if n is MultiMeshInstance3D and n.multimesh and n.multimesh.mesh is CylinderMesh:
   var top=n.multimesh.mesh.top_radius
   if absf(top-.66)<.001:node=n
   elif absf(top-.68)<.001:trunks=n
 need(is_instance_valid(node) and is_instance_valid(trunks),"exact native canopy and trunk batches")
 if not is_instance_valid(node) or not is_instance_valid(trunks):return {}
 var mm=node.multimesh;var trunk_mm=trunks.multimesh
 var tri=mm.mesh.get_faces().size()/3
 var traced=stock_vegetation_setter_trace()
 if traced.size()!=4:return {}
 need(traced[1].size()==mm.instance_count and traced[0].size()==trunk_mm.instance_count,"exact setter trace counts agree mounted stock canopy and trunk batches")
 var slots=[];var reject={"terrain":0,"clearance":0,"rays":0,"trunk":0};var considered=0
 for index in range(mm.instance_count):
  var tr=node.global_transform*traced[1][index][0]
  var p=tr.origin
  if p.x<30. or p.x>86. or road_dist(p)<7. or road_dist(p)>18.:continue
  considered+=1
  var stock=tr*mm.mesh.get_aabb()
  var bb=AABB(stock.position-Vector3(.38,0,.38),stock.size+Vector3(.76,.4,.76))
  var terrain=terrain_y(p)
  if not is_finite(terrain) or bb.position.y-terrain<2.2:
   reject.terrain+=1;continue
  if road_bound(bb)<3.5:reject.clearance+=1;continue
  var rays=ray_delta(stock,bb)
  if rays.new_label_rays or rays.new_boom_rays:reject.rays+=1;continue
  var closest=-1;var dist=INF
  for j in range(trunk_mm.instance_count):
   var tj=trunks.global_transform*traced[0][j][0]
   var d=Vector2(tj.origin.x-p.x,tj.origin.z-p.z).length()
   if d<dist:dist=d;closest=j
  if closest<0 or dist>2.25:reject.trunk+=1;continue
  var trunk=trunks.global_transform*traced[0][closest][0]
  slots.append({"canopy_index":index,"trunk_index":closest,"root":v(p),"basis":[v(tr.basis.x),v(tr.basis.y),v(tr.basis.z)],"trunk_root":v(trunk.origin),"trunk_aabb":bounds(trunk*trunk_mm.mesh.get_aabb()),"stock_color":traced[1][index][1].to_html(),"stock_aabb":bounds(stock),"max_world_aabb":bounds(bb),"actual_ground":terrain,"clearance_m":road_bound(bb),"stock_triangles":tri,"near_triangle_cap":tri*3,"far_triangle_cap":tri,"rays":rays})
 return {"transform_evidence":"exact source setter trace; mounted batch counts verified; headless dummy getter unavailable","native_canopies":mm.instance_count,"native_trunks":trunk_mm.instance_count,"considered":considered,"rejected":reject,"slots":slots,"new_colliders":0,"mesh_budget":"same leaves shader and instance colors; near max 3x stock triangles; far max stock; no new map; at most one near and one far regional batch, remove exactly listed originals and preserve all stock transforms/colors outside local split; trunks unchanged"}
func scope_fork(contract:Dictionary)->Dictionary:
 var local_stock=AABB(Vector3(-.71177262,2.65,-.7158078),Vector3(1.38190865,1.10029993,1.41957212))
 # Cap/crown and integrated silhouette above lowest two blades; keep lower
 # exact, preserve all blade geometry/headings/glyphs and label.
 var local_max=AABB(Vector3(-1.05,2.65,-1.05),Vector3(2.10,1.20,2.10))
 var stock=sign.global_transform*local_stock
 var proposed=sign.global_transform*local_max
 var rays=ray_delta(stock,proposed)
 var clearance=road_bound(proposed)
 return {"root":contract.root,"yaw":contract.yaw,"protected_local_below_y":2.65,"stock_post_upper_local":bounds(local_stock),"proposed_upper_local_max":bounds(local_max),"proposed_upper_world_max":bounds(proposed),"route_clearance_m":clearance,"new_camera_occlusions":rays,"label_local_position":contract.label.position,"available":rays.new_label_rays==0 and rays.new_boom_rays==0 and clearance>2.05 and contract.label.position[1]>local_max.end.y,"mesh_budget":"keep three blades exact and same sign root, one post mesh, original surface/material/map set and triangle cap total <= 8424; no new colliders, distinct local crown silhouette, no new labels or forced guidance"}

func run():
 var path="user://r09-continuation-route-v17.json"
 if not Store.atomic_json(path,{"version":17,"profiles":{}}) or not ledger.open(path):quit(2);return
 var h=ledger.create("route-scope fixture",0,0);hash_key=h.hash
 need(world.add_player(1,"route-scope fixture",0,0),"actual authority player admitted")
 world.apply_profile(world.players[1],h.profile);world.players[1].regional_quests=true
 # Prior exact accepted R08 delivery position, not an earned re-run/reward.
 world.players[1].p=Vector3(-5.513914,0,10.619697);last_pos=world.players[1].p
 world.realm_transact=tx
 g=FixtureGame.new();root.add_child(g);t=FixtureRuntime.new(g);g.trial=t;g.add_child(t)
 t.set("starter_route_visual_wip",wip);t.sim=world;t.wants_realm=true;t.realm_build=3257;t.hosting=true;t.running=true;t.joined=true;t.enter_world();t.yaw=atan2(-19.513914,-13.380303)
 sign=t.coast_root.get_node("TrailWaymark0")
 label=sign.get_node("Directions")
 ground=t.coast_root.get_node("BasinGround")
 for i in range(45):step()
 need(is_instance_valid(sign.get_node("TrailStream").model),"actual streamed sign mesh")
 ground_mesh_checks=ground_grid()
 need(ground_mesh_checks.max_mounted_vertex_height_error<.002,"actual mesh height/grid matches source")
 var palette_compare=ground_compare()
 var stock_contract=sign_contract()
 need(absf(label.visibility_range_end-(36. if wip else 22.))<.01,"exact fork range")
 var other=t.coast_root.get_node_or_null("TrailWaymark1/Directions")
 need(other!=null and absf(other.visibility_range_end-22.)<.01,"other sign unchanged")
 sample()
 travel(Vector3(14,0,24),"exit bend")
 travel(Vector3(26,0,24),"fork")
 travel(Vector3(82,0,17),"east road")
 need(rows.all(func(r):return not r.guidance),"directions remain off")
 var swept=road_sweep()
 var plants=scope_plants()
 var canopies=scope_canopies()
 var fork=scope_fork(stock_contract)
 var cold=Store.new()
 need(cold.open(path) and cold.profiles==ledger.profiles,"cold v17 fixture ledger unchanged")
 var result={"scope":"DIR-R10 existing-root composition envelope, no art installed; actual authority route; headless normal camera projection and exact mounted terrain samples, not real-time rendering or observed player recognition","sign":stock_contract,"ground":ground_mesh_checks,"rows":rows,"sweep":swept,"plants":plants,"canopies":canopies,"fork":fork,"distance":distance_travelled,"palette_compare":palette_compare,"wip":wip,"cold_v17":cold.profiles==ledger.profiles,"failures":failures}
 var f=FileAccess.open(out+"/shoulder-scope.json",FileAccess.WRITE);f.store_string(JSON.stringify(result,"  "));f.close()
 print("DIR-R10 SCOPE result ",JSON.stringify({"plants":plants.slots.size(),"canopies":canopies.get("slots",[]).size(),"fork":fork,"sweep":swept}));print("EXIT ROUTE result ",JSON.stringify({"travel":distance_travelled,"sample_count":rows.size(),"sign":stock_contract.label,"ground":ground_mesh_checks,"failures":failures}))
 t.running=false
 quit(0 if failures.is_empty() else 6)
