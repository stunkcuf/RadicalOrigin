extends SceneTree
const Baseline=preload("res://tests/tidewatch_baseline_reach.gd")
const Candidate=preload("res://reach_art.gd")
var checks:=0
var failures:=0
func check(ok:bool,label:String):
 checks+=1
 if not ok:
  failures+=1
  push_error(label)
class WorldFixture extends Node:
 var world:=Node3D.new()
func _initialize():run.call_deferred()
func run():
 var g:=WorldFixture.new()
 root.add_child(g)
 g.add_child(g.world)
 for modern in [true,false]:
  var t:=Time.get_ticks_msec()
  var original:=Baseline.ground_mesh(modern)
  var elapsed:=Time.get_ticks_msec()-t
  t=Time.get_ticks_msec()
  Candidate.ground(g,modern)
  var node:=g.world.get_child(0) as MeshInstance3D
  var candidate:=node.mesh as ArrayMesh
  var elapsed2:=Time.get_ticks_msec()-t
  check(node.name=="BasinGround","actual ground node")
  var a:=original.surface_get_arrays(0)
  var b:=candidate.surface_get_arrays(0)
  for k in range(Mesh.ARRAY_MAX):
   if k!=Mesh.ARRAY_TEX_UV2:check(a[k]==b[k],"full original geometry and paint channel "+str(k))
  var weights:PackedVector2Array=b[Mesh.ARRAY_TEX_UV2]
  var vertices:PackedVector3Array=b[Mesh.ARRAY_VERTEX]
  check(weights.size()==vertices.size(),"mask matches vertex count")
  var nonzero:=0
  var bounded:=true
  for i in range(weights.size()):
   bounded=bounded and weights[i].is_finite() and weights[i].x>=0. and weights[i].x<=1. and weights[i].y==0.
   if weights[i].x>.01:nonzero+=1
  check(bounded,"every road weight bounded")
  check(nonzero>0 and nonzero<weights.size(),"nontrivial road mask")
  check(original.get_aabb()==candidate.get_aabb(),"bounds exact")
  var material:=node.material_override as ShaderMaterial
  check(material.shader.resource_path=="res://tidewatch_surface_r2/Tidewatch-Surface-R2.gdshader","actual installed candidate shader")
  for s in ["trail","meadow"]:
   for c in ["albedo","normal","roughness"]:
    var tex:=material.get_shader_parameter(s+"_"+c) as Texture2D
    check(tex!=null and tex.get_width()==1024 and tex.get_height()==1024,"exact 1K resource "+s+" "+c)
  # Actual rebase preserves local geometry and UV inputs.
  for offset in [Vector3.ZERO,-Candidate.Land.START,-Candidate.Land.SITES[0]]:
   g.world.position=offset
   check(node.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]==vertices,"local ground positions exact")
  print("mode ",modern," vertices ",vertices.size()," index count ",b[Mesh.ARRAY_INDEX].size()," weighted ",nonzero," base mesh ms ",elapsed," candidate mesh+material ms ",elapsed2)
  node.free()
 g.free()
 print("Full Reach meshes ",checks-failures,"/",checks,"; headless CPU mesh times only, NOT GPU performance")
 quit(1 if failures else 0)
