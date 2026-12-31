extends RefCounted
# Internal isolated-only experiment; NEVER enabled by an ordinary launcher/runtime.
const PIN="f2b47471fcbf45ee0ec5c9fc694139e5d828289c39393ef13070cae8ba143102"
const WATCH="Renn_Watch_R1"
const CRAFT="Renn_CraftAcknowledgement_R1"
const PARTS={"Renn_Torso":[1328,6,2072],"Renn_Head":[696,5,1042],"Renn_ArmL":[940,5,1222],"Renn_ArmR":[940,5,1222],"Renn_LegL":[452,4,728],"Renn_LegR":[452,4,728],"Renn_ClassWeapon":[788,6,1552]}
var enabled=false
var blocked=false
var path=""
var active=false
var model:Node3D
var actor:Node3D
var rig:Node3D
var plate:Label3D
var sk:Skeleton3D
var ap:AnimationPlayer
var meshes=[]
var stock_meshes=[]
var flags=[]
var actor_tf:Transform3D
var plate_tf:Transform3D
var stock_visible=true
var seen_starts=0
var acknowledged=false
var failure=""
var events=[]
var rows=[]
var rest_vertices={}
var latest_displacement=0.
var previous_bones=[]
var context=[]
var start_boundary=0.
var last_ack_position=0.
var max_bone_step=0.
var last_model_id=0
func arm_isolated(p:String)->bool:
 if OS.get_cmdline_user_args()!=PackedStringArray(["--isolated-local-qa"]) or not OS.get_environment("XDG_DATA_HOME").contains("/r95/qa/"):return false
 if FileAccess.get_sha256(p)!=PIN:return false
 path=p;enabled=true;return true
func vec(p:Vector3):return [p.x,p.y,p.z]
func bb(p:AABB):return [vec(p.position),vec(p.end)]
func note(t,kind:String,extra={}):
 events.append({"tick":int(t.frame.get("tick",-1)),"kind":kind,"extra":extra})
func reject(t,why:String):
 failure=why;rollback(t,why);blocked=true
func lifecycle(t)->bool:
 return enabled and not blocked and t.renn_role_receipt.valid_client(t) and t.renn_role_receipt.safe_frame(t.frame,t.local_id())
func spec(m:MeshInstance3D)->Array:
 var tris=0;var vertices=0
 if m.mesh==null:return []
 for i in m.mesh.get_surface_count():
  var a=m.mesh.surface_get_arrays(i);var ix=a[Mesh.ARRAY_INDEX];vertices+=a[Mesh.ARRAY_VERTEX].size();tris+=int((ix.size() if ix!=null and not ix.is_empty() else a[Mesh.ARRAY_VERTEX].size())/3.)
 return [tris,m.mesh.get_surface_count(),vertices]
func flag(m:MeshInstance3D)->Array:return [m.mesh.get_instance_id(),m.visible,m.cast_shadow,m.visibility_range_begin,m.visibility_range_end,m.lod_bias]
func stock_same()->bool:
 if not is_instance_valid(actor) or not is_instance_valid(rig) or not is_instance_valid(plate) or actor.global_transform!=actor_tf or plate.global_transform!=plate_tf or plate.text!="Artificer Renn" or (stock_meshes.size()!=7):return false
 for i in stock_meshes.size():
  if not is_instance_valid(stock_meshes[i]) or flag(stock_meshes[i])!=flags[i]:return false
 return true
func prepare(t)->bool:
 actor=t.renn_role_receipt.actor(t)
 if not is_instance_valid(actor) or actor.global_position.distance_to(Vector3(10,0,12.6))>.00001 or actor.global_transform.basis!=Basis.IDENTITY:return false
 rig=actor.get_node("Rig") as Node3D;plate=null
 for n in actor.get_children():
  if n is Label3D and n.text=="Artificer Renn":plate=n
 if not is_instance_valid(plate) or not plate.is_visible_in_tree() or not rig.visible:return false
 actor_tf=actor.global_transform;plate_tf=plate.global_transform;stock_visible=rig.visible
 stock_meshes=rig.find_children("*","MeshInstance3D",true,false);flags=[]
 if stock_meshes.size()!=7:return false
 for m in stock_meshes:flags.append(flag(m))
 if actor.find_children("*","CollisionObject3D",true,false).size()!=0:return false
 # Parse exact immutable source in detached tree, fail closed before touching actual Rig.
 if FileAccess.get_sha256(path)!=PIN:return false
 var doc=GLTFDocument.new();var state=GLTFState.new()
 if doc.append_from_file(path,state)!=OK:return false
 model=doc.generate_scene(state)
 if not is_instance_valid(model):return false
 var skeletons=model.find_children("*","Skeleton3D",true,false);var players=model.find_children("*","AnimationPlayer",true,false)
 meshes=model.find_children("*","MeshInstance3D",true,false)
 if model.transform!=Transform3D.IDENTITY or skeletons.size()!=1 or players.size()!=1 or meshes.size()!=7 or not model.find_children("*","CollisionObject3D",true,false).is_empty() or not model.find_children("*","CollisionShape3D",true,false).is_empty() or not model.find_children("*","Label3D",true,false).is_empty():return false
 sk=skeletons[0];ap=players[0]
 if sk.get_bone_count()!=16 or not ap.has_animation(WATCH) or not ap.has_animation(CRAFT) or absf(ap.get_animation(WATCH).length-6.)>.002 or absf(ap.get_animation(CRAFT).length-4.8)>.002:return false
 var names={}
 for m in meshes:
  if not PARTS.has(str(m.name)) or names.has(str(m.name)) or spec(m)!=PARTS[str(m.name)] or m.skin==null or m.skin.get_bind_count()!=16:return false
  names[str(m.name)]=true
  if str(m.name)=="Renn_ClassWeapon":
   for i in m.mesh.get_surface_count():
    var a=m.mesh.surface_get_arrays(i)
    for j in a[Mesh.ARRAY_WEIGHTS].size():
     if a[Mesh.ARRAY_WEIGHTS][j]<=.000001:continue
     var b=a[Mesh.ARRAY_BONES][j];var bi=m.skin.get_bind_bone(b)
     var bn=str(m.skin.get_bind_name(b)) if bi<0 else str(sk.get_bone_name(bi))
     if bn!="PalmR":return false
 # Exact actual renderer's stock Rig and actor remain as-is; only visibility.
 # Hidden candidate is placed with unchanged original identity transform.
 model.name="R95_IsolatedConnectedRole";model.visible=false;actor.add_child(model)
 ap.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
 ap.get_animation(WATCH).loop_mode=Animation.LOOP_LINEAR;ap.get_animation(CRAFT).loop_mode=Animation.LOOP_NONE
 ap.play(WATCH);ap.advance(0);sk.force_update_all_bone_transforms()
 var neutral=skin_points();if neutral.is_empty():return false
 rest_vertices=neutral
 if not stock_same():return false
 context=[];var cover=t.outpost_art.covers[1];var forge:Node3D=null
 for n in actor.get_parent().get_children():
  if n is Node3D:
   for l in n.get_children():
    if l is Label3D and l.text=="Conduit forge":forge=n
 if not is_instance_valid(forge):return false
 for group in [cover,forge]:
  for n in group.find_children("*","MeshInstance3D",true,false):
   if n.mesh!=null:context.append(n)
 if context.size()!=40:return false
 rig.visible=false;model.visible=true;active=true;seen_starts=t.renn_role_receipt.starts;acknowledged=false;previous_bones=[];last_model_id=model.get_instance_id()
 note(t,"watch mounted",{"actor_id":actor.get_instance_id(),"model_id":last_model_id,"stock_rig_visible":rig.visible,"candidate_visible":model.visible,"label_visible":plate.is_visible_in_tree(),"anchor":vec(actor.global_position),"stock_rig_y":rig.position.y})
 return true
func skin_points()->Dictionary:
 var by={}
 if not is_instance_valid(sk):return by
 for m in meshes:
  var transforms=[]
  for b in m.skin.get_bind_count():
   var bi=m.skin.get_bind_bone(b)
   if bi<0:bi=sk.find_bone(str(m.skin.get_bind_name(b)))
   if bi<0:return {}
   transforms.append(sk.get_bone_global_pose(bi)*m.skin.get_bind_pose(b))
  var buf=PackedVector3Array()
  for i in m.mesh.get_surface_count():
   var a=m.mesh.surface_get_arrays(i);var vs=a[Mesh.ARRAY_VERTEX];var bones=a[Mesh.ARRAY_BONES];var weights=a[Mesh.ARRAY_WEIGHTS]
   if bones==null or weights==null or bones.size()!=weights.size():return {}
   var count=int(bones.size()/vs.size())
   for j in vs.size():
    var p=Vector3.ZERO
    for k in count:
     var q=j*count+k
     if weights[q]!=0:p+=(transforms[bones[q]]*vs[j])*weights[q]
    buf.append(sk.global_transform*p)
  by[str(m.name)]=buf
 return by
func bounds(vs:PackedVector3Array)->AABB:
 var lo=Vector3(INF,INF,INF);var hi=-lo
 for p in vs:lo=lo.min(p);hi=hi.max(p)
 return AABB(lo,hi-lo)
func distance(a:AABB,b:AABB)->float:
 var delta=(a.position-b.end).max(b.position-a.end).max(Vector3.ZERO)
 return delta.length()
func sample(t):
 if not active:return
 sk.force_update_all_bone_transforms()
 var pts=skin_points();if pts.is_empty():reject(t,"skin sample unavailable");return
 latest_displacement=0.
 var by={};var context_dist=INF;var hero_dist=INF;var hero=t.player_art.get(t.local_id());var hero_boxes=[];var in_view=0;var nearest_part="";var nearest_mesh="";var other_hero=false;var hero_names=[]
 # Actual local rendered character body AABBs, including all visible native Rig meshes, at the current issued pose.
 if is_instance_valid(hero):
  # Actual RealmAvatar original body is dynamically attached, not named Rig.
  # These are native transformed imported mesh bounds, NOT deformed vertex clearance.
  var hr=hero.get("body") if hero.get_script()!=null and "body" in hero else hero.get_node_or_null("Rig")
  if is_instance_valid(hr):
   for n in hr.find_children("*","MeshInstance3D",true,false):
    if n.mesh!=null:
     hero_boxes.append(n.global_transform*n.mesh.get_aabb())
     hero_names.append([str(n.name),n.is_visible_in_tree(),n.layers])
 var bones=[];var step=0.
 for i in sk.get_bone_count():
  var q=sk.get_bone_pose_rotation(i);bones.append(q)
  if previous_bones.size()==sk.get_bone_count():step=maxf(step,rad_to_deg(previous_bones[i].angle_to(q)))
 previous_bones=bones;max_bone_step=maxf(max_bone_step,step)
 for part in pts:
  var vs:PackedVector3Array=pts[part];var a=bounds(vs);by[part]=bb(a)
  for i in vs.size():latest_displacement=maxf(latest_displacement,vs[i].distance_to(rest_vertices[part][i]))
  for n in context:
   if is_instance_valid(n) and n.mesh!=null:context_dist=minf(context_dist,distance(a,n.global_transform*n.mesh.get_aabb()))
  for b in hero_boxes:
   var d=distance(a,b)
   if d<hero_dist:hero_dist=d;nearest_part=part
  if is_instance_valid(t.g.cam) and t.g.cam.is_position_in_frustum(a.get_center()):in_view+=1
 rows.append({"tick":int(t.frame.get("tick",-1)),"clip":str(ap.current_animation),"position":ap.current_animation_position,"stock_rig_visible":rig.visible,"candidate_visible":model.is_visible_in_tree(),"stock_label_visible":plate.is_visible_in_tree(),"root_same":stock_same(),"stock_rig_y":rig.position.y,"candidate_displacement_from_neutral":latest_displacement,"max_bone_step_deg":step,"context_box_distance":context_dist,"local_body_box_distance":hero_dist if hero_dist<INF else -1.,"local_body_parts":hero_boxes.size(),"local_body_native_meshes":hero_names,"nearest_role_part":nearest_part,"candidate_parts_frustum":in_view,"camera":vec(t.g.cam.global_position),"hero":vec(hero.global_position) if is_instance_valid(hero) else [],"bounds":by})
 if not stock_same() or rig.visible or not model.is_visible_in_tree() or not plate.is_visible_in_tree():reject(t,"atomic visual ownership / stock identity")
func advance(t,dt:float):
 if not enabled:return
 if not lifecycle(t):
  if active:rollback(t,"invalid client or stale snapshot");blocked=true
  return
 if not active:
  if blocked:return
  if not prepare(t):reject(t,"exact actor/asset/geometry validation");return
 var driver=t.renn_role_receipt
 if driver.starts!=seen_starts:
  if driver.starts!=seen_starts+1 or driver.phase!="ack" or driver.actor_id!=actor.get_instance_id():reject(t,"receipt ownership mismatch");return
  seen_starts=driver.starts;acknowledged=true;ap.play(CRAFT,.2);ap.advance(0);last_ack_position=0.;note(t,"craft start",{"serial":driver.serial,"accepted_tick":driver.accepted_tick,"starts":seen_starts})
 if acknowledged:
  if driver.phase!="ack":
   if driver.reason=="complete":
    ap.advance(maxf(0.,4.8-last_ack_position));sk.force_update_all_bone_transforms();last_ack_position=4.8;sample(t);note(t,"full craft complete",{"position":last_ack_position,"native_neutral_displacement":latest_displacement});ap.play(WATCH,.2);ap.advance(0);acknowledged=false;note(t,"watch recovery",{})
   else:rollback(t,"receipt retired "+driver.reason);blocked=true;return
  else:
   ap.advance(clampf(dt,0.,.15));last_ack_position=minf(4.8,last_ack_position+clampf(dt,0.,.15))
 else:ap.advance(clampf(dt,0.,.15))
 # Sampling after actual native scene render occurs in the fixture, not shipping render loop.
func rollback(t,why:String):
 if is_instance_valid(model):
  if active and is_instance_valid(ap):
   sk.force_update_all_bone_transforms();var pts=skin_points();latest_displacement=0.
   for part in pts:
    for i in pts[part].size():latest_displacement=maxf(latest_displacement,pts[part][i].distance_to(rest_vertices[part][i]))
  model.visible=false;model.free()
 if active and is_instance_valid(rig):
  rig.visible=stock_visible
  note(t,"stock restored",{"reason":why,"last_ack_position":last_ack_position,"candidate_displacement_from_neutral":latest_displacement,"stock_handles_unchanged":stock_same(),"stock_rig_visible":rig.visible,"label_visible":plate.is_visible_in_tree()})
 active=false;acknowledged=false;model=null;sk=null;ap=null;meshes=[];rest_vertices={};previous_bones=[]
func new_session(t):
 rollback(t,"session/actual leave");blocked=false;seen_starts=t.renn_role_receipt.starts
