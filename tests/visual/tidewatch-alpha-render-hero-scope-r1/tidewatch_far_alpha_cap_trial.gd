extends RefCounted
## QA-only material factory. Does not create a scene, change source resources,
## update pack entries, or attach to live renderer. Only candidate Far leaves.
const ShaderTrial=preload("res://tidewatch_far_alpha_cap_trial.gdshader")
const BaseTrial=preload("res://matched_canopy_stream_trial.gd")
const RAW_SHA="f6a9451c5f2357e0a65a25974a1b345357aa7244a1323ebecb9af2b00717760d"
const BYTES=5592404
const MAPS=["surface_albedo","surface_normal","surface_orm","surface_ao","normal_strength","wind_strength"]
static func sha(b:PackedByteArray)->String:
 var c:=HashingContext.new();c.start(HashingContext.HASH_SHA256);c.update(b);return c.finish().hex_encode()
static func create(kit:Dictionary,raw:PackedByteArray,cap:float)->Dictionary:
 if kit.size()!=6 or raw.size()!=BYTES or sha(raw)!=RAW_SHA or not is_finite(cap) or not (cap==7. or cap==7.5):return {}
 for variant in ["A","B"]:
  for tier in BaseTrial.TIERS:
   var key:String=variant+"_"+tier
   if not kit.has(key) or not kit[key] is ArrayMesh or kit[key].get_surface_count()!=2 or BaseTrial.mesh_tri(kit[key])!=BaseTrial.TRIANGLES[key]:return {}
   var orig=kit[key].surface_get_material(1)
   if not orig is ShaderMaterial or orig.shader!=BaseTrial.Foliage:return {}
   for prop in MAPS.slice(0,4):
    if not orig.get_shader_parameter(prop) is Texture2D:return {}
 # CPU bytes, mip offsets, and native ImageTexture resource; headless dummy
 # renderer does not prove hardware storage or render output.
 var img:=Image.create_from_data(1024,1024,true,Image.FORMAT_RGBA8,raw)
 if img.get_data()!=raw or img.get_mipmap_count()!=10:return {}
 var tail:=ImageTexture.create_from_image(img)
 if tail==null or tail.get_width()!=1024 or tail.get_height()!=1024:return {}
 var output:Dictionary={}
 var shared:ShaderMaterial
 for variant in ["A","B"]:
  for tier in BaseTrial.TIERS:
   var key:String=variant+"_"+tier
   var original:ArrayMesh=kit[key]
   if tier!="Far":
    output[key]=original;continue
   var dup:=original.duplicate() as ArrayMesh
   var src:=original.surface_get_material(1) as ShaderMaterial
   if shared==null:
    shared=ShaderMaterial.new();shared.shader=ShaderTrial
    for prop in MAPS:
     var v=src.get_shader_parameter(prop)
     if v!=null:shared.set_shader_parameter(prop,v)
    shared.set_shader_parameter("alpha_tail",tail)
    shared.set_shader_parameter("trial_alpha_enabled",true)
    shared.set_shader_parameter("trial_cap",cap)
   else:
    for prop in MAPS:
     if shared.get_shader_parameter(prop)!=src.get_shader_parameter(prop):return {}
   dup.surface_set_material(1,shared)
   output[key]=dup
 return {"kit":output,"alpha":tail,"cpu_image":img,"material":shared,"cap":cap}
