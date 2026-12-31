"""Read-only numerical feasibility: sampled exact held source vs unchanged native rigid islands.
No model/key/animation bytes exported. All lengths are metres."""
import argparse, hashlib, json, struct
from pathlib import Path
import numpy as np
from scipy.spatial.transform import Rotation, Slerp
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
def sha(p): return hashlib.sha256(Path(p).read_bytes()).hexdigest()
class Glb:
 def __init__(self,path):
  b=Path(path).read_bytes()
  assert b[:4]==b'glTF'
  n=struct.unpack_from('<I',b,12)[0];self.j=json.loads(b[20:20+n]);self.buf=b[28+n:]
 def a(self,i):
  a=self.j['accessors'][i];v=self.j['bufferViews'][a['bufferView']]
  dt=np.dtype({5126:'<f4',5125:'<u4',5123:'<u2',5121:'u1'}[a['componentType']])
  k={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']]
  arr=np.ndarray((a['count'],k),dt,buffer=self.buf,offset=v.get('byteOffset',0)+a.get('byteOffset',0),strides=(v.get('byteStride',k*dt.itemsize),dt.itemsize)).copy()
  if a.get('normalized'):arr=arr.astype(float)/np.iinfo(dt).max
  return arr
def mat(n):
 m=np.eye(4)
 if 'matrix' in n:return np.array(n['matrix']).reshape(4,4).T
 m[:3,:3]=Rotation.from_quat(n.get('rotation',[0,0,0,1])).as_matrix()@np.diag(n.get('scale',[1,1,1]));m[:3,3]=n.get('translation',[0,0,0]);return m
def apply(m,p):return p@m[:3,:3].T+m[:3,3]
def fit(x,y):
 xc=x-x.mean(0);yc=y-y.mean(0);u,_,v=np.linalg.svd(xc.T@yc);d=np.eye(3);d[-1,-1]=np.linalg.det(u@v);r=u@d@v
 t=y.mean(0)-x.mean(0)@r
 err=np.linalg.norm(x@r+t-y,axis=1)
 return float(np.sqrt(np.mean(err**2))),float(err.max()),r,t
def main():
 ap=argparse.ArgumentParser();ap.add_argument('original');ap.add_argument('held');ap.add_argument('output');a=ap.parse_args()
 orig=Glb(a.original);held=Glb(a.held)
 assert sha(a.original)=='b0b1352ed2779c2aa6dbf51a0bdfaeed6e6d40c26deab69386834b73170630ee'
 assert sha(a.held)=='f2b47471fcbf45ee0ec5c9fc694139e5d828289c39393ef13070cae8ba143102'
 parts={}
 for i in range(1,8):
  n=orig.j['nodes'][i];h=held.j['nodes'][i];name=n['name'];p=[];q=[];js=[];ws=[];tri=[];offset=0
  for src,dst in zip(orig.j['meshes'][n['mesh']]['primitives'],held.j['meshes'][h['mesh']]['primitives'],strict=True):
   assert np.array_equal(orig.a(src['indices']),held.a(dst['indices']))
   a0=src['attributes'];a1=dst['attributes'];x=apply(mat(n),orig.a(a0['POSITION']));y=held.a(a1['POSITION'])
   assert len(x)==len(y)
   if 'TEXCOORD_0' in a0:assert np.array_equal(orig.a(a0['TEXCOORD_0']),held.a(a1['TEXCOORD_0']))
   p.append(x);q.append(y);js.append(held.a(a1['JOINTS_0']).astype(int));ws.append(held.a(a1['WEIGHTS_0']).astype(float));tri.append(orig.a(src['indices']).astype(int).reshape(-1,3)+offset);offset+=len(x)
  x=np.concatenate(p);y=np.concatenate(q);j=np.concatenate(js);w=np.concatenate(ws);assert np.max(np.abs(w.sum(1)-1))<1e-4
  residual=float(np.linalg.norm(x-y,axis=1).max());assert residual<2e-5,(name,residual)
  # Merge exact exported seam duplicates at 10 micrometre precision, across surfaces.
  _,inverse=np.unique(np.round(x/1e-5).astype(np.int64),axis=0,return_inverse=True)
  triangles=inverse[np.concatenate(tri).astype(int)];edges=np.concatenate([triangles[:,[0,1]],triangles[:,[1,2]],triangles[:,[2,0]]]);nn=int(inverse.max())+1
  num,labels=connected_components(coo_matrix((np.ones(len(edges)),(edges[:,0],edges[:,1])),shape=(nn,nn)).tocsr(),directed=False)
  labels=labels[inverse];islands=[np.where(labels==k)[0] for k in range(num)];parts[name]=(x,y,j,w,islands,residual)
 nodes=held.j['nodes'];skin=held.j['skins'][0];joints=skin['joints'];ib=held.a(skin['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1)
 parents={c:i for i,n in enumerate(nodes) for c in n.get('children',[])}
 report={'scope':'read-only source deformation feasibility; not mounted motion, not gameplay/video','original_sha256':sha(a.original),'held_sha256':sha(a.held),'clips':{}}
 # exact authored linear quaternion channels sampled at 60 Hz, plus original key times
 for clip in held.j['animations']:
  tracks={};times=[]
  for chan in clip['channels']:
   s=clip['samplers'][chan['sampler']];t=held.a(s['input']).ravel();v=held.a(s['output']);assert chan['target']['path']=='rotation' and s['interpolation']=='LINEAR'
   tracks[chan['target']['node']]=(t,Slerp(t,Rotation.from_quat(v)));times.extend(t.tolist())
  duration=max(times);ts=sorted(set(times+np.linspace(0,duration,int(np.ceil(duration*60))+1).tolist()));rpt={}
  for name,(x,y,j,w,islands,residual) in parts.items():
   rpt[name]={'vertices':len(x),'connected_islands':len(islands),'blended_vertices':int((np.sum(w>1e-5,axis=1)>1).sum()),'rest_max_m':residual,'rigid_part_max_rms_m':0.,'rigid_part_max_peak_m':0.,'best_island_max_rms_m':0.,'best_island_max_peak_m':0.,'worst_island_vertices':0}
  weapon_peak=0.;weapon_rms=0.
  for t in ts:
   global_m={}
   def world(i):
    if i in global_m:return global_m[i]
    m=mat(nodes[i])
    if i in tracks:
     tt,ss=tracks[i];m[:3,:3]=ss(np.clip(t,tt[0],tt[-1])).as_matrix()
    global_m[i]=(world(parents[i])@m if i in parents else m);return global_m[i]
   m=np.array([world(i) for i in joints])@ib
   poses={}
   transforms={}
   for name,(x,y,j,w,islands,_) in parts.items():
    h=np.c_[y,np.ones(len(y))]
    target=np.sum(np.einsum('vjik,vk->vji',m[j],h)[:,:,:3]*w[:,:,None],axis=1)
    poses[name]=target
    rms,peak,r,trans=fit(x,target);transforms[name]=(r,trans)
    row=rpt[name];row['rigid_part_max_rms_m']=max(row['rigid_part_max_rms_m'],rms);row['rigid_part_max_peak_m']=max(row['rigid_part_max_peak_m'],peak)
    for idx in islands:
     ir,ip,_,_=fit(x[idx],target[idx])
     if ir>row['best_island_max_rms_m']:row['best_island_max_rms_m']=ir;row['worst_island_vertices']=len(idx)
     row['best_island_max_peak_m']=max(row['best_island_max_peak_m'],ip)
   # Original fixed grip cannot move independently of ArmR. Even the best fit
   # of the full right arm drives the unmodified weapon by the same transform.
   r,tr=transforms['ArmR'];err=np.linalg.norm(parts['ClassWeapon'][0]@r+tr-poses['ClassWeapon'],axis=1)
   weapon_peak=max(weapon_peak,float(err.max()));weapon_rms=max(weapon_rms,float(np.sqrt(np.mean(err**2))))
  report['clips'][clip['name']]={'duration_s':duration,'samples':len(ts),'parts':rpt,'fixed_grip_best_arm_fit_max_peak_m':weapon_peak,'fixed_grip_best_arm_fit_max_rms_m':weapon_rms}
 Path(a.output).write_text(json.dumps(report,indent=2)+'\n')
if __name__=='__main__':main()
