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
 sample_spatial()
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
class ScatterHost extends Node:
 var world:Node3D
 func _ready():
  world=Node3D.new();add_child(world)
var spatial_plan:Array=[]
var spatial_result={}
var spatial_views=[]
var candidate_script:GDScript
var art=OS.get_environment("QA_ART")
var source_path=OS.get_environment("QA_REACH_WIP")
func unpack3(a:Array)->Vector3:return Vector3(a[0],a[1],a[2])
func decode_transform(raw:PackedFloat32Array,at:int)->Transform3D:
 return Transform3D(Basis(Vector3(raw[at],raw[at+4],raw[at+8]),Vector3(raw[at+1],raw[at+5],raw[at+9]),Vector3(raw[at+2],raw[at+6],raw[at+10])),Vector3(raw[at+3],raw[at+7],raw[at+11]))
func digest(bytes:PackedByteArray)->String:
 var h=HashingContext.new();h.start(HashingContext.HASH_SHA256);h.update(bytes);return h.finish().hex_encode()
func native_batch_rows(parent:Node)->Array:
 var ret=[]
 for n in parent.get_children():
  if not n is MultiMeshInstance3D or n.multimesh==null or not n.multimesh.mesh is CylinderMesh:continue
  var mm=n.multimesh
  var m=n.material_override
  var shape=mm.mesh
  var arr=shape.surface_get_arrays(0)
  var hs={}
  for k in [0,1,2,4,12]:
   if arr[k]!=null:hs[str(k)]=digest(arr[k].to_byte_array())
  ret.append({"count":mm.instance_count,"shape_top":shape.top_radius,"shape_height":shape.height,"triangles":shape.get_faces().size()/3,"surfaces":shape.get_surface_count(),"mesh_hashes":hs,"shadow":n.cast_shadow,"colors":mm.use_colors,"custom_data":mm.use_custom_data,"visible_instance_count":mm.visible_instance_count,"layers":n.layers,"visibility_range":[n.visibility_range_begin,n.visibility_range_end],"shader":m.shader.code.sha256_text() if m is ShaderMaterial else ""})
 return ret
func scope_init()->bool:
 var raw_bytes=FileAccess.get_file_as_bytes(art+"/output/stock-buffer-f32le.bin")
 var expected_bytes=FileAccess.get_file_as_bytes(art+"/output/partition-buffer-f32le.bin")
 var map_path=art+"/output/source-instance-map.json"
 need(digest(raw_bytes)=="77ccfa4d6a5d4be5926779b72d7269616e29712540beefc5f9fd681ccfbbf855","exact Art native stock buffer")
 need(digest(expected_bytes)=="f17157c95c30b65ce4ecb4a643b49e671eb6b98501fb926026c68666046a2828","exact Art native partition buffer")
 need(FileAccess.get_sha256(map_path)=="944ea4c423c79106b31bbb20f967813f800d8c7af29f9167eeebab9a24cf01cc","exact Art source map")
 var map=JSON.parse_string(FileAccess.get_file_as_string(map_path))
 var raw=raw_bytes.to_float32_array()
 var old=FileAccess.get_file_as_string(OS.get_environment("RO_RECOVERY")+"/../recovery43/export/reach_art.gd")
 need(old.sha256_text()=="f9bc876ff72e11f8c474b92db7736af1ca1c6a5c9df2d7afb0a3027fbd9a9372","exact recovered source")
 var candidate=FileAccess.get_file_as_string(source_path)
 need(candidate.sha256_text()=="c90e5289b0a8b13e9a0b22a20e062268e0f9a315b98f0ff733e1b1e5ec56e1a0","exact WIP source hash")
 var source_start=old.find("static func vegetation():");var source_end=old.find("static func scatter(g:Node):")
 need(old.substr(source_start,source_end-source_start)==candidate.substr(source_start,source_end-source_start),"entire actual placement RNG/filter/transform setter function exact unchanged")
 candidate_script=GDScript.new();candidate_script.source_code=candidate
 if candidate_script.reload()!=OK:need(false,"WIP compile");return false
 var source_batches=native_batch_rows(t.coast_root)
 need(source_batches.size()==4,"actual mounted stock four vegetation batches")
 if source_batches.size()!=4:return false
 var source3=source_batches[3]
 need(source3.count==13850 and source3.shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and source3.shader==map.material.sha256 and source3.mesh_hashes==map.stock_mesh_arrays,"mounted stock category 3 exact native mesh/shader and flags")
 need(source3.colors and not source3.custom_data and source3.triangles==72 and source3.surfaces==1,"native one-surface 72-triangle color family")
 # Compile exact stock generator separately with QA-only trace of setter arguments
 # (Dummy backend cannot return MultiMesh buffers/transforms). No runtime override.
 var needle="\t\t\tmm.set_instance_transform(j,Transform3D(b,entry[0]))"
 need(old.count(needle)==1,"exact stock setter trace")
 old=old.replace("static var cached_scatter:Array[MultiMesh]=[]","static var cached_scatter:Array[MultiMesh]=[]\nstatic var qa_setters:Array=[[],[],[],[]]")
 old=old.replace(needle,needle+"\n\t\t\tqa_setters[k].append([Transform3D(b,entry[0]),entry[2]])")
 var trace=GDScript.new();trace.source_code=old
 if trace.reload()!=OK:need(false,"trace compile");return false
 trace.vegetation()
 var setter:Array=trace.qa_setters[3]
 need(setter.size()==13850,"actual stock source category 3 setter count")
 var max_transform_error=0.;var max_color_error=0.
 var setter_raw=PackedFloat32Array()
 for i in setter.size():
  var expected=decode_transform(raw,i*16)
  var a:Transform3D=setter[i][0]
  for j in range(3):max_transform_error=maxf(max_transform_error,(a.basis[j]-expected.basis[j]).length())
  max_transform_error=maxf(max_transform_error,a.origin.distance_to(expected.origin))
  var c:Color=setter[i][1]
  for j in range(4):max_color_error=maxf(max_color_error,absf(c[j]-raw[i*16+12+j]))
  setter_raw.append_array(PackedFloat32Array([a.basis.x.x,a.basis.y.x,a.basis.z.x,a.origin.x,a.basis.x.y,a.basis.y.y,a.basis.z.y,a.origin.y,a.basis.x.z,a.basis.y.z,a.basis.z.z,a.origin.z,c.r,c.g,c.b,c.a]))
 need(max_transform_error<.000001 and max_color_error<.001,"stock source exact transforms and source colors match Art renderer readback (color half-float tolerance)")
 # Independent byte proof of plan, exact existing backend raw floats.
 var stock_mesh:AABB=AABB(unpack3(map.original_mesh_bounds[0]),unpack3(map.original_mesh_bounds[1])-unpack3(map.original_mesh_bounds[0]))
 var src_digest=candidate_script.spatial_transform_digest(setter_raw,setter.size())
 need(src_digest==candidate_script.R10_GROUNDCOVER_TRANSFORM_SHA,"source setter transform bits exactly equal Art renderer readback")
 var start=Time.get_ticks_usec()
 spatial_plan=candidate_script.groundcover_spatial_plan(raw,map.count,stock_mesh)
 var elapsed=Time.get_ticks_usec()-start
 need(spatial_plan.size()==42,"exact 42-group plan")
 if spatial_plan.size()!=42:return false
 var combined=PackedFloat32Array();var seen={}
 var max_aabb_error=0.;var total=0;var min_count=999999;var max_count=0
 var group_rows=[]
 for i in spatial_plan.size():
  var p=spatial_plan[i];var ref=map.batches[i];var a:AABB=p.aabb
  need(p.cell==Vector2i(ref.cell[0],ref.cell[1]),"exact ordered cell "+str(i))
  need(p.indices==PackedInt32Array(ref.source_indices),"exact cell index order")
  need(digest(p.buffer.to_byte_array())==ref.bytes_sha256,"exact Art raw bytes in cell")
  var expected=AABB(unpack3(ref.conservative_cull_bounds[0]),unpack3(ref.conservative_cull_bounds[1])-unpack3(ref.conservative_cull_bounds[0]))
  max_aabb_error=maxf(max_aabb_error,maxf(a.position.distance_to(expected.position),a.end.distance_to(expected.end)))
  for j in p.indices:
   need(not seen.has(j),"single draw assignment per original index");seen[j]=true
   var box=decode_transform(raw,j*16)*stock_mesh
   need(a.encloses(box),"padded group encloses exact original geometry bounds")
  var n=p.indices.size();total+=n;min_count=mini(min_count,n);max_count=maxi(max_count,n)
  combined.append_array(p.buffer)
  group_rows.append({"cell":ref.cell,"count":n,"exact_buffer_sha":ref.bytes_sha256,"bounds":[v(a.position),v(a.end)]})
 need(seen.size()==13850 and total==13850 and combined.to_byte_array()==expected_bytes,"all 13850 slots exact, native partition bytes identical")
 need(max_aabb_error<.0002,"all candidate padded bounds match exact Art R1")
 # Corrupt/truncated/nonfinite and altered shape bounds must fail closed.
 var bad=raw.duplicate();bad[3]+=1.
 var nan_color=raw.duplicate();nan_color[12]=NAN
 need(candidate_script.groundcover_spatial_plan(raw.slice(0,raw.size()-1),map.count,stock_mesh).is_empty(),"truncation rejected")
 need(candidate_script.groundcover_spatial_plan(bad,map.count,stock_mesh).is_empty(),"moved placement bits rejected")
 need(candidate_script.groundcover_spatial_plan(nan_color,map.count,stock_mesh).is_empty(),"nonfinite color rejected")
 need(candidate_script.groundcover_spatial_plan(raw,map.count,AABB(Vector3.ONE,Vector3.ONE)).is_empty(),"mesh bounds without origin rejected")
 # Actual source stable scatter call site with same generated data, default OFF
 # then explicitly enabled on dummy backend, must show exactly stock fallback.
 var off=ScatterHost.new();root.add_child(off)
 candidate_script.scatter(off)
 var off_rows=native_batch_rows(off.world)
 need(off_rows==source_batches,"actual default-OFF scatter exactly stock four native batches")
 var on=ScatterHost.new();root.add_child(on)
 candidate_script.scatter(on,true)
 var on_rows=native_batch_rows(on.world)
 var fallback=on_rows==source_batches and candidate_script.cached_groundcover_spatial.is_empty()
 need(fallback,"dummy unsupported raw getter must fail closed to all four stock batches")
 var category3=candidate_script.cached_scatter[3]
 var getter_bytes=category3.buffer.size()*4
 # Same generated resources and unchanged original transform/shader even after retry.
 need(native_batch_rows(off.world)==off_rows,"stock off world unchanged by enabled fallback")
 off.free();on.free()
 spatial_result={"stock_native_rows":source_batches,"source_setter_count":setter.size(),"source_setter_transform_sha":src_digest,"source_transform_max_error_m_or_basis":max_transform_error,"source_color_max_error_vs_GL_half":max_color_error,"raw_stock_sha":digest(raw_bytes),"raw_partition_sha":digest(combined.to_byte_array()),"group_count":spatial_plan.size(),"total_slots":total,"min_cell_instances":min_count,"max_cell_instances":max_count,"max_bound_error":max_aabb_error,"groups":group_rows,"default_off_mount":off_rows,"enabled_dummy_fallback_mount":on_rows,"dummy_raw_getter_bytes":getter_bytes,"fallback":fallback,"source_plan_cpu_us_not_render_perf":elapsed,"corrupt_or_changed_data_rejected":true}
 return true
func aabb_in_frustum(a:AABB,planes:Array)->bool:
 for plane in planes:
  var outside=true
  for j in range(8):
   var p=a.get_endpoint(j)
   if not plane.is_point_over(p):
    outside=false;break
  if outside:return false
 return true
func sample_spatial():
 if spatial_plan.is_empty():return
 var planes=g.cam.get_frustum()
 if planes.size()!=6:return
 # Camera and AABB CPU-only diagnostic, not actual render submission.
 var count=0;var groups=0
 for p in spatial_plan:
  if aabb_in_frustum(p.aabb,planes):
   groups+=1;count+=p.indices.size()
 spatial_views.append({"tick":world.tick,"stage":stage,"camera":v(g.cam.global_position),"hero":v(world.players[1].p),"viewport":v2(g.cam.get_viewport().get_visible_rect().size),"frustum_group_count":groups,"frustum_instance_upper":count,"frustum_source_triangles_upper":count*72,"stock_source_triangles":13850*72})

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
 if not scope_init():quit(5);return
 need(absf(label.visibility_range_end-(36. if wip else 22.))<.01,"exact fork range")
 var other=t.coast_root.get_node_or_null("TrailWaymark1/Directions")
 need(other!=null and absf(other.visibility_range_end-22.)<.01,"other sign unchanged")
 sample()
 travel(Vector3(14,0,24),"exit bend")
 travel(Vector3(26,0,24),"fork")
 travel(Vector3(82,0,17),"east road")
 need(rows.all(func(r):return not r.guidance),"directions remain off")
 var cold=Store.new()
 need(cold.open(path) and cold.profiles==ledger.profiles,"cold v17 fixture ledger unchanged")
 var result={"scope":"R10 spatial foliage source WIP/fallback, actual authority route; headless normal camera projection and exact mounted terrain samples, not real-time rendering or observed player recognition","sign":stock_contract,"ground":ground_mesh_checks,"rows":rows,"spatial":spatial_result,"spatial_camera_cpu_only":spatial_views,"distance":distance_travelled,"palette_compare":palette_compare,"wip":wip,"cold_v17":cold.profiles==ledger.profiles,"failures":failures}
 var f=FileAccess.open(out+"/spatial-qa.json",FileAccess.WRITE);f.store_string(JSON.stringify(result,"  "));f.close()
 print("R10 SPATIAL PLAN result ",JSON.stringify({"group_count":spatial_result.group_count,"total_slots":spatial_result.total_slots,"max_bound_error":spatial_result.max_bound_error,"source_transform_sha":spatial_result.source_setter_transform_sha,"raw_partition_sha":spatial_result.raw_partition_sha,"dummy_getter_bytes":spatial_result.dummy_raw_getter_bytes,"fallback":spatial_result.fallback,"camera_states":spatial_views.size()}));print("EXIT ROUTE result ",JSON.stringify({"travel":distance_travelled,"sample_count":rows.size(),"sign":stock_contract.label,"ground":ground_mesh_checks,"failures":failures}))
 t.running=false
 quit(0 if failures.is_empty() else 6)
