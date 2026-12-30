extends SceneTree
## Native Godot byte/coordinate validation for the R13 mask authoring handoff.
## Not graphics, gameplay, or release QA. Fail closed on any byte mismatch.
func _initialize():call_deferred("run")
func fail(message:String):printerr(message);quit(1)
func run():
 var dir=OS.get_environment("QA_SHOTS")
 var p=dir+"/connected-envelope.json"
 var manifest=JSON.parse_string(FileAccess.get_file_as_string(dir+"/authoring-masks.json"))
 if not manifest is Dictionary or FileAccess.get_sha256(p)!=manifest.connected_contract_sha256:fail("contract hash");return
 var data=JSON.parse_string(FileAccess.get_file_as_string(p))
 if not data is Dictionary:fail("contract JSON");return
 var family_path=dir+"/terrain_family_mask.png"
 var protected_path=dir+"/terrain_protected_mask.png"
 for path in [family_path,protected_path]:
  if FileAccess.get_sha256(path)!=manifest.masks[path.get_file()].sha256:fail("PNG hash "+path);return
 var family=Image.load_from_file(family_path)
 var guard=Image.load_from_file(protected_path)
 if family==null or guard==null or family.get_size()!=Vector2i(141,65) or guard.get_size()!=Vector2i(141,65) or family.get_format()!=Image.FORMAT_RGBA8 or guard.get_format()!=Image.FORMAT_RGBA8:fail("texture metadata");return
 var rows=data.geometry.mask_rows_z_increasing
 if rows.size()!=65:fail("grid rows");return
 var counts={}
 var mixed=0
 for z in range(65):
  if rows[z][0].length()!=141 or rows[z][1].length()!=141:fail("row width");return
  for x in range(141):
   var label:String=rows[z][0][x]
   var world_xz=Vector2(-32.+2*x,-32.+2*z)
   var uv=((world_xz-Vector2(-32,-32))/2.+Vector2(.5,.5))/Vector2(141,65)
   var px=Vector2i(floor(uv.x*141.),floor(uv.y*65.))
   if px!=Vector2i(x,z):fail("coordinate mapping");return
   var f=family.get_pixelv(px)
   var g=guard.get_pixelv(px)
   var channels=[roundi(f.r*255),roundi(f.g*255),roundi(f.b*255),roundi(f.a*255)]
   if channels[0]+channels[1]+channels[2]!=channels[3]:fail("partition");return
   if label=="0":
    if channels[3]!=0 or g!=Color(0,0,0,0):fail("outside mutation");return
   else:
    if channels[3]==0 or not is_equal_approx(g.r,1. if label=="P" else 0.) or not is_equal_approx(g.g,1. if label=="F" else 0.) or g.b!=1. or g.a!=1.:fail("inside/protected guard");return
    if int(channels[0]>0)+int(channels[1]>0)+int(channels[2]>0)>1:mixed+=1
   counts[label]=counts.get(label,0)+1
 if counts.size()!=manifest.connected_grid_counts.size() or mixed!=int(manifest.mixed_family_vertex_count):fail("semantic count keys or blend");return
 for k in counts:
  if int(counts[k])!=int(manifest.connected_grid_counts.get(k,-1)):fail("semantic count "+k);return
 print("R13 Godot native image data exact mapping, stock exclusion, RGB partition, path/field flags: ",JSON.stringify(counts),"; blended family joins ",mixed)
 quit(0)
