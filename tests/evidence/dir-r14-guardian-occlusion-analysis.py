import json, pathlib, numpy as np, math, hashlib
P=pathlib.Path('.')
def read(p):return json.loads(p.read_text())
def dot(a,b):return (a*b).sum(axis=-1)
def ray_hits(p,q,faces):
 d=q-p
 lo=np.minimum(p,q);hi=np.maximum(p,q)
 mask=((faces.max(axis=1)>=lo)&(faces.min(axis=1)<=hi)).all(axis=1)
 faces=faces[mask]
 if not len(faces):return None
 a=faces[:,0];e=faces[:,1]-a;f=faces[:,2]-a;h=np.cross(d,f);det=dot(e,h)
 valid=abs(det)>1e-12;inv=np.divide(1.,det,out=np.zeros_like(det),where=valid)
 s=p-a;u=inv*dot(s,h);r=np.cross(s,e);v=inv*dot(d,r);t=inv*dot(f,r)
 valid&=(u>=-1e-9)&(v>=-1e-9)&(u+v<=1+1e-9)&(t>1e-7)&(t<1-1e-7)
 if not valid.any():return None
 return float(t[valid].min())
tri=np.array([[[0.,0,0],[1,0,0],[0,1,0]]])
assert abs(ray_hits(np.array([.2,.2,1]),np.array([.2,.2,-1]),tri)-.5)<1e-9
assert ray_hits(np.array([2.,2,1]),np.array([2.,2,-1]),tri)==None
contract=read(P/'guardian-pose-contract.json');contacts=read(P/'contact-rows.json');s=read(P/'contact-summary.json')
for case in ('continuation','stop','interrupt'):
 orig=read(P/f'trace/report-{case}.json')
 assert orig==read(P/f'camresult/{case}/report-{case}.json')
 previous=read(P/f'result/{case}/guardian-{case}.json');g=read(P/f'camresult/{case}/guardian-{case}.json')
 assert previous['geometry']==g['geometry']
 for a,b in zip(previous['rows'],g['rows']):
  assert a=={k:v for k,v in b.items() if k not in ('camera','camera_fov','viewport')}
 contract[case]['samples']=g['rows']
 orig_rows={(r['tick'],r['sub'],r['id']):r for r in orig['rows']}
 geos={k:np.array(v['faces'],dtype=np.float64).reshape(-1,3,3) for k,v in g['geometry'].items()}
 frames={(r['tick'],r['sub']):r for r in g['rows']}
 by_key={}
 for key,rows in contacts.items():
  if case not in key.lower():continue
  for row in rows:
   if row['serial']==1 and row['skill']==1 and row['elapsed']<.59:by_key.setdefault((row['tick'],row['sub']),[]).append((key,row))
 for ts,targets in by_key.items():
  fr=frames[ts];cam=np.array(fr['camera']);p=cam[3];world={}
  for k,t in fr['parts'].items():
   tx=np.array(t);world[k]=geos[k]@tx[:3]+tx[3]
  for name,row in targets:
   actor=1 if 'Local' in name else 2
   old=orig_rows[(*ts,actor)];a=np.array(row['blade_start']);b=np.array(row['blade_tip'])
   points={'blade_start':a,'blade_mid':(a+b)*.5,'blade_tip':b}
   for bone in ('Chest','Hand.R'):
    points['stock_'+bone]=np.array(old['evaluated_stock_modifier_joint_proxies'][bone]['world'])
   oc={}
   for label,q in points.items():
    v=(q-p)@np.linalg.inv(cam[:3]);z=-v[2];tangent=math.tan(math.radians(fr['camera_fov'])/2);aspect=fr['viewport'][0]/fr['viewport'][1]
    in_view=z>0 and abs(v[1])<=z*tangent and abs(v[0])<=z*tangent*aspect
    h=[]
    for k,tri in world.items():
     value=ray_hits(p,q,tri)
     if value is not None:h.append((value,k))
    hit=min(h) if h else None
    oc[label]={'in_frustum':bool(in_view),'guardian_before_point':hit is not None,'nearest_part':hit[1] if hit else None,'fraction':hit[0] if hit else None}
   row['camera_ray_guardian_only']=oc
 for name,rows in contacts.items():
  if case not in name.lower():continue
  active=[r for r in rows if 'camera_ray_guardian_only' in r]
  a_stats={label:{'guardian_occluded':sum(r['camera_ray_guardian_only'][label]['guardian_before_point'] for r in active),'outside_frustum':sum(not r['camera_ray_guardian_only'][label]['in_frustum'] for r in active)} for label in active[0]['camera_ray_guardian_only']}
  ss=next(x for x in s['cases'] if x['name']==name); ss['actual_local_camera_target_only_ray_counts']=a_stats
  ss['camera_fov']=frames[(26,0)]['camera_fov'];ss['viewport']=frames[(26,0)]['viewport'];print(name,a_stats,flush=True)
(P/'guardian-pose-contract.json').write_text(json.dumps(contract,separators=(',',':'))+'\n')
(P/'contact-rows.json').write_text(json.dumps(contacts,separators=(',',':'))+'\n')
(P/'contact-summary.json').write_text(json.dumps(s,indent=2)+'\n')
