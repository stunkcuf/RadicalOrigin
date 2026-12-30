"""R11 exact stock presentation diagnostic. Reconstruct skinned positions from
actual loaded mesh arrays, bind matrices, and native post-modifier poses.
Blender BVH intersects actual source geometry, never mounts R1 in Godot.
"""
import sys,json,hashlib,zipfile,collections
from pathlib import Path
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
import bpy
base=Path(sys.argv[sys.argv.index('--')+1])
raw=base/'out/native-fit-meshes.json'; posefile=base/'out/native-fit-poses.json'
mesh=json.loads(raw.read_bytes()); poses=json.loads(posefile.read_bytes())
art=next((base/'art').glob('*.zip'))
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
assert sha(art)=='ca02cf74f44cc58335df7de5e1163797e3cb91077430e89870d90fa435765a63'
z=zipfile.ZipFile(art); assert z.testzip() is None
manifest=[l.split('  ',1) for l in z.read('SHA256SUMS').decode().splitlines() if l]
assert len(manifest)==95 and len(set(n for h,n in manifest))==95 and set(n for _,n in manifest)|{'SHA256SUMS'}==set(z.namelist())
for h,n in manifest: assert hashlib.sha256(z.read(n)).hexdigest()==h,n
assert hashlib.sha256(z.read('output/First-Earned-Relic-Presentation-R1-Editable-HOLD.blend')).hexdigest()=='35b8ca26d17eabfdb2ff7d53421dba806151fccd1d9a2c6cc3253bd8ec46dea3'
author=json.loads(z.read('qa/authoring.json'))
contacts=[p for p in author['contact_samples'] if p['item']==2] # shared pads; item3 checked separately
assert len(contacts)==24
assert not poses['failures'] and len(poses['rows'])==230
def mat(a):
 m=np.eye(4);m[:3,:3]=np.asarray(a[:3]).T;m[:3,3]=a[3];return m
def apply(m,v):return v@m[:3,:3].T+m[:3,3]
def prep(data):
 assert np.max(np.abs(mat(data['skeleton_from_mesh'])-np.eye(4)))<1e-5
 binds=np.asarray([mat(b['inverse_bind']) for b in data['binds']])
 ids=np.array([b['bone'] for b in data['binds']])
 surfaces=[]
 for s in data['surfaces']:
  vs=np.asarray(s['v']);faces=np.array(s['indices']).reshape(-1,3)
  n=s['influences']; bb=np.asarray(s['bone_bind_indices']).reshape(-1,n);ww=np.asarray(s['weights']).reshape(-1,n)
  assert np.max(np.abs(ww.sum(axis=1)-1))<.001
  assert bb.min()>=0 and bb.max()<len(binds)
  # Group influences by bone, precompute inverse-bind positions; avoids dense 4x4 each pose.
  groups=[]
  for i in range(len(binds)):
   ii,jj=np.nonzero((bb==i)&(ww>0))
   if len(ii):groups.append((ids[i],ii,apply(binds[i],vs[ii]),ww[ii,jj]))
  surfaces.append((len(vs),faces,groups))
 return surfaces
def evaluate(p,skel_from_chest,skin):
 # all original body/armor mesh-to-skeleton transforms are identity.
 frame=np.linalg.inv(skel_from_chest)
 mats=np.einsum('ij,bjk->bik',frame,p)
 verts=[];faces=[];off=0
 for n,ff,groups in skin:
  out=np.zeros((n,3))
  for b,ii,vec,w in groups:
   np.add.at(out,ii,apply(mats[b],vec)*w[:,None])
  verts.append(out);faces.append(ff+off);off+=len(out)
 return np.concatenate(verts),np.concatenate(faces)
def bvh(v,f):
 # Only triangles that can intersect the bounded front XY fit-ray volume.
 t=v[f];lo=t.min(axis=1);hi=t.max(axis=1)
 keep=(hi[:,0]>=-.19)&(lo[:,0]<=.21)&(hi[:,1]>=1.16)&(lo[:,1]<=1.50)
 f=f[keep];ids=np.unique(f);new=np.searchsorted(ids,f)
 return BVHTree.FromPolygons(v[ids].tolist(),new.tolist(),all_triangles=True)
def front(tree,x,y):
 p,n,i,d=tree.ray_cast(Vector((x,y,-1.0)),Vector((0,0,1)),2.0)
 return -p.z if p is not None else None # +depth is toward front
body=next(m for m in mesh['body'] if m['mesh']=='PAX_Body_R2')
models={'body':prep(body),**{a['name']:prep(a['geometry']) for a in mesh['armors']}}
# chest-aligned frame: skeleton_from_chest = bone pose * existing badge local transform
local=mat(mesh['badge_transform_local'])
p0=np.asarray([mat(x) for x in mesh['bone_global_rest']]);restframe=p0[mesh['chest_index']]@local
# Check Art exact independent stock body rest grid against this recovery (separate sources).
grid=json.loads(z.read('qa/source-chest-ray.json'))
v,f=evaluate(p0,restframe,models['body']);tree=bvh(v,f)
diff=[]
for r in grid['rows']:
 for x,orig in zip(grid['x'],r['front_y']):
  q=front(tree,x,r['height'])
  if q is not None and orig is not None:diff.append(abs(q-orig))
print('Rest ray crosscheck',len(diff),max(diff),np.median(diff),flush=True)
# Art source exact 24 contact points for both accessories, and rectangular 9x9 fit field.
# Contact rear values as authored control points, not exact final dense pad surfaces;
# final pad audit failed in Art, never claim contact acceptance.
cp=author['contact_samples']
gridxy=[(float(x),float(y)) for y in np.linspace(1.23,1.43,9) for x in np.linspace(-.08,.12,9)]
metrics=[];all_xy=[tuple(map(float,c['sample_xz'])) for c in cp]+gridxy
for k,r in enumerate([{'stage':'REST','frame':-1,'bone_global_pose':mesh['bone_global_rest'],'root_from_skeleton':mesh['root_from_skeleton']},*poses['rows']]):
 p=np.asarray([mat(x) for x in r['bone_global_pose']]);frame=p[mesh['chest_index']]@local
 if 'root_from_chest_frame' in r:
  expected=mat(r['root_from_chest_frame'])
  actual=mat(r['root_from_skeleton'])@frame
  assert np.max(np.abs(expected-actual))<1e-5
 result={}
 for name,skin in models.items():
  v,f=evaluate(p,frame,skin);t=bvh(v,f)
  depths=[front(t,*xy) for xy in all_xy]
  gaps=[None if d is None else float(c['rear_y']-d) for c,d in zip(cp,depths)]
  result[name]={'front_depths':depths,'authored_contact_gaps':gaps}
 metrics.append({'row':k-1,'stage':r['stage'],'frame':r['frame'],'surface':result})
 if k%40==0:print('pose',k,r['stage'],flush=True)
# Badge geometry in same native Chest frame, all actual ranks. Test complete original
# near/far Art GLB geometry vs existing rank ornaments, not a runtime mount.
def geometry(vertices,faces):
 return BVHTree.FromPolygons(vertices.tolist(),faces.tolist(),all_triangles=True)
def badgegeom(b):
 vv=[];ff=[];off=0
 for m in b['meshes']:
  trans=mat(m['badge_from_mesh'])
  for s in m['surfaces']:
   v=apply(trans,np.array(s['v']));f=np.array(s['indices']).reshape(-1,3)
   vv.append(v);ff.append(f+off);off+=len(v)
 return np.concatenate(vv),np.concatenate(ff)
def assetgeom(path):
 bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
 bpy.ops.import_scene.gltf(filepath=str(path))
 vv=[];ff=[];off=0
 for o in bpy.context.scene.objects:
  if o.type!='MESH':continue
  m=o.data;m.calc_loop_triangles();v=np.array([tuple(o.matrix_world@x.co) for x in m.vertices])
  v=v[:,[0,2,1]]*np.array([1.,1.,-1.])+np.array(author['mount_pivot_godot'])
  f=np.array([tuple(t.vertices) for t in m.loop_triangles]);vv.append(v);ff.append(f+off);off+=len(v)
 return np.concatenate(vv),np.concatenate(ff)
art_out=base/'out/art-refs';art_out.mkdir(exist_ok=True)
badges=[]
for b in mesh['badges']:
 if not b['meshes']:continue
 v,f=badgegeom(b);badges.append((b['rank'],v,f,geometry(v,f)))
coll=[]
for a in author['asset_records']:
 n='output/'+a['export_file'];path=art_out/a['export_file'];path.write_bytes(z.read(n))
 v,f=assetgeom(path);t=geometry(v,f)
 res=[]
 for rank,bv,bf,bt in badges:
  pairs=t.overlap(bt)
  res.append({'rank':rank,'triangle_pairs':len(pairs),'badge_bounds':[bv.min(axis=0).tolist(),bv.max(axis=0).tolist()]})
 coll.append({'asset':a['name'],'sha256':sha(path),'triangles':len(f),'bounds_chest_frame':[v.min(axis=0).tolist(),v.max(axis=0).tolist()],'existing_badges':res})
 print('badge',a['name'],[(r['rank'],r['triangle_pairs']) for r in res],flush=True)
report={'scope':'exact native stock mesh, bind matrices, native post-stock-modifier direct actor poses, source-only offline CPU geometry; no runtime R1 mount, no playback or authority acceptance','native_mesh_sha':sha(raw),'native_pose_sha':sha(posefile),'art_zip_sha':sha(art),'art_manifest_verified':len(manifest),'art_rest_grid_diff_pairs':len(diff),'art_rest_grid_diff_max':max(diff),'art_rest_grid_diff_median':float(np.median(diff)), 'authored_contacts':cp,'grid_xy':gridxy,'poses':metrics,'badge_intersections':coll}
(base/'out/fit-evaluation.json').write_text(json.dumps(report,separators=(',',':')))
print('Done',len(metrics),flush=True)
