extends SceneTree
const Base=preload("res://matched_canopy_stream_trial.gd")
const Cap=preload("res://tidewatch_far_alpha_cap_trial.gd")
var count:=0
var fail:Array=[]
func ck(v:bool,label:String):
 count+=1
 if not v:fail.append(label)
func _initialize():
 if OS.get_cmdline_user_args().size()!=1:quit(2);return
 var root:=Base.new()
 var initial:=root.load_kit("res://Tidewatch-Matched-Coastal-Canopy-R2.glb")
 ck(initial.size()==6,"six native exact variants")
 if initial.size()!=6:quit(2);return
 var raw:=FileAccess.get_file_as_bytes("res://Tidewatch-Matched-Coastal-Canopy-MipTail-R3.rgba")
 var corrupted:=raw.duplicate();corrupted[150]^=1
 ck(Cap.create(initial,corrupted,7.).is_empty(),"reject wrong input hash")
 ck(Cap.create(initial,raw.slice(0,raw.size()-4),7.).is_empty(),"reject truncated raw")
 ck(Cap.create(initial,raw,INF).is_empty(),"nonfinite cap")
 ck(Cap.create(initial,raw,6.).is_empty(),"outside experimental caps")
 var missing:=initial.duplicate();missing.erase("A_Mid")
 ck(Cap.create(missing,raw,7.).is_empty(),"partial family")
 var raw_maps:Dictionary={}
 for key in initial:
  var m:ArrayMesh=initial[key]
  raw_maps[key]=m.surface_get_material(1)
 var stats=[]
 for c:float in [7.,7.5]:
  var out:=Cap.create(initial,raw,c)
  ck(out.size()>0,"create independent material "+str(c))
  if out.is_empty():continue
  var selected=0
  for key in initial:
   var before:ArrayMesh=initial[key];var after:ArrayMesh=out.kit[key]
   ck(before.surface_get_material(1)==raw_maps[key],"original shader identity "+key)
   ck(after.get_surface_count()==2 and after.surface_get_material(0)==before.surface_get_material(0),"bark unchanged "+key)
   for surface in [0,1]:
    ck(before.surface_get_arrays(surface)==after.surface_get_arrays(surface),"exact vertex/index/UV/normal arrays "+key+" "+str(surface))
   if not key.ends_with("_Far"):
    ck(before==after,"near and mid mesh identity "+key)
    continue
   selected+=1
   ck(before!=after,"own independent far resource "+key)
   var mat:=after.surface_get_material(1) as ShaderMaterial
   ck(mat==out.material and mat.shader==Cap.ShaderTrial,"both far meshes shared trial shader "+key)
   ck(mat.get_shader_parameter("trial_alpha_enabled")==true and is_equal_approx(mat.get_shader_parameter("trial_cap"),c),"cap explicit "+key)
   ck(mat.get_shader_parameter("alpha_tail")==out.alpha,"single exact tail texture "+key)
   for p in Cap.MAPS.slice(0,4):
    ck(mat.get_shader_parameter(p)==raw_maps[key].get_shader_parameter(p),"ordinary PBR parameter unchanged "+key+" "+p)
  ck(selected==2,"only far meshes changed")
  ck(out.cpu_image.get_data()==raw and out.cpu_image.get_mipmap_count()==10,"native CPU image exact")
  stats.append({"cap":c,"selected":selected,"new_alpha_bytes":raw.size(),"original_near_mid_meshes":4,"new_potential_shared_sampler":1})
 root.free()
 var report={"status":"ISOLATED headless native material resource preflight; no Godot spatial shader compile/draw, GPU, world or live mount claim","checks":count,"failed":fail,"profiles":stats}
 FileAccess.open(OS.get_cmdline_user_args()[0],FileAccess.WRITE).store_string(JSON.stringify(report,"\t"))
 print("Far material preflight ",count-fail.size(),"/",count)
 quit(0 if fail.is_empty() else 1)
