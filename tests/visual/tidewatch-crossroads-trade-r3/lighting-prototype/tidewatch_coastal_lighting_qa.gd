extends SceneTree
const G=preload("res://game.gd")
const Vista=preload("res://realm_vista.gd")
const Outpost=preload("res://realm_outpost.gd")
var checks:=0
var failures:=0
func ck(ok:bool,msg:String)->void:
 checks+=1
 if not ok:
  failures+=1;push_error(msg)
func sample(scene:Node3D)->Dictionary:
 var env:Environment
 var sun:DirectionalLight3D
 var cameras:=0
 var lights:=0
 for child in scene.get_children():
  if child is WorldEnvironment:env=child.environment
  if child is DirectionalLight3D:sun=child
  if child is Light3D:lights+=1
  if child is Camera3D:cameras+=1
 ck(env!=null and sun!=null,"actual atmosphere nodes")
 var sky:=env.sky.sky_material as ProceduralSkyMaterial
 return {"fog":env.fog_density,"fog_color":str(env.fog_light_color),"fog_enabled":env.fog_enabled,"fog_mode":env.fog_mode,"ambient":env.ambient_light_energy,"ambient_color":str(env.ambient_light_color),"sky_color":str(sky.sky_top_color),"horizon":str(sky.sky_horizon_color),"ground_horizon":str(sky.ground_horizon_color),"sun":sun.light_energy,"sun_color":str(sun.light_color),"sun_rotation":str(sun.rotation_degrees),"shadow_enabled":sun.shadow_enabled,"shadow_mode":sun.directional_shadow_mode,"shadow_max":sun.directional_shadow_max_distance,"splits":[sun.directional_shadow_split_1,sun.directional_shadow_split_2,sun.directional_shadow_split_3],"blend":sun.directional_shadow_blend_splits,"lights":lights,"cameras":cameras,"descendants":scene.find_children("*","Node",true,false).size(),"colliders":scene.find_children("*","CollisionObject3D",true,false).size()}
func setup()->Node:
 var g:=G.new()
 var scene:=Node3D.new()
 root.add_child(scene)
 g.world=scene
 g.atmosphere(0)
 return g
func cleanup(g:Node)->void:
 g.world.free();g.world=null;g.free()
func get_profile(tidal:bool,option:bool)->Dictionary:
 var g:=setup()
 Vista.environment(g,tidal,option)
 var result:=sample(g.world)
 cleanup(g)
 return result
func _initialize():run.call_deferred()
func run():
 if not "--isolated-local-qa" in OS.get_cmdline_user_args():quit(2);return
 var old:=get_profile(false,false)
 var candidate:=get_profile(false,true)
 ck(get_profile(true,false)==get_profile(true,true),"tidal reservoir untouched")
 ck(get_profile(false,false)==old,"unchanged explicit baseline")
 ck(get_profile(false,true)==candidate,"deterministic profile recreation")
 for key in ["fog_mode","fog_enabled","shadow_enabled","shadow_mode","shadow_max","lights","cameras","descendants","colliders"]:
  ck(old[key]==candidate[key],"unchanged "+key)
 ck(is_equal_approx(old.fog,.004) and is_equal_approx(candidate.fog,.0027),"exact coastal fog")
 ck(is_equal_approx(old.ambient,.48) and is_equal_approx(candidate.ambient,.42),"exact ambient")
 ck(is_equal_approx(old.sun,.93) and is_equal_approx(candidate.sun,1.02),"exact sunlight")
 ck(candidate.splits[0]<candidate.splits[1] and candidate.splits[1]<candidate.splits[2] and candidate.splits[2]<1.,"ordered shadow splits")
 ck(candidate.blend and not old.blend,"candidate cascade blend diagnostic")
 ck(candidate.horizon==candidate.ground_horizon,"continuous horizon")
 var rows:Array=[]
 for metres in [5.,12.,25.,50.,85.,100.,155.,220.]:
  var before:=exp(-float(old.fog)*metres)
  var after:=exp(-float(candidate.fog)*metres)
  ck(after>=before and after<=1.,"bounded analytic transmittance")
  rows.append({"metres":metres,"before_proxy":before,"after_proxy":after})
 var actual:Array=[]
 for story in [false,true]:
  var g:=setup()
  var scene:Node3D=g.world
  var coast:Node3D=g.node(scene,Vector3.ZERO)
  coast.name="Windreach"
  g.world=coast
  Outpost.create(g,story,true)
  var observed:=sample(scene)
  for key in candidate.keys():
   if key in ["descendants","colliders"]:continue
   ck(observed[key]==candidate[key],"actual outpost "+str(story)+" "+key)
  ck(g.cam.fov==64. and g.cam.far==220.,"unchanged gameplay camera")
  actual.append({"story":story,"profile":observed})
  g.world=scene;cleanup(g)
 print(JSON.stringify({"status":"SOURCE_ONLY_NOT_RENDERED","checks":checks,"failures":failures,"baseline":old,"candidate":candidate,"analytic_distance_proxy":rows,"actual_outpost":actual}))
 quit(0 if failures==0 else 1)
