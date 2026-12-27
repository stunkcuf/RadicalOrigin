extends SceneTree
## Isolated scene construction and invalid-kit fallback, no account, server or save.
const Game=preload("res://game.gd")
const Reach=preload("res://reach_art.gd")
const Outpost=preload("res://realm_outpost.gd")
const Runtime=preload("res://trial_runtime.gd")
const Sim=Runtime.Sim
const Land=Sim.Land
var checks:=0
var failures:=0
func _initialize():run.call_deferred()
func ck(ok:bool,label_:String):
 checks+=1
 if not ok:
  failures+=1
  if failures<=25:push_error(label_)
func plaza_count(town:Node3D)->int:
 var found:=0
 for n:MeshInstance3D in town.find_children("*","MeshInstance3D",true,false):
  if n.material_override is ShaderMaterial and n.material_override.get_shader_parameter("paving")==true:found+=1
 return found
func check_towns(world:Node3D,active:bool):
 for i in range(Land.SITES.size()):
  var town:=world.get_node("Town"+str(i)) as Node3D
  ck(is_instance_valid(town),"town present "+str(i))
  ck(town.position==Land.SITES[i],"town origin "+str(i))
  ck(plaza_count(town)==(0 if active and i==0 else 1),"slab selection "+str(i))
  ck(town.get_meta("colliders").size()>0,"town collision anchors present "+str(i))
func check_maps(mat:ShaderMaterial,street:bool):
 for prefix in (["trail","meadow","paving"] if street else ["trail","meadow"]):
  for suffix in ["albedo","normal","roughness"]:
   var t:=mat.get_shader_parameter(prefix+"_"+suffix) as Texture2D
   var size:=2048 if prefix=="paving" else 1024
   ck(t!=null and t.get_width()==size and t.get_height()==size,"all "+prefix+" "+suffix+" exact dimensions")
# Override only fake resource paths, never actual imported resources.
func alias_kit(path:String,wrong:String="")->Array:
 var live:=Reach.tidewatch_street_resources()
 var refs:Array=[]
 var shader:=live.shader.duplicate() as Shader
 shader.take_over_path(path+"Tidewatch-Street-R2.gdshader");refs.append(shader)
 for label in ["Albedo","Normal","Roughness"]:
  if label==wrong and wrong=="Roughness":continue
  var tex:Texture2D
  if label==wrong:
   tex=ImageTexture.create_from_image(Image.create(16,16,false,Image.FORMAT_RGB8))
  else:tex=live[label.to_lower()].duplicate() as Texture2D
  tex.take_over_path(path+"Tidewatch-Street-R2-"+label+".png");refs.append(tex)
 return refs
func run():
 if not OS.get_environment("XDG_DATA_HOME").contains("street-runtime-qa-"):quit(3);return
 var g:=Game.new()
 var parent:=Node3D.new();root.add_child(parent)
 var world:=Node3D.new();world.name="Windreach";parent.add_child(world)
 g.world=world
 # Use actual outpost creation, same ground/towns sequence as switch_zone.
 var bundle:=Outpost.create(g,false,true)
 ck(world.get_meta("tidewatch_street_terrain",false),"actual full world selected entire kit")
 ck(g.world==world,"town world owner restored")
 check_towns(world,true)
 var basin:=world.get_node("BasinGround") as MeshInstance3D
 var mat:=basin.material_override as ShaderMaterial
 ck(mat.shader.resource_path.ends_with("Tidewatch-Street-R2.gdshader"),"actual full scene material")
 check_maps(mat,true)
 ck(bundle.hearth_posts.size()==70,"unchanged seven town rest and street lights")
 var cover:=world.get_node("NaturalGroundCover")
 cover.ensure_coastal_lod()
 ck(cover.coastal_near.size()==3 and cover.coastal_far.size()==3,"exact combined Cover R3 tiers")
 var arrays:=basin.mesh.surface_get_arrays(0)
 var verts:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
 var tangents:PackedFloat32Array=arrays[Mesh.ARRAY_TANGENT]
 ck(tangents.size()==verts.size()*4,"original plane tangent per vertex retained")
 ck(arrays[Mesh.ARRAY_TEX_UV].size()==verts.size(),"original plane UV retained")
 # Record actual mesh contact evidence, not a visible-ground claim.
 var town:=world.get_node("Town0") as Node3D
 var contacts:Array=[]
 for n:MeshInstance3D in town.find_children("StreetLantern","MeshInstance3D",true,false):
  var b: AABB=n.global_transform*n.mesh.get_aabb()
  var xz:=Vector3(n.global_position.x,0,n.global_position.z)
  var surface_y:=Reach.cover_height(xz,true)-.045
  contacts.append({"name":str(n.name),"z":xz.z,"min_y":b.position.y,"visual_ground_y":surface_y,"gap_m":b.position.y-surface_y})
 ck(contacts.size()==8,"all 8 actual exact lamp meshes have a recorded contact sample")
 var rest_center:=Land.SITES[0]+Land.Sites.REST
 for n:MeshInstance3D in town.find_children("*","MeshInstance3D",true,false):
  if n.mesh is TorusMesh and Vector2(n.global_position.x,n.global_position.z).distance_to(Vector2(rest_center.x,rest_center.z))<.01:
   var b:AABB=n.global_transform*n.mesh.get_aabb()
   var surface_y:=Reach.cover_height(rest_center,true)-.045
   contacts.append({"name":"Rest ring","z":rest_center.z,"min_y":b.position.y,"visual_ground_y":surface_y,"gap_m":b.position.y-surface_y})
 ck(contacts.size()==9,"actual rest ring contact sampled")
 # At these flat contacts check the exact rendered mesh vertex height.
 for item in contacts:
  var z:float=item.z
  var samples:=0
  for v in verts:
   if absf(v.x-188.)<=10. and absf(v.z-z)<=1.01:
    samples+=1;ck(is_equal_approx(v.y,item.visual_ground_y),"actual flat visual ground y")
  ck(samples>0,"visual contact mesh row exists")
 # Drive the runtime crossing handler on this actual scene.
 var rt:=Runtime.new(g);g.trial=rt;rt.coast_root=world;rt.wants_realm=true
 rt.realm_build=3026;rt.apply_crossing_view()
 ck(basin.mesh==Reach.ground_mesh(false),"actual legacy-view update swapped terrain mesh")
 ck(basin.material_override==mat and world.get_meta("tidewatch_street_terrain"),"legacy switch preserves whole street shader and flag")
 check_towns(world,true)
 rt.realm_build=3256;rt.apply_crossing_view()
 ck(basin.mesh==Reach.ground_mesh(true) and basin.material_override==mat,"modern switch preserves street shader")
 # Real shore rebase, not hand-setting the material or world ownership.
 rt.zone_outpost=true;rt.verge_root=g.node(world,Sim.VERGE);rt.verge_root.name="Ashglass"
 rt.outpost_art=bundle;rt.frame={"players":{}}
 g.cam=Camera3D.new();parent.add_child(g.cam);g.cam.position=Vector3(0,8,18)
 var before:=town.position
 rt.change_shore(true)
 ck(rt.zone_wilds and world.position==-Sim.VERGE and town.position==before,"shore rebase retains local town coords")
 ck(basin.material_override==mat and basin.mesh==Reach.ground_mesh(true),"shore rebase retains mesh and street material")
 rt.change_shore(false)
 ck(rt.zone_outpost and world.position==Vector3.ZERO and town.position==before,"return from shore restores origin")
 ck(basin.material_override==mat and world.get_meta("tidewatch_street_terrain"),"return preserves whole street material")
 rt.free();g.trial=null
 parent.free();g.world=null
 # No manual metadata injection: missing, partial and bad dimensions all
 # construct actual fallback ground then the actual seven settlements.
 var fake_partial:="user://street-partial/"
 var fake_small:="user://street-small/"
 var partial:=alias_kit(fake_partial,"Roughness")
 var small:=alias_kit(fake_small,"Normal")
 ck(partial.size()==3 and ResourceLoader.exists(fake_partial+"Tidewatch-Street-R2-Albedo.png"),"partial test actually exposes shader + two textures")
 ck(small.size()==4 and ResourceLoader.exists(fake_small+"Tidewatch-Street-R2-Normal.png"),"small test actually exposes all maps")
 for path in ["user://street-absent/",fake_partial,fake_small]:
  ck(Reach.tidewatch_street_resources(path).is_empty(),"invalid/partial kit rejected "+path)
  var w:=Node3D.new();root.add_child(w);g.world=w
  Reach.ground(g,true,path)
  Reach.towns(g)
  ck(not w.get_meta("tidewatch_street_terrain",true),"new world flag false "+path)
  var fallback:=w.get_node("BasinGround").material_override as ShaderMaterial
  ck(fallback.shader.resource_path.ends_with("Tidewatch-Surface-R2.gdshader"),"fallback complete original R2 "+path)
  check_maps(fallback,false);check_towns(w,false)
  w.free()
 g.world=null;g.free()
 print("Contact bounds (headless, gaps are mesh vs sampled visual ground): ",JSON.stringify(contacts))
 print("Street runtime checks ",checks," failures ",failures)
 quit(0 if failures==0 else 1)
