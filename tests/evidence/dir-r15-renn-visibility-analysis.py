"""R15 diagnostic only: original Renn stock surface samples against actual camera
brackets and exact stock/R14 roof triangles. No collision or camera edit."""
from pathlib import Path
import hashlib,json,struct,math,collections,numpy as np
ROOT=Path(__file__).resolve().parents[2]
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def read(p):return json.loads(p.read_text())
def glb(p):
 b=p.read_bytes();assert b[:4]==b'glTF';n,t=struct.unpack_from('<II',b,12);assert t==0x4E4F534A
 d=json.loads(b[20:20+n]);bn,bt=struct.unpack_from('<II',b,20+n);assert bt==0x004E4942
 buf=b[28+n:28+n+bn]
 def access(i):
  a=d['accessors'][i];v=d['bufferViews'][a['bufferView']];dt={5126:'<f4',5125:'<u4',5123:'<u2',5121:'u1'}[a['componentType']];nc={'SCALAR':1,'VEC3':3}[a['type']];assert v.get('byteStride',np.dtype(dt).itemsize*nc)==np.dtype(dt).itemsize*nc
  return np.frombuffer(buf,dtype=dt,count=a['count']*nc,offset=v.get('byteOffset',0)+a.get('byteOffset',0)).reshape(-1,nc)
 out={}
 for node in d['nodes']:
  if 'mesh' not in node:continue
  tri=[]
  for q in d['meshes'][node['mesh']]['primitives']:
   assert q.get('mode',4)==4;vv=access(q['attributes']['POSITION']).astype(float);idx=access(q['indices']).ravel();tri.append(vv[idx].reshape(-1,3,3))
  out[node['name']]=(node,np.concatenate(tri))
 return out
art=ROOT/'renn/input/Exact-Artificer-Renn-Stock-Visible.glb';ctx=ROOT/'renn/input/Exact-Renn-Stock-Forge-Shelter-Context.glb';txp=ROOT/'renn/qa/native-context.json';before=ROOT/'recovery76/hardscape/paired-before/report.json';after=ROOT/'recovery76/hardscape/paired-after/report.json';craft=ROOT/'renn/input/actual-renn-craft-geometry.json';anchor=np.array(read(craft)['actor_root'])
assert read(craft)['actor_yaw']==0.0
actor=glb(art);scene=glb(ctx);xforms={x['name']:np.array(x['transform']) for x in read(txp)}
base={n:tri@xforms[n][:3]+xforms[n][3]+anchor for n,(_,tri) in scene.items()}
r0=read(before);r1=read(after)
assert len(base)==42
assert r0['hardscape']['camera_trace']==r1['hardscape']['camera_trace']
r14=base.copy()
for n,i in [('Shelter_4',5),('Shelter_5',6)]:
 a=r1['hardscape']['shape_rows'][i]['after'];old=r0['hardscape']['shape_rows'][i]['after'];assert np.max(abs(xforms[n][3]+anchor-old['p']))<1.e-5
 r14[n]=np.array(a['faces'])+np.array(a['p'])
# Equal-area systematic stock surface triangle centroids for four body areas.
# Do not model self-occlusion, animation or other environment; counts diagnostic only.
points={}
for n in ['Head','Torso','ArmL','ArmR']:
 node,f=actor[n];assert 'rotation' not in node and 'scale' not in node and 'matrix' not in node
 f=f+np.array(node.get('translation',[0,0,0]))+anchor
 areas=np.linalg.norm(np.cross(f[:,1]-f[:,0],f[:,2]-f[:,0]),axis=1)*.5;cum=areas.cumsum()
 idx=np.searchsorted(cum,(np.arange(32)+.5)/32*cum[-1]);points[n]=f[idx].mean(axis=1)
def env_pack(dic):
 f=np.concatenate(list(dic.values()));tags=np.concatenate([np.full(len(v),k,dtype=object) for k,v in dic.items()]);return f,tags
pak={'stock':env_pack(base),'r14_roofs':env_pack(r14)}
def ray(p,q,packed):
 f,tags=packed;lo=np.minimum(p,q);hi=np.maximum(p,q);mask=((f.max(axis=1)>=lo)&(f.min(axis=1)<=hi)).all(axis=1);f=f[mask];tags=tags[mask]
 if not len(f):return None
 d=q-p;a=f[:,0];e=f[:,1]-a;g=f[:,2]-a;h=np.cross(d,g);dot=lambda a,b:(a*b).sum(axis=-1);det=dot(e,h)
 v=abs(det)>1e-12;inv=np.divide(1.,det,out=np.zeros_like(det),where=v);s=p-a;u=inv*dot(s,h);rr=np.cross(s,e);w=inv*dot(d,rr);t=inv*dot(g,rr)
 v&=(u>=-1e-9)&(w>=-1e-9)&(u+w<=1+1e-9)&(t>1e-7)&(t<1-1e-7)
 if not v.any():return None
 ii=np.argmin(np.where(v,t,np.inf));return str(tags[ii])
# Focus stays exact; move eye on its actual boom ray only as a diagnostic,
# not a validated safe camera pose. Compare at actual 1024x576 FOV64.
rows=[]
for row in r0['hardscape']['camera_trace']:
 if not 112<=row['tick']<=178:continue
 focus=np.array(row['focus']);eye0=np.array(row['eye'])
 for zoom in [1.,.85,.70,.55]:
  eye=focus+(eye0-focus)*zoom;fw=(focus-eye)/np.linalg.norm(focus-eye);rt=np.cross(fw,[0,1,0]);rt/=np.linalg.norm(rt);up=np.cross(rt,fw);t=math.tan(math.radians(row['camera_fov'])/2)
  for geom,pac in pak.items():
   v={}
   for label,samples in points.items():
    seen=blocked=outside=0;hits=collections.Counter()
    for p in samples:
     q=p-eye;depth=q@fw
     if depth<=0 or abs(q@up)>depth*t or abs(q@rt)>depth*t*(1024/576):outside+=1;continue
     hit=ray(eye,p,pac)
     if hit:blocked+=1;hits[hit]+=1
     else:seen+=1
    v[label]={'in_view_env_clear':seen,'in_view_env_blocked':blocked,'outside_frustum':outside,'first_intersection':dict(hits)}
   rows.append({'tick':row['tick'],'eye_fraction':zoom,'geom':geom,'boom_m':float(np.linalg.norm(eye-focus)),'body':v})
result={'scope':'exact original stock rest surfaces + 42 context meshes; 2 exact R14 roof mesh replacements; actual matched source route, hypothetical shorter boom only. No actual candidate render, animation, self/player occlusion, terrain/blocker clearance, or GPU acceptance. Not a safe authoring envelope.', 'source_hashes':{p.name:sha(p) for p in [art,ctx,txp,before,after,craft]},'sample_per_body':32,'actual_viewport':[1024,576],'rows':rows}
(ROOT/'r77/cut/renn_visibility.json').write_text(json.dumps(result,indent=2)+'\n')
for tick in [140,144,148,152,156,160]:
 for r in rows:
  if r['tick']==tick and r['geom']=='r14_roofs':
   print(tick,r['eye_fraction'],{k:(v['in_view_env_clear'],v['in_view_env_blocked'],v['outside_frustum'],v['first_intersection']) for k,v in r['body'].items()})
