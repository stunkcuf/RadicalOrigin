extends SceneTree
const Avatar=preload("res://realm_avatar.gd")
class Fixture extends Node3D:
 var world:Node3D
var checks:=0
var failures:Array[String]=[]
func _initialize():run.call_deferred()
func ck(ok:bool,msg:String):
 checks+=1
 if not ok:failures.append(msg);printerr(msg)
func vec(v:Vector3)->Array:return [v.x,v.y,v.z]
func xf(x:Transform3D)->Array:return [vec(x.origin),vec(x.basis.x),vec(x.basis.y),vec(x.basis.z)]
func run():
 var args=OS.get_cmdline_user_args()
 if args.size()!=1:quit(2);return
 var f=Fixture.new();root.add_child(f);f.world=Node3D.new();f.add_child(f.world)
 var a=Avatar.new();f.world.add_child(a);a.set_process(false)
 ck(a.install(f,0,0,true),"actual full PAX asset install")
 a.set_process(false);a.pose.active=false
 a.style=0;a.equipped=Vector3i(2,2,2);a.refit()
 var gs=a.gear.state[a.get_instance_id()]
 var wm=a.gear.get_mesh(gs.weapon);var original_mesh=wm.mesh
 var levels={};var old_mount=gs.socket.transform
 a.focus=false
 for d in [0.,6.,16.,35.,0.]:
  a.level_at(d)
  ck(a.gear.get_mesh(gs.weapon)==wm and wm.mesh==original_mesh and gs.socket.transform==old_mount,"actual original mount and weapon preserved across LOD")
  var hands={}
  for m:MeshInstance3D in a.meshes:
   if not "Hand" in m.name:continue
   ck(m.mesh==Avatar.tiers[0][m.name][a.detail],"actual selected LOD")
   ck(m.skin!=null,"actual skin retained")
   var binds=[]
   for i in m.skin.get_bind_count():
    var bi=m.skin.get_bind_bone(i)
    if bi<0:bi=a.bones.find_bone(m.skin.get_bind_name(i))
    ck(bi>=0 and bi<a.bones.get_bone_count(),"valid native bind")
    binds.append({"bone":bi,"pose":xf(m.skin.get_bind_pose(i))})
   var surfaces=[]
   for k in m.mesh.get_surface_count():
    var arr=m.mesh.surface_get_arrays(k)
    var vs=arr[Mesh.ARRAY_VERTEX];var bo=arr[Mesh.ARRAY_BONES];var we=arr[Mesh.ARRAY_WEIGHTS]
    ck(bo.size()==we.size() and bo.size()%vs.size()==0,"actual skin arrays")
    var verts=[]
    for v in vs:verts.append(vec(v))
    surfaces.append({"vertices":verts,"indices":Array(arr[Mesh.ARRAY_INDEX]),"bones":Array(bo),"weights":Array(we)})
   hands[m.name]={"binds":binds,"surfaces":surfaces,"mesh_transform":xf(m.transform)}
  ck(hands.size()==2,"two actual PAX hand meshes")
  levels[str(a.detail)]=hands
 var result={"checks":checks,"failures":failures,"levels":levels}
 var file=FileAccess.open(args[0],FileAccess.WRITE);file.store_string(JSON.stringify(result));file.close()
 print("ACTUAL HAND LOD ",checks-failures.size(),"/",checks," levels=",levels.size())
 f.free();quit(0 if failures.is_empty() else 2)
