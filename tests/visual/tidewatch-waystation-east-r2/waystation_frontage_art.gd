extends RefCounted
## Original Waystation art skin only; original bodies/interaction authority untouched.
const PATH="res://assets/waystation_frontage_r2/Waystation-Frontage-R2-Kit.glb"
const SPECS={
 "CentralAvenue":{"tris":44,"min":Vector3(-2.000000,0.000000,-18.000000),"max":Vector3(2.000000,0.070000,18.000000),"materials":["Waystation R2 paving"] },
 "CrossPlaza":{"tris":44,"min":Vector3(-13.000000,0.002000,-2.500000),"max":Vector3(13.000000,0.082000,2.500000),"materials":["Waystation R2 paving"] },
 "ArrivalDeck":{"tris":44,"min":Vector3(-6.900000,0.005000,-2.700000),"max":Vector3(6.900000,0.105000,2.700000),"materials":["Waystation R2 paving"] },
 "ArrivalTile":{"tris":44,"min":Vector3(-1.240000,0.095000,-1.150000),"max":Vector3(1.240000,0.135000,1.150000),"materials":["Waystation R2 stone"] },
 "ShelterDeck":{"tris":44,"min":Vector3(-3.000000,0.000000,-2.000000),"max":Vector3(3.000000,0.120000,2.000000),"materials":["Waystation R2 paving"] },
 "StewardShelter":{"tris":4792,"min":Vector3(-3.200000,0.000000,-2.150000),"max":Vector3(3.200000,3.776000,2.150000),"materials":["Waystation R2 stone", "Waystation R2 bronze", "Waystation R2 dark alloy", "Waystation R2 steward", "Waystation R2 teal enamel", "Waystation R2 teal glass"] },
 "ForgeShelter":{"tris":4800,"min":Vector3(-3.200000,0.000000,-2.150000),"max":Vector3(3.200000,3.776000,2.150000),"materials":["Waystation R2 stone", "Waystation R2 bronze", "Waystation R2 dark alloy", "Waystation R2 forge", "Waystation R2 teal enamel", "Waystation R2 teal glass"] },
 "ConduitForge":{"tris":3176,"min":Vector3(-1.050000,0.000000,-0.650000),"max":Vector3(1.050000,1.720000,0.650000),"materials":["Waystation R2 stone", "Waystation R2 dark alloy", "Waystation R2 bronze", "Waystation R2 recess", "Waystation R2 teal enamel", "Waystation R2 teal glass"] },
 "RelicRack":{"tris":1008,"min":Vector3(-1.565000,0.000000,-0.415000),"max":Vector3(1.565000,1.170000,0.415000),"materials":["Waystation R2 dark alloy", "Waystation R2 bronze", "Waystation R2 stone"] },
 "SurveyLamp":{"tris":936,"min":Vector3(-0.400000,0.000000,-0.400000),"max":Vector3(0.400000,2.770000,0.400000),"materials":["Waystation R2 stone", "Waystation R2 bronze", "Waystation R2 dark alloy", "Waystation R2 teal glass"] },
}
static var _cache:Dictionary={}
static func meshes(path:String=PATH)->Dictionary:
 if path==PATH and not _cache.is_empty():return _cache
 if not ResourceLoader.exists(path,"PackedScene"):return {}
 var packed:=load(path) as PackedScene
 if packed==null:return {}
 var root:=packed.instantiate() as Node3D
 if root==null:return {}
 var out:Dictionary={}
 for node:MeshInstance3D in root.find_children("*","MeshInstance3D",true,false):
  var key:=String(node.name)
  if not SPECS.has(key) or out.has(key) or node.mesh==null or node.get_parent()!=root or not node.transform.is_equal_approx(Transform3D.IDENTITY):
   root.free();return {}
  var spec:Dictionary=SPECS[key]
  var bounds:AABB=node.mesh.get_aabb()
  # Allow < 0.2mm glTF import compression, never expand gameplay envelope.
  if bounds.position.distance_to(spec.min)>.0002 or bounds.end.distance_to(spec.max)>.0002 or node.mesh.get_surface_count()!=spec.materials.size():
   root.free();return {}
  var names:Array=[]
  var tri:=0
  for i in node.mesh.get_surface_count():
   var a:=node.mesh.surface_get_arrays(i)
   var mat:=node.mesh.surface_get_material(i) as StandardMaterial3D
   if mat==null or mat.resource_name not in spec.materials or mat.resource_name in names:
    root.free();return {}
   names.append(mat.resource_name)
   var idx:Variant=a[Mesh.ARRAY_INDEX]
   if idx==null or idx.size()==0 or idx.size()%3!=0:
    root.free();return {}
   tri+=int(idx.size()/3)
   if mat.resource_name in ["Waystation R2 stone","Waystation R2 paving","Waystation R2 bronze","Waystation R2 steward","Waystation R2 forge"]:
    var dim:=2048 if mat.resource_name.ends_with("paving") else (1024 if mat.resource_name.ends_with("stone") else 512)
    for t:Texture2D in [mat.albedo_texture,mat.normal_texture,mat.roughness_texture]:
     if t==null or t.get_width()!=dim or t.get_height()!=dim:
      root.free();return {}
  if tri!=int(spec.tris):
   root.free();return {}
  out[key]=node.mesh
 root.free()
 if out.size()!=SPECS.size():return {}
 if path==PATH:_cache=out
 return out
static func mount(parent:Node3D,kind:String,kit:Dictionary,at:=Vector3.ZERO)->MeshInstance3D:
 if not kit.has(kind):return null
 var n:=MeshInstance3D.new()
 n.name=kind
 n.set_meta("waystation_asset",kind)
 n.mesh=kit[kind]
 parent.add_child(n,true)
 n.position=at
 return n
