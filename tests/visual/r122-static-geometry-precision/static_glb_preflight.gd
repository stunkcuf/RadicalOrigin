extends SceneTree
## Internal authoring preflight only. Never mount the generated scene or use this as release approval.
## Usage: godot --headless --path <clean project> --script static_glb_preflight.gd -- <local glb> <independent sha256> <new report JSON>
## Deliberately restricted: exact pinned, self-contained, static, untextured single-surface meshes.
func _initialize(): call_deferred("run")
func fail(reason:String): printerr("REJECT: ",reason);quit(2)
func v(p:Vector3): return [p.x,p.y,p.z]
func uv(p:Vector2): return [p.x,p.y]
func collect(node:Node,rows:Array)->bool:
 if node is MeshInstance3D:
  if node.mesh==null or node.mesh.get_surface_count()!=1 or node.mesh.surface_get_primitive_type(0)!=Mesh.PRIMITIVE_TRIANGLES:return false
  var fmt=node.mesh.surface_get_format(0)
  if fmt&Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES:return false
  var a=node.mesh.surface_get_arrays(0)
  if a[Mesh.ARRAY_VERTEX]==null or a[Mesh.ARRAY_INDEX]==null or a[Mesh.ARRAY_NORMAL]==null or a[Mesh.ARRAY_TEX_UV]==null:return false
  for p in a[Mesh.ARRAY_VERTEX]:
   if not p.is_finite():return false
  for p in a[Mesh.ARRAY_NORMAL]:
   if not p.is_finite():return false
  for p in a[Mesh.ARRAY_TEX_UV]:
   if not p.is_finite():return false
  if a[Mesh.ARRAY_INDEX].size()%3!=0:return false
  for i in a[Mesh.ARRAY_INDEX]:
   if i<0 or i>=a[Mesh.ARRAY_VERTEX].size():return false
  rows.append({"name":str(node.name),"origin":v(node.position),"basis":[v(node.basis.x),v(node.basis.y),v(node.basis.z)],"surface_count":1,"format":fmt,"compressed":false,"positions":Array(a[Mesh.ARRAY_VERTEX]).map(v),"normals":Array(a[Mesh.ARRAY_NORMAL]).map(v),"uv":Array(a[Mesh.ARRAY_TEX_UV]).map(uv),"indices":Array(a[Mesh.ARRAY_INDEX]),"triangles":int(a[Mesh.ARRAY_INDEX].size()/3)})
 for child in node.get_children():
  if not collect(child,rows):return false
 return true
func run():
 var args=OS.get_cmdline_user_args()
 if args.size()!=3:fail("exact 3 arguments required");return
 if not args[0].is_absolute_path() or not args[2].is_absolute_path() or FileAccess.file_exists(args[2]):fail("absolute paths and a new output required");return
 var pin=args[1]
 var re=RegEx.create_from_string("^[0-9a-f]{64}$")
 if re.search(pin)==null:fail("invalid independent pin");return
 var bytes=FileAccess.get_file_as_bytes(args[0])
 if bytes.size()<28 or bytes.size()>64*1024*1024:fail("missing/truncated or exceeds preflight budget");return
 var h=HashingContext.new();h.start(HashingContext.HASH_SHA256);h.update(bytes)
 if h.finish().hex_encode()!=pin:fail("SHA mismatch");return
 # Require exactly GLB v2 JSON and BIN, no alternate chunks or external resource graph.
 if bytes.decode_u32(0)!=0x46546c67 or bytes.decode_u32(4)!=2 or bytes.decode_u32(8)!=bytes.size():fail("invalid GLB header");return
 var jlen=bytes.decode_u32(12);var jend=20+jlen
 if jlen<=0 or jlen%4!=0 or jend+8>bytes.size() or bytes.decode_u32(16)!=0x4e4f534a:fail("invalid JSON chunk");return
 var blen=bytes.decode_u32(jend)
 if blen%4!=0 or bytes.decode_u32(jend+4)!=0x004e4942 or jend+8+blen!=bytes.size():fail("invalid BIN chunk");return
 var parser=JSON.new()
 if parser.parse(bytes.slice(20,jend).get_string_from_utf8())!=OK or not parser.data is Dictionary:fail("invalid source JSON");return
 var j:Dictionary=parser.data
 for key in ["images","textures","skins","animations","cameras","extensions","extensionsUsed","extensionsRequired"]:
  if j.has(key) and not j[key].is_empty():fail("unsupported resource graph: "+key);return
 if not j.has("buffers") or j.buffers.size()!=1 or j.buffers[0].has("uri") or int(j.buffers[0].get("byteLength",-1))<0 or int(j.buffers[0].byteLength)>blen:fail("buffer graph not self-contained");return
 if j.get("meshes",[]).is_empty() or j.meshes.size()>1024:fail("mesh count");return
 for m in j.meshes:
  if m.has("weights") or m.has("extensions") or m.primitives.size()!=1:fail("mesh not a single static primitive");return
  var p=m.primitives[0]
  if p.get("mode",4)!=4 or p.has("targets") or p.has("extensions") or not p.has("indices"):fail("unsupported primitive");return
  if not p.has("attributes") or p.attributes.keys().size()!=3 or not p.attributes.has("POSITION") or not p.attributes.has("NORMAL") or not p.attributes.has("TEXCOORD_0"):fail("unsupported attributes");return
 # Source authoring policy additionally forbids unexpected node/scene content.
 # Match exact native slots against per-asset independent manifest outside this extractor.
 for n in j.get("nodes",[]):
  for key in ["skin","camera","weights","extensions"]:
   if n.has(key):fail("unsupported node: "+key);return
 var state=GLTFState.new()
 var doc=GLTFDocument.new()
 if doc.append_from_buffer(bytes,"",state,GLTFDocument.IMPORT_FLAG_FORCE_DISABLE_MESH_COMPRESSION)!=OK:fail("exact native import");return
 var scene=doc.generate_scene(state)
 if scene==null:fail("null generated scene");return
 var rows=[]
 if not collect(scene,rows) or rows.size()!=j.meshes.size():
  scene.free();fail("mesh surface, data or identity count");return
 var seen={}
 for r in rows:
  if seen.has(r.name):scene.free();fail("ambiguous slot name");return
  seen[r.name]=true
 # Deliberate: no add_child, scene mount, runtime material assignment or resource save.
 scene.free()
 var out=FileAccess.open(args[2],FileAccess.WRITE)
 if out==null:fail("write failure");return
 out.store_string(JSON.stringify({"status":"geometry extracted; candidate verification and authorization still required","engine":Engine.get_version_info(),"glb_sha256":pin,"flags":GLTFDocument.IMPORT_FLAG_FORCE_DISABLE_MESH_COMPRESSION,"rows":rows}))
 out.close();print("PRECHECK EXTRACTED ",rows.size()," uncompressed static slots; NOT ACCEPTED FOR MOUNT");quit()
