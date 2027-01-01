"""Read-only diagnostic of retained Art proxy coordinates against exact stock shader equations.
No shader/scene modification, no render, no session, no network."""
import argparse,hashlib,json,math,zipfile,pathlib
if not __debug__: raise SystemExit('Assertions must be enabled for exact-pin checks')
parser=argparse.ArgumentParser(description=__doc__)
parser.add_argument('--archive',type=pathlib.Path,required=True)
parser.add_argument('--shader-dir',type=pathlib.Path,required=True)
parser.add_argument('--output',type=pathlib.Path,required=True)
args=parser.parse_args()
if args.output.exists(): raise SystemExit('Refuse to overwrite evidence')
zpath=args.archive
z=zipfile.ZipFile(zpath)
sha=lambda b: hashlib.sha256(b).hexdigest()
assert sha(pathlib.Path(zpath).read_bytes())=='aee012780ff3111dc2cfbf923aae41e321da5ea813aec58bab8767fb162a9802'
manifest={}
for line in z.read('MANIFEST.sha256').decode().splitlines():
 if not line.strip(): continue
 v,k=line.split(maxsplit=1);k=k.lstrip('*')
 assert k not in manifest and sha(z.read(k))==v
 manifest[k]=v
assert set(manifest)==set(z.namelist())-{'MANIFEST.sha256'} and z.testzip() is None
ctx=json.loads(z.read('qa/original-context.json'))
candidate=json.loads(z.read('qa/candidate-context.json'))
assert ctx==candidate
mat=json.loads(z.read('qa/original-material-light.json'))
assert mat==json.loads(z.read('qa/candidate-material-light.json'))
trace=json.loads(z.read('reference/R105-camera-native.json'))
assert sha(z.read('reference/R105-camera-native.json'))=='66cb56b0375f2613e0729be10d79052755c8399c5637241cff2abc25ce675a6e'
assert sha(z.read('reference/R123-native-contract.json'))=='11b0ed0ce15b536307c684a797af8daa627be92736699215b2024dc98983ba98'
shaders={k:sha((args.shader_dir/k).read_bytes()) for k in ['leaves.gdshader','uplands.gdshader','terrain_surface.gdshader']}
assert shaders=={'leaves.gdshader':'d90cddc7ee9b273f711364a8753bd8c18f15b792f3797a48af117e7b569da1fe','uplands.gdshader':'355308e8b993cc5f43b4bce8ee7b2ac91e57156ff46564329bd2ad2743192cf0','terrain_surface.gdshader':'386b9f053b517d998709462251160ced1c973a482442b75f2f1fc5eb7c3fe856'}
rows={k:v for k,v in ctx['rows'].items() if 'Windreach/Scatter' in k and any('leaves.gdshader' in m for m in v['material_names'])}
assert len(rows)==1675 and all(r['visibility']==[False,False] for r in rows.values())
def smooth(a,b,x):
 t=min(1,max(0,(x-a)/(b-a)))
 return t*t*(3-2*t)
def dot(a,b):return sum(x*y for x,y in zip(a,b))
def native(p):return [p[0],p[2],-p[1]]
def blender(p):return [p[0],-p[2],p[1]]
def sub(a,b):return [x-y for x,y in zip(a,b)]
# Verify archived camera transform and underlying mapping prior to numerical samples.
def xyz(mat,idx):return [row[idx] for row in mat[:3]]
all_stats=[]; notable=[]; selected={187,511,671,917,1079,1199}
for cam in trace['camera']:
 t=cam['tick']; name=f'R105 actual T{t:04}'
 assert cam['viewport']==[1024.0,576.0] and cam['fov']==64.0 and cam['projection']==0 and cam['keep_aspect']==1
 m=ctx['cams'][name]['matrix']
 for j,key in enumerate(['basis_x','basis_y','basis_z','eye']):
  assert math.dist(xyz(m,j),blender(cam[key]))<1e-5,(t,key)
 affected=[]
 for k,r in rows.items():
  center=native(xyz(r['matrix'],3))
  delta=sub(center,cam['eye'])
  c=[dot(delta,cam[key]) for key in ['basis_x','basis_y','basis_z']]
  q=math.hypot(c[0],c[1]); depth=-c[2]
  factor=max(smooth(2.9,4.1,q),smooth(8.,10.5,depth))
  if factor<0.999999:
   a={'object':k,'native_center_from_proxy':center,'view_center':c,'plane_radius':q,'view_depth':depth,'stock_vertex_scale':factor,'behind_camera':depth<=0}
   if depth>0:
    a['approx_projected_center_ndc']=[c[0]/(depth*math.tan(math.radians(cam['fov']/2))*1024/576),c[1]/(depth*math.tan(math.radians(cam['fov']/2)))]
   affected.append(a)
   if t in selected and depth>0: notable.append({'tick':t,**a})
 positive=[a for a in affected if not a['behind_camera']]
 all_stats.append({'tick':t,'affected_total':len(affected),'affected_in_front':len(positive),'zero_in_front':sum(a['stock_vertex_scale']<1e-8 for a in positive),'affected_rows_all_depths':affected,'affected_in_front_rows':positive if t in selected else []})
# Audit named proxy material graphs; stock geometry and shader not modified.
names=['leaves.gdshader','uplands.gdshader','terrain_surface.gdshader']
material_graphs={k:{'node_types':[n['type'] for n in v['tree']['nodes'].values()],'links':v['tree']['links']} for k,v in mat['materials'].items() if any(n in k for n in names)}
result={'scope':'Read-only historical source proxy transform/stock shader calculation; not actual current native instance transforms, shader execution, rendered pixels, occlusion, player input, physical test or candidate approval. In-front means center depth>0, not visible in frustum or occlusion. Local vertex factor calculated using exact GLSL equations in main camera, not shadow pass. 64 degree historical FOV and 1024x576 aspect only for approximate center projection. No model/material/geometry edits.','art_sha256':sha(pathlib.Path(zpath).read_bytes()),'verified_payloads':len(manifest),'source_shader_hashes_match_R123_actual_native':shaders,'proxy_scatter_rows':len(rows),'camera_count':len(all_stats),'selected_rows':notable,'per_camera':all_stats,'proxy_shader_graphs':material_graphs}
with args.output.open('x',encoding='utf-8') as out:out.write(json.dumps(result,indent=2)+'\n')
print('proxy scatter',len(rows),'cameras',len(all_stats))
print('frames with affected in front',sum(s['affected_in_front']>0 for s in all_stats),'zero center factors',sum(s['zero_in_front'] for s in all_stats))
for s in all_stats:
 if s['tick'] in selected:
  print(s['tick'],s['affected_in_front'],s['zero_in_front'])
  for a in s['affected_in_front_rows']:
   print(' ',a['object'],round(a['view_depth'],3),round(a['plane_radius'],3),round(a['stock_vertex_scale'],4),[round(v,3) for v in a.get('approx_projected_center_ndc',[])])
