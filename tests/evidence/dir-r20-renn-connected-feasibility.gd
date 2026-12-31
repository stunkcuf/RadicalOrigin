extends SceneTree
const Intake=preload("res://renn_workspace_import.gd")
const Binding=preload("res://renn_workspace_binding.gd")
const G=preload("res://game.gd")
const T=preload("res://trial_runtime.gd")
const W=preload("res://realm_world.gd")
const Store=preload("res://realm_store.gd")
const S=W.Sim
class FixtureGame extends G:
 func _ready():
  rng.seed=1001;volume=0.;ui=CanvasLayer.new();add_child(ui)
 func _process(_dt):pass
class FixtureRuntime extends T:
 func _ready():set_process(false)
 func local_id()->int:return 1
var world=W.new()
var ledger=Store.new()
var g:G
var t:T
var fails=[]
var report={}
func _initialize():call_deferred("run")
func need(ok:bool,msg:String):
 if not ok:fails.append(msg);printerr("FAIL ",msg)
func v(p:Vector3):return [p.x,p.y,p.z]
func tf(p:Transform3D):return [v(p.basis.x),v(p.basis.y),v(p.basis.z),v(p.origin)]
func box(p:AABB):return [v(p.position),v(p.end)]
func inventory(n:Node3D):
 var rows=[]
 for m in n.find_children("*","MeshInstance3D",true,false):
  if m.mesh==null:continue
  var nr=0;var ns=0;var verts=0
  for i in m.mesh.get_surface_count():
   var a=m.mesh.surface_get_arrays(i);ns+=1;verts+=a[Mesh.ARRAY_VERTEX].size();var ix=a[Mesh.ARRAY_INDEX];nr+=int((ix.size() if ix!=null and not ix.is_empty() else a[Mesh.ARRAY_VERTEX].size())/3.)
  rows.append({"path":str(n.get_path_to(m)),"visible":m.is_visible_in_tree(),"local":tf(n.global_transform.affine_inverse()*m.global_transform),"mesh_id":m.mesh.get_instance_id(),"triangles":nr,"surfaces":ns,"vertices":verts,"shadow":m.cast_shadow,"range_end":m.visibility_range_end,"range_start":m.visibility_range_begin,"lod_bias":m.lod_bias})
 return rows
func sample(s:Skeleton3D,meshes:Array,base:Transform3D):
 var mn=Vector3(INF,INF,INF);var mx=-mn;var grip_err=0.;var counts=0;var by={}
 var palm=s.find_bone("PalmR")
 var palm_pose=s.get_bone_global_pose(palm)
 for m in meshes:
  var lo=Vector3(INF,INF,INF);var hi=-lo
  var transforms=[]
  for b in m.skin.get_bind_count():
   var bi=m.skin.get_bind_bone(b)
   if bi<0:bi=s.find_bone(str(m.skin.get_bind_name(b)))
   if bi<0:need(false,"unresolved bone bind");return {}
   transforms.append(s.get_bone_global_pose(bi)*m.skin.get_bind_pose(b))
  for i in m.mesh.get_surface_count():
   var a=m.mesh.surface_get_arrays(i);var vertices=a[Mesh.ARRAY_VERTEX];var bones=a[Mesh.ARRAY_BONES];var weights=a[Mesh.ARRAY_WEIGHTS]
   if bones==null or weights==null or bones.size()!=weights.size():need(false,"arrays");return {}
   var count=int(bones.size()/vertices.size())
   for j in vertices.size():
    var p=Vector3.ZERO
    for k in count:
     var q=j*count+k
     if weights[q]!=0:p+=(transforms[bones[q]]*vertices[j])*weights[q]
    p=base*s.global_transform*p
    lo=lo.min(p);hi=hi.max(p);counts+=1
  mn=mn.min(lo);mx=mx.max(hi);by[str(m.name)]=[v(lo),v(hi)]
 return {"bounds":[v(mn),v(mx)],"parts":by,"vertices":counts,"palm":tf(palm_pose)}
func run():
 if OS.get_cmdline_user_args()!=PackedStringArray(["--isolated-local-qa"]) or not OS.get_environment("XDG_DATA_HOME").contains("/r94/qa/"):quit(3);return
 var path="user://r94-detached-role.json"
 need(Store.atomic_json(path,{"version":17,"profiles":{}}) and ledger.open(path),"fresh isolated v17")
 var hero=ledger.create("R94 Detached Role QA",0,0);need(world.add_player(1,"R94 Detached Role QA",0,0),"fresh hero")
 world.apply_profile(world.players[1],hero.profile);world.players[1].regional_quests=true
 world.players[1].p=Vector3(7.21797895431519,0,8.67205429077148);world.players[1].yaw=PI
 g=FixtureGame.new();root.add_child(g);t=FixtureRuntime.new(g);g.trial=t;g.add_child(t)
 t.sim=world;t.wants_realm=true;t.realm_build=3257;t.hosting=true;t.running=true;t.joined=true;t.enter_world()
 var f=world.snapshot_for(1);f["story"]=world.players[1].story.duplicate();t.receive_local(f);t.render(.05)
 var actor:Node3D=t.outpost_art.artisan;var rig=actor.get_node("Rig") as Node3D;var plate:Label3D=null
 for n in actor.get_children():
  if n is Label3D and n.text=="Artificer Renn":plate=n
 need(plate!=null and actor.get_meta("people",-1)==1 and actor.get_meta("art_role",0)==-1 and actor.global_position.distance_to(Vector3(10,0,12.6))<.00001,"exact native identity")
 var stock=inventory(actor);var actor_tf=actor.global_transform;var plate_tf=plate.global_transform
 var intake=Intake.new();need(intake.read_exact(OS.get_environment("QA_GLB")),"exact R18 intake")
 var binder=Binding.new();need(binder.apply_isolated(t.outpost_art,FileAccess.get_file_as_bytes(OS.get_environment("QA_CONTRACT")),intake.meshes,intake.pins),"exact isolated two slots "+binder.failure)
 if not binder.active:quit(10);return
 var ctx=[];var shelter=t.outpost_art.covers[1];var forge:Node3D=null
 for n in actor.get_parent().get_children():
  if n is Node3D:
   for l in n.get_children():
    if l is Label3D and l.text=="Conduit forge":forge=n
 need(forge!=null,"actual forge anchor")
 for group in [shelter,forge]:
  if group==null:continue
  for n in group.find_children("*","MeshInstance3D",true,false):
   if n.mesh==null:continue
   ctx.append({"group":"shelter" if group==shelter else "forge","path":str(group.get_path_to(n)),"world_box":box(n.global_transform*n.mesh.get_aabb()),"visible_at_synthetic_tick":n.is_visible_in_tree()})
 var model_path=OS.get_environment("QA_ROLE_GLB")
 need(FileAccess.get_sha256(model_path)=="f2b47471fcbf45ee0ec5c9fc694139e5d828289c39393ef13070cae8ba143102","exact immutable held role")
 var doc=GLTFDocument.new();var state=GLTFState.new()
 need(doc.append_from_file(model_path,state)==OK,"native role import")
 var model=doc.generate_scene(state)
 # Detached hidden root; never child of actual actor, never visible, never substitution.
 var sandbox=Node3D.new();sandbox.visible=false;root.add_child(sandbox);sandbox.add_child(model)
 var sk=model.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D;var ap=model.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer
 var meshes=model.find_children("*","MeshInstance3D",true,false)
 var ci=inventory(model);need(meshes.size()==7 and sk.get_bone_count()==16,"native 7 connected visual meshes / 16 joints")
 need(model.find_children("*","CollisionObject3D",true,false).is_empty() and model.find_children("*","CollisionShape3D",true,false).is_empty() and model.find_children("*","Label3D",true,false).is_empty(),"no candidate collider or identity label")
 need(ctx.filter(func(x):return x.group=="shelter").size()==7,"all seven nonempty R18 cover slots included even when hidden")
 var flags=[]
 for m in meshes:
  need(m.skin!=null and m.skin.get_bind_count()==16,"all meshes bound to original joints")
  var active_bones={}
  for i in m.mesh.get_surface_count():
   var a=m.mesh.surface_get_arrays(i);var bs=a[Mesh.ARRAY_BONES];var ws=a[Mesh.ARRAY_WEIGHTS]
   for j in ws.size():
    if ws[j]<=.000001:continue
    var bi=m.skin.get_bind_bone(bs[j]);var nm=str(m.skin.get_bind_name(bs[j])) if bi<0 else str(sk.get_bone_name(bi));active_bones[nm]=true
  flags.append({"name":str(m.name),"skin_bind_count":m.skin.get_bind_count(),"skeleton":str(m.skeleton),"active_bones":active_bones.keys()})
  if str(m.name).contains("ClassWeapon"):need(active_bones.keys()==["PalmR"],"all weapon weights remain on exact original right palm")
 var shapes=[];var watch="Renn_Watch_R1";var craft="Renn_CraftAcknowledgement_R1"
 # Native playback evaluated at full clip 60Hz fixed step. Detached hidden model only.
 for clip in [watch,craft]:
  ap.play(clip);ap.advance(0);ap.pause();var length=ap.get_animation(clip).length
  for i in range(0,roundi(length*60.)+1):
   ap.seek(minf(float(i)/60.,length),true);sk.force_update_all_bone_transforms()
   var row=sample(sk,meshes,actor_tf);row["clip"]=clip;row["t"]=float(i)/60.;shapes.append(row)
  ap.stop()
 var transitions=[]
 for phase in [0.,.75,1.5,2.25,3.,3.75,4.5,5.25]:
  ap.stop();ap.play(watch);ap.advance(0);ap.seek(phase,true);sk.force_update_all_bone_transforms()
  var before=[]
  for i in sk.get_bone_count():before.append(sk.get_bone_pose_rotation(i))
  ap.play(craft,.2);ap.advance(0);sk.force_update_all_bone_transforms()
  var start_error=0.
  for i in sk.get_bone_count():start_error=maxf(start_error,rad_to_deg(before[i].angle_to(sk.get_bone_pose_rotation(i))))
  var prev=[];var max_step=0.
  for i in sk.get_bone_count():prev.append(sk.get_bone_pose_rotation(i))
  for j in 12:
   ap.advance(1./60.);sk.force_update_all_bone_transforms()
   for i in sk.get_bone_count():
    var q=sk.get_bone_pose_rotation(i);max_step=maxf(max_step,rad_to_deg(prev[i].angle_to(q)));prev[i]=q
  var post=sample(sk,meshes,actor_tf)
  ap.stop();ap.play(craft);ap.advance(0);ap.seek(.2,true);sk.force_update_all_bone_transforms()
  var target_error=0.
  for i in sk.get_bone_count():target_error=maxf(target_error,rad_to_deg(prev[i].angle_to(sk.get_bone_pose_rotation(i))))
  transitions.append({"watch_phase":phase,"initial_pose_error_deg":start_error,"maximum_one_frame_bone_step_deg":max_step,"target_error_at_0_2s_deg":target_error,"post_bounds":post.bounds})
  ap.stop()
 # Actual stock idle still receives native updates while stock Rig hidden; do not insert role model.
 var stock_vis=rig.visible;var phases=[]
 for i in 120:
  g.clock+=.05;g.animate_actor(actor,false,false)
  if i==30:rig.visible=false
  if i==90:rig.visible=stock_vis
  phases.append({"t":float(i)/20.,"rig":tf(rig.transform),"rig_visible":rig.visible,"plate_visible":plate.is_visible_in_tree(),"actor_same":actor.global_transform==actor_tf,"plate_same":plate.global_transform==plate_tf})
 rig.visible=stock_vis
 var restored=inventory(actor);var same=true
 for i in stock.size():
  same=same and stock[i].mesh_id==restored[i].mesh_id and stock[i].shadow==restored[i].shadow and stock[i].visible==restored[i].visible
 need(same and actor.global_transform==actor_tf and plate.global_transform==plate_tf,"stock presentation identities preserved after isolated visibility rollback")
 need(binder.rollback(),"restore exact shelter")
 sandbox.free()
 report={"scope":"exact frozen3257/R13/R18 isolated synthetic stock actor placement, hidden detached original skinned source; headless fixed-step diagnostic not gameplay or acceptance","actor":tf(actor_tf),"label":plate.text,"label_transform":tf(plate_tf),"actor_colliders":actor.find_children("*","CollisionObject3D",true,false).size(),"stock_meshes":stock,"candidate_meshes":ci,"binds":flags,"context":ctx,"samples":shapes,"stock_idle":phases,"transitions":transitions,"stock_restore":same,"fails":fails}
 FileAccess.open(OS.get_environment("QA_SHOTS")+"/probe.json",FileAccess.WRITE).store_string(JSON.stringify(report))
 print("R94 detached role audit samples ",shapes.size()," stock restore ",same," errors ",fails)
 t.running=false;quit(0 if fails.is_empty() else 5)
