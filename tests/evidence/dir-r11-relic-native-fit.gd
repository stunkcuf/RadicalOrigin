extends SceneTree
# Exact frozen stock 3257. Isolated direct presentation API; not gameplay.
const Game=preload("res://game.gd")
const Avatar=preload("res://realm_avatar.gd")
const Sim=preload("res://trial_sim.gd")
const DT=1./60.
class FixtureGame extends Game:
 func _ready():
  rng.seed=1001;volume=0.;world=Node3D.new();add_child(world)
 func _process(_dt):pass
class Probe extends SkeletonModifier3D:
 var serial=0
 var row:Dictionary={}
 var actor:Node3D
 func _process_modification():
  var s=get_skeleton()
  if not is_instance_valid(actor) or s==null:return
  var q=actor.global_transform.affine_inverse()*s.global_transform
  var pose=[]
  for b in s.get_bone_count():pose.append(tx(s.get_bone_global_pose(b)))
  var ci=s.find_bone("Chest")
  row={"root_from_skeleton":tx(q),"bone_global_pose":pose,"root_from_chest_frame":tx(q*s.get_bone_global_pose(ci)*actor.badge.transform),"clip":str(actor.anim.current_animation),"clip_time":actor.anim.current_animation_position,"skill":actor.pose.skill,"elapsed":actor.pose.elapsed,"duration":actor.pose.duration,"action_serial":actor.pose.previous_action,"speed":actor.speed}
  serial+=1
 static func v(p:Vector3)->Array:return [p.x,p.y,p.z]
 static func tx(t:Transform3D)->Array:return [v(t.basis.x),v(t.basis.y),v(t.basis.z),v(t.origin)]
var g:Node3D
var a:Node3D
var probe:Probe
var rows=[]
var failures=[]
var sequence=0
var out=OS.get_environment("QA_SHOTS")
func _initialize():call_deferred("run")
func v(p:Vector3)->Array:return Probe.v(p)
func tx(t:Transform3D)->Array:return Probe.tx(t)
func save(name:String,data):
 var f=FileAccess.open(out+"/"+name,FileAccess.WRITE)
 f.store_string(JSON.stringify(data));f.close()
func check(ok:bool,msg:String):
 if not ok:failures.append(msg);push_error(msg)
func mesh_data(m:MeshInstance3D)->Dictionary:
 var s=a.bones
 var skin=m.skin
 var binds=[]
 if skin!=null:
  for i in skin.get_bind_count():
   var name=skin.get_bind_name(i)
   var b=s.find_bone(name) if not name.is_empty() else skin.get_bind_bone(i)
   check(b>=0 and b<s.get_bone_count(),"mapped bind "+str(m.name)+" "+str(i))
   binds.append({"index":i,"bone":b,"name":str(name),"inverse_bind":tx(skin.get_bind_pose(i))})
 var surf=[]
 for j in m.mesh.get_surface_count():
  var ar=m.mesh.surface_get_arrays(j)
  var vs=ar[Mesh.ARRAY_VERTEX]
  var verts=[]
  for p in vs:verts.append(v(p))
  var ids=[]
  if ar[Mesh.ARRAY_INDEX]!=null:ids=Array(ar[Mesh.ARRAY_INDEX])
  if ids.is_empty():
   for k in vs.size():ids.append(k)
  var mat=m.mesh.surface_get_material(j)
  var b=[];var w=[]
  if ar[Mesh.ARRAY_BONES]!=null:b=Array(ar[Mesh.ARRAY_BONES])
  if ar[Mesh.ARRAY_WEIGHTS]!=null:w=Array(ar[Mesh.ARRAY_WEIGHTS])
  check(b.size()==w.size(),"weights paired")
  var influences=int(b.size()/vs.size())
  if not b.is_empty():check(influences in [4,8],"valid influences")
  surf.append({"material":str(mat.resource_name) if mat!=null else "", "v":verts,"indices":ids,"bone_bind_indices":b,"weights":w,"influences":influences})
 return {"mesh":str(m.name),"path":str(a.get_path_to(m)),"skeleton_path":str(m.skeleton),"root_from_mesh":tx(a.global_transform.affine_inverse()*m.global_transform),"skeleton_from_mesh":tx(s.global_transform.affine_inverse()*m.global_transform),"binds":binds,"surfaces":surf}
func badge_data(rank_:int)->Dictionary:
 Sim.Loadouts.equip(g,a,rank_);Sim.Resonance.equip(g,a,rank_)
 var out_nodes=[]
 for m in a.badge.find_children("*","MeshInstance3D",true,false):
  var info=mesh_data(m)
  info["badge_from_mesh"]=tx(a.badge.global_transform.affine_inverse()*m.global_transform)
  out_nodes.append(info)
 return {"rank":rank_,"meshes":out_nodes}
func record(stage:String,move:Vector3,frames:int,every:int):
 for i in range(frames):
  a.position+=move*DT
  a.move_pose(DT);a.anim.advance(DT)
  var prev=probe.serial
  await process_frame
  if probe.serial==prev:await process_frame
  check(probe.serial>prev,"native stock modifier emitted frame "+stage)
  if i%every==0 or i==frames-1:
   var r=probe.row.duplicate(true);r.merge({"stage":stage,"frame":i,"frame_count":frames,"source_dt":DT})
   rows.append(r)
func run():
 g=FixtureGame.new();root.add_child(g)
 a=Avatar.create(g,Vector3.ZERO,0,0,true)
 if not is_instance_valid(a) or not a.has_method("fit_armor") or a.bones.get_bone_count()!=56:quit(2);return
 a.set_process(false);a.anim.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
 var s=a.bones;var ci=s.find_bone("Chest")
 var rest=[];var names=[]
 for b in s.get_bone_count():
  rest.append(tx(s.get_bone_global_rest(b)));names.append(str(s.get_bone_name(b)))
 var body=[]
 for m in a.meshes:body.append(mesh_data(m))
 var armors=[]
 for id in [1,2]:
  a.fit_armor(id)
  var armor:MeshInstance3D=a.gear.state[a.get_instance_id()].armor_node
  check(armor.visible and armor.mesh!=null and a.equipped.z==id,"actual armor "+str(id))
  armors.append({"id":id,"name":["","Sunward Vest","Stormthread Mantle"][id],"geometry":mesh_data(armor)})
 a.fit_armor(0)
 var badges=[]
 for id in [0,1,2,3,4]:badges.append(badge_data(id))
 Sim.Loadouts.equip(g,a,0);Sim.Resonance.equip(g,a,0)
 var rest_from_root=a.global_transform.affine_inverse()*s.global_transform*s.get_bone_global_rest(ci)*a.badge.transform
 var fit={"scope":"exact stock frozen 3257 PAX Vanguard LOD0 direct native presentation API; actual original body, produced fitted armor meshes and badge meshes; fixed-step pose diagnostic not gameplay", "bone_names":names,"bone_global_rest":rest,"chest_index":ci,"root_from_skeleton":tx(a.global_transform.affine_inverse()*s.global_transform),"badge_transform_local":tx(a.badge.transform),"root_from_chest_frame_at_rest":tx(rest_from_root),"badge_box":[v(a.badge_box.position),v(a.badge_box.size)],"body":body,"armors":armors,"badges":badges}
 save("native-fit-meshes.json",fit)
 # Actual stock modifier, then independent capture modifier, no pose mutation.
 probe=Probe.new();probe.actor=a;s.add_child(probe)
 await record("idle",Vector3.ZERO,180,15)
 await record("walk_forward",Vector3(0,0,-1.1),180,15)
 await record("walk_stop",Vector3.ZERO,30,5)
 await record("run_forward",Vector3(0,0,-1.85),180,15)
 await record("run_stop",Vector3.ZERO,40,5)
 for kind in [1,2,3,4,5,6]:
  sequence+=1;a.on_action(kind,sequence)
  var dur=a.gesture if kind==5 else a.pose.duration
  await record("stock_action_"+str(kind),Vector3.ZERO,int(ceil(dur/DT))+36,3)
 save("native-fit-poses.json",{"scope":"stock native skeleton after actual GripAndCombat modifier, direct actor on_action; no authority/input/footage claims","dt":DT,"rows":rows,"failures":failures})
 print("R11 NATIVE CHEST FIT ",JSON.stringify({"meshes":body.size(),"armor_variants":armors.size(),"badge_ranks":badges.size(),"poses":rows.size(),"rest":tx(rest_from_root),"badge_local":tx(a.badge.transform),"badge_box":[v(a.badge_box.position),v(a.badge_box.size)],"failures":failures}))
 quit(0 if failures.is_empty() else 6)
