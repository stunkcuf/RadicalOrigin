extends SceneTree
const Avatar=preload("res://realm_avatar.gd")
const Solver=preload("res://pax_causal_contact_r2.gd")
const Sim=preload("res://trial_sim.gd")
const Protocol=preload("res://trial_protocol.gd")
const InputCode=preload("res://combat_input.gd")
class Fixture extends Node3D:
 var world:Node3D
var a:Node3D
var s:Skeleton3D
var kit:Node3D
var socket:Node3D
var solver=Solver.new()
var checks:=0
var failures:Array[String]=[]
var gear={}
var traces=[]
var hand:int
var base:Array[Transform3D]
func _initialize():run.call_deferred()
func ck(ok:bool,msg:String):
 checks+=1
 if not ok:failures.append(msg);printerr(msg)
func vec(v:Vector3)->Array:return [v.x,v.y,v.z]
func trans(x:Transform3D)->Array:return [vec(x.origin),vec(x.basis.x),vec(x.basis.y),vec(x.basis.z)]
func vecs(v):
 var out=[]
 if v==null:return out
 for n in v:
  if n is Vector3:out.append(vec(n))
  elif n is Vector2:out.append([n.x,n.y])
  else:out.append(n)
 return out
func tex_hash(t:Texture2D)->String:
 if not t:return ""
 var im:=t.get_image()
 return "" if not im else im.get_data().hex_encode().sha256_text()
func mat_data(mat:StandardMaterial3D)->Dictionary:
 return {"material":mat.resource_name,"albedo":[mat.albedo_color.r,mat.albedo_color.g,mat.albedo_color.b,mat.albedo_color.a],"roughness":mat.roughness,"metallic":mat.metallic,"texture":mat.albedo_texture!=null,"albedo_pixels":tex_hash(mat.albedo_texture),"normal_pixels":tex_hash(mat.normal_texture),"roughness_pixels":tex_hash(mat.roughness_texture),"metallic_pixels":tex_hash(mat.metallic_texture),"ao_pixels":tex_hash(mat.ao_texture)}
func mesh_data(m:MeshInstance3D,full:bool)->Dictionary:
 var surfaces=[]
 for i in m.mesh.get_surface_count():
  var arr=m.mesh.surface_get_arrays(i)
  var mat=m.mesh.surface_get_material(i) as StandardMaterial3D
  var active=m.get_active_material(i) as StandardMaterial3D
  ck(mat!=null and active!=null,"actual source and active StandardMaterial")
  var d=mat_data(mat)
  d["active"]=mat_data(active)
  var arrays={"vertices":vecs(arr[Mesh.ARRAY_VERTEX]),"normals":vecs(arr[Mesh.ARRAY_NORMAL]),"uv":vecs(arr[Mesh.ARRAY_TEX_UV]),"indices":vecs(arr[Mesh.ARRAY_INDEX]),"tangents":vecs(arr[Mesh.ARRAY_TANGENT])}
  ck(arr[Mesh.ARRAY_VERTEX].size()>0 and arr[Mesh.ARRAY_INDEX].size()%3==0,"actual mesh geometry")
  d["triangles"]=arr[Mesh.ARRAY_INDEX].size()/3
  d["array_sha256"]=JSON.stringify(arrays).sha256_text()
  if full:d.merge(arrays)
  surfaces.append(d)
 return {"surfaces":surfaces,"mesh_transform":trans(m.transform),"aabb":[vec(m.mesh.get_aabb().position),vec(m.mesh.get_aabb().size)]}
func record_mesh(style:int,tier:int,choice:int):
 a.style=style
 a.equipped=Vector3i(tier,choice,choice)
 a.refit()
 var gs=kit.state[a.get_instance_id()]
 var m=kit.get_mesh(gs.weapon)
 ck(gs.style==style and gs.tier==tier and gs.choice==choice,"actual style/tier/choice mounted")
 ck(socket==gs.socket and socket.transform.is_equal_approx(kit.mount_transform(0,s)),"original grip transform")
 var mesh=mesh_data(m,style==0)
 mesh["weapon_root"]=trans(gs.weapon.transform)
 mesh["chest_choice"]=gs.chest
 mesh["chest"]=mesh_data(gs.armor_node,false) if choice>0 else {}
 gear["%s:%s:%s"%[style,tier,choice]]=mesh
func wire_decode(sim)->Dictionary:
 var data:Dictionary=Protocol.decode(bytes_to_var(var_to_bytes(Protocol.encode(sim.snapshot(),true))),false,true)
 return data.players[1]
func capture(dt:float,row:Dictionary,t:float,kind:String,rows:Array):
 solver.apply_pose(s,base)
 a.move_pose(dt)
 a.anim.advance(dt)
 s.force_update_all_bone_transforms()
 base=solver.capture(s)
 a.pose.apply_pose(s)
 s.force_update_all_bone_transforms()
 var post=solver.capture(s)
 ck(solver.valid_pose(post),"actual finite post modifier pose")
 var g=s.get_bone_global_pose(hand)*socket.transform
 ck(g.is_equal_approx(solver.fk(post)[hand]*socket.transform),"actual socket FK")
 var p=[]
 for b in post:
  var q=solver.rot(b)
  p.append([vec(b.origin),[q.x,q.y,q.z,q.w],vec(b.basis.get_scale())])
 rows.append({"t":t,"kind":kind,"pose":p,"socket":trans(g),"clip":str(a.anim.current_animation),"rate":a.anim.speed_scale,"root":vec(a.position),"yaw":a.rotation.y,"action":row.action,"serial":row.action_id,"duration":a.pose.duration,"elapsed":a.pose.elapsed})
func test_action(tier:int,choice:int,prior_action:int,dir:Vector2):
 var sim=Sim.new()
 ck(sim.add_player(1,"VanguardFitQA",0,0),"isolated PAX style0")
 sim.phase="wave"
 var p:Dictionary=sim.players[1]
 p.p=Vector3(0,0,8);p.commissions=0 if tier==0 else 2;p.clears=1 if tier==2 else 0
 p.weapon_choice=[3,choice];p.armor=[3,choice];p.hp=p.max_hp-10.
 var at:Vector3=p.p+Vector3(0,0,-1.5)
 sim.foes={701:{"id":701,"profile":Sim.Combat.profile(2,0),"p":at,"home":at,"hp":5000.,"max_hp":5000.,"base_hp":5000.,"yaw":0.,"cast":{},"wind":0.,"cd":90.,"sequence":0,"alert":true,"site":0,"contributors":{}}}
 var w=Sim.Choices.read(Sim.Choices.packet(Sim.zone_for_phase(sim.phase),sim.players,1),1)
 var armor=Sim.Armor.read(Sim.Armor.packet(Sim.zone_for_phase(sim.phase),sim.players,1),1)
 ck(w.roster[1]==choice and armor.roster[1]==choice and Sim.Weapon.tier(p)==tier,"authoritative tier and ownership receipt")
 a.style=0;a.equipped=Vector3i(Sim.Weapon.tier(p),w.roster[1],armor.roster[1]);a.refit()
 a.down=false;a.gesture=0.;a.speed=0.;a.directional_index=-1;a.position=p.p;a.prior=a.position
 a.rotation.y=float(p.yaw)-PI
 a.pose.action_style=0;a.pose.weapon_choice=choice;a.pose.previous_action=-1;a.pose.duration=0.;a.pose.elapsed=0.;a.pose.moving=false;a.pose.skill=0;a.pose.armed=true
 for i in s.get_bone_count():s.reset_bone_pose(i)
 a.anim.stop(true);a.anim.play("Idle");a.anim.advance(0.);s.force_update_all_bone_transforms();base=solver.capture(s)
 var rows=[]
 var row=wire_decode(sim)
 # Real committed movement packet and advancing authority simulation before action.
 for j in 4:
  ck(sim.movement(1,j+1,Vector2(0,-1)),"movement queued")
  sim.step()
  row=wire_decode(sim);a.position=row.p;a.rotation.y=float(row.yaw)-PI
  capture(1./30.,row,j/30.,"walk",rows)
 var serial=row.action_id
 ck(sim.action(1,1,prior_action),"queued prior action")
 sim.step();row=wire_decode(sim)
 ck(row.action_id!=serial,"committed action serial "+str(prior_action))
 var kind=Protocol.visual_action(row,true)
 a.on_action(kind,row.action_id)
 ck(a.pose.skill==kind and a.pose.previous_action==row.action_id,"source on_action received committed serial")
 a.position=row.p;a.rotation.y=float(row.yaw)-PI
 for j in 5:capture(.032,row,j*.032,"prior",rows)
 serial=row.action_id
 var origin:Vector3=p.p
 ck(sim.action(1,2,InputCode.dodge_code(dir)),"dodge queued")
 ck(sim.movement(1,5,-dir),"opposite stale movement queued")
 sim.step();row=wire_decode(sim)
 ck(row.action==4 and row.action_id!=serial,"one committed dodge")
 var disp:Vector3=row.p-origin
 var exp:=dir if dir.length_squared()>.001 else Vector2(0,-1).rotated(-float(p.yaw))
 ck(Vector2(disp.x,disp.z).normalized().dot(exp)>.99,"direction authority")
 a.on_action(Protocol.visual_action(row,true),row.action_id)
 ck(a.pose.skill==4 and a.pose.previous_action==row.action_id,"source dodge visual")
 a.position=row.p;a.rotation.y=float(row.yaw)-PI
 capture(0.,row,0.,"dodge",rows)
 for j in 12:capture(1./30.,row,(j+1)/30.,"dodge",rows)
 traces.append({"tier":tier,"choice":choice,"prior_action":prior_action,"dir":[dir.x,dir.y],"authority_delta":vec(disp),"rows":rows})
func write_json(path:String,d:Variant):
 var f=FileAccess.open(path,FileAccess.WRITE);f.store_string(JSON.stringify(d));f.close()
func run():
 var args=OS.get_cmdline_user_args()
 if args.size()!=1:quit(2);return
 var f=Fixture.new();root.add_child(f);f.world=Node3D.new();f.add_child(f.world)
 a=Avatar.new();f.world.add_child(a);a.set_process(false)
 ck(a.install(f,0,0,true),"original PAX actual install")
 a.set_process(false);s=a.bones;kit=a.gear;socket=kit.state[a.get_instance_id()].socket
 a.pose.active=false;a.anim.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
 ck(solver.setup(s),"actual PAX rig")
 hand=s.find_bone("Hand.R")
 for style in 4:
  for tier in 3:
   for choice in 3:record_mesh(style,tier,choice)
 a.style=0;a.equipped=Vector3i(1,1,1);a.refit()
 var lod={}
 a.focus=false
 for d in [0.,6.,16.,35.,0.]:
  a.level_at(d)
  var count:=0
  for m in a.meshes:
   ck(m.mesh==Avatar.tiers[0][m.name][a.detail],"original LOD resource")
   for k in m.mesh.get_surface_count():count+=m.mesh.surface_get_array_index_len(k)/3
  lod[str(d)+":"+str(a.detail)]=count
 # 9 tier+choice combinations x 12 action paths; 8 dirs and stationary + basic/signature/alternate.
 for tier in 3:
  for choice in 3:
   for dir in [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT,Vector2(-1,-1).normalized(),Vector2(1,-1).normalized(),Vector2(-1,1).normalized(),Vector2(1,1).normalized(),Vector2.ZERO]:
    test_action(tier,choice,3,dir)
   for prior_action in [1,2,Sim.Kit.ALTERNATE]:test_action(tier,choice,prior_action,Vector2.RIGHT)
 write_json(args[0]+".geometry.json",{"gear":gear,"socket":trans(socket.transform),"lod":lod})
 write_json(args[0]+".action.json",{"checks":checks,"failures":failures,"traces":traces})
 print("ACTUAL FITTER ",checks-failures.size(),"/",checks," fit=",gear.size()," paths=",traces.size())
 f.free();quit(0 if failures.is_empty() else 2)
