extends SceneTree
const Tower = preload("res://tidewatch_art.gd")
const MODELS = [
 ["res://assets/tidewatch_entrance_r3/Tidewatch-Entrance-R3-Contact-UV.glb",4,20,6584],
 ["res://assets/tidewatch_signal_tower_r3/Tidewatch-Signal-Tower-R3-Near.glb",9,9,6474],
 ["res://assets/tidewatch_signal_tower_r3/Tidewatch-Signal-Tower-R3-Far.glb",9,9,2259],
 ["res://assets/waystation_frontage_r2/Waystation-Frontage-R2-Kit.glb",10,30,14932]]
var tests := 0
var errors: Array[String] = []
var records := []
var stream := []
func _initialize():
 call_deferred("run")
func check(ok: bool, label: String):
 tests += 1
 if not ok: errors.append(label)
func inspect(path: String, expected_meshes: int, expected_surfaces: int, expected_triangles: int):
 var scene=load(path) as PackedScene
 check(scene!=null,path+" imported")
 if scene==null:return
 var root=scene.instantiate() as Node3D
 check(root!=null,path+" root")
 if root==null:return
 var meshes=root.find_children("*","MeshInstance3D",true,false)
 var count=0
 var tris=0
 var uv_bad=0
 var geom_bad=0
 var mapped=0
 var material_report=[]
 check(meshes.size()==expected_meshes,path+" native meshes")
 for n:MeshInstance3D in meshes:
  check(n.mesh!=null,path+" mesh "+str(n.name))
  if n.mesh==null:continue
  for i in range(n.mesh.get_surface_count()):
   count+=1
   var ar=n.mesh.surface_get_arrays(i)
   var v=ar[Mesh.ARRAY_VERTEX]
   var ix=ar[Mesh.ARRAY_INDEX]
   var uv=ar[Mesh.ARRAY_TEX_UV]
   var nor=ar[Mesh.ARRAY_NORMAL]
   var tan=ar[Mesh.ARRAY_TANGENT]
   var valid=v!=null and ix!=null and uv!=null and nor!=null and tan!=null
   check(valid,path+" arrays "+str(n.name)+"/"+str(i))
   if not valid:continue
   check(v.size()>0 and ix.size()>0 and ix.size()%3==0 and uv.size()==v.size() and nor.size()==v.size() and tan.size()==v.size()*4,path+" array counts")
   tris+=ix.size()/3
   for j in range(0,ix.size(),3):
    var a=ix[j];var b=ix[j+1];var c=ix[j+2]
    if (v[b]-v[a]).cross(v[c]-v[a]).length()<1e-10:geom_bad+=1
    if absf((uv[b]-uv[a]).cross(uv[c]-uv[a]))<1e-12:uv_bad+=1
   var mat=n.mesh.surface_get_material(i) as StandardMaterial3D
   check(mat!=null,path+" standard material")
   if mat!=null:
    var full=mat.albedo_texture!=null and mat.normal_texture!=null and mat.roughness_texture!=null
    if full:mapped+=1
    material_report.append({"mesh":str(n.name),"material":mat.resource_name,"triangles":ix.size()/3,"albedo":mat.albedo_texture!=null,"normal":mat.normal_texture!=null,"roughness":mat.roughness_texture!=null,"metallic":mat.metallic,"ao":mat.ao_texture!=null})
 check(count==expected_surfaces,path+" surface count "+str(count))
 check(tris==expected_triangles,path+" triangle count "+str(tris))
 check(geom_bad==0,path+" degenerate triangle count "+str(geom_bad))
 check(uv_bad==0,path+" degenerate UV count "+str(uv_bad))
 records.append({"path":path,"meshes":meshes.size(),"surfaces":count,"triangles":tris,"mapped_surfaces":mapped,"geometric_degenerate":geom_bad,"uv_degenerate":uv_bad,"materials":material_report})
 root.free()
func sample(a:Node3D, distance:float, state:String, wanted_key:String):
 a.stream_at(a.global_position+Vector3(distance,0,0))
 var present=is_instance_valid(a.model)
 var actual=("far" if a.distant else "near") if present else "unloaded"
 var key=str(a.model.get_meta("review_key")) if present else ""
 var n=a.get_child_count()
 check(actual==state,"stream "+str(distance)+" "+actual+" expected "+state)
 check(n==(0 if state=="unloaded" else 1),"one child only "+str(distance))
 check(key==wanted_key,"review identity "+key)
 stream.append({"distance":distance,"state":actual,"review_key":key,"children":n})
func run():
 for m in MODELS:inspect(m[0],m[1],m[2],m[3])
 var site=Node3D.new()
 get_root().add_child(site)
 site.position=Vector3(176.5,0,55)
 var a=Tower.mount(site,3)
 check(a!=null,"original tower mount")
 if a!=null:
  check(a.check_signal_pair().size()==2,"exact revised pair accepted")
  var k="architecture-tidewatch:internal-qa:3"
  for x in [[0.,"near"],[64.,"near"],[69.,"near"],[71.,"far"],[68.,"far"],[63.,"near"],[287.,"far"],[329.,"far"],[331.,"unloaded"],[300.,"unloaded"],[285.,"far"],[63.,"near"]]:sample(a,x[0],x[1],"" if x[1]=="unloaded" else k)
  a.free()
 var fallback=Tower.mount(site,3)
 if fallback!=null:
  fallback.signal_r2_prefix="res://nonexistent-pair-"
  check(fallback.check_signal_pair().is_empty(),"missing revised pair rejected")
  sample(fallback,0.,"near","architecture-tidewatch:in-game:1")
  sample(fallback,71.,"far","architecture-tidewatch:in-game:1")
  fallback.free()
 else:check(false,"fallback mount")
 site.free()
 var f=FileAccess.open("res://recovered-environment-qa.json",FileAccess.WRITE)
 f.store_string(JSON.stringify({"scope":"isolated native imports and exact original signal tower stream loader, no renderer or player world","checks":tests,"failures":errors,"records":records,"stream":stream},"\t"));f.close()
 print("RECOVERED ENVIRONMENT ",tests-errors.size(),"/",tests," checks; failures: ",errors)
 quit(0 if errors.is_empty() else 1)
