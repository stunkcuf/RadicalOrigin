import json,numpy as np
from pathlib import Path
from scipy.spatial.transform import Rotation as R
from collections import Counter
D=Path(__file__).resolve().parent
AD=D/'art/source'
g=json.load(open(AD/'qa/native-geometry.json')); info=g['stock_start']; names=list(info); par={n:info[n]['parent'] for n in names}
raw=(AD/'qa/geometry.bin').read_bytes()
verts={n:np.concatenate([np.frombuffer(raw,dtype='<f4',offset=r['vertex_offset'],count=r['vertices']*3).reshape(-1,3) for r in info[n]['surfaces']]).astype(float) for n in names}
keys=json.load(open(AD/'output/Shorebound-Shade-Rake-R1-Keys.json'))['frames']
def fk(pose):
 cache={}
 def get(n):
  if n in cache:return cache[n]
  r,p=R.from_quat(pose[n]['q']),np.array(pose[n]['p'])
  if par[n]:
   a,b=get(par[n]);r,p=a*r,b+a.apply(p)
  cache[n]=(r,p);return r,p
 for n in names:get(n)
 return cache
def interp(a,b,u):
 return {n:{'p':np.array(a[n]['p'])*(1-u)+np.array(b[n]['p'])*u,'q':(R.from_quat(a[n]['q'])*R.from_rotvec((R.from_quat(a[n]['q']).inv()*R.from_quat(b[n]['q'])).as_rotvec()*u)).as_quat(),'s':b[n]['s']} for n in names}
def desired(t):
 for a,b in zip(keys,keys[1:]):
  if b['t']>=t:
   return interp(a['pose'],b['pose'],max(0,min(1,(t-a['t'])/(b['t']-a['t']))))
 return keys[-1]['pose']
def rotation_delta(a,b):return np.rad2deg((R.from_quat(a).inv()*R.from_quat(b)).magnitude())
def point_geom(pose,body):
 f=fk(pose);r=R.from_quat(body['q']);p=np.array(body['p'])
 res={n:r.apply(rr.apply(verts[n])+pp)+p for n,(rr,pp) in f.items()}
 return res,f
def mid_body(a,b):
 p=np.array(a['p'])*.5+np.array(b['p'])*.5
 q=(R.from_quat(a['q'])*R.from_rotvec((R.from_quat(a['q']).inv()*R.from_quat(b['q'])).as_rotvec()*.5)).as_quat()
 return {'p':p,'q':q,'s':b['s']}
def measure(pose,body,root,ground):
 geo,f=point_geom(pose,body)
 p=np.array(root['p'])
 return {'sole_l':float(geo['Foot_L'][:,1].min()-ground),'sole_r':float(geo['Foot_R'][:,1].min()-ground),'min_y':float(min(v[:,1].min() for v in geo.values())-ground),'radius':float(max(np.linalg.norm(v[:,[0,2]]-p[[0,2]],axis=1).max() for v in geo.values())),'feet':{n:(R.from_quat(body['q']).apply(f[n][1])+body['p']).tolist() for n in ['Foot_L','Foot_R']},'hands':{n:(R.from_quat(body['q']).apply(f[n][1])+body['p']).tolist() for n in ['Hand_L','Hand_R']}}
def run(path):
 obj=json.load(open(path)); rows=obj['frames']
 results=[]; prev=None
 max_rot=0;pos_err=0
 for r in rows:
  dr=r['driver']; pose=r['pose']; m=measure(pose,r['body'],r['foe'],r['support']); m.update({k:r[k] for k in ('i','sub','seq','mode','separation')});m['state']=dr['status'];m['phase']=dr['phase'];m['rendered_phase']=dr.get('rendered_phase',dr['phase']);m['active']=dr['active'];m['landmark']=r['cast'] or r['release'].get('kind','')
  if r['stock']:
   sm=measure(r['stock'],r['body'],r['foe'],r['support']);m['stock_sole_l']=sm['sole_l'];m['stock_sole_r']=sm['sole_r'];m['stock_radius']=sm['radius']
  if dr['status']=='rake-supported':
   ex=desired(dr.get('rendered_phase',dr['phase']))
   rot=max(rotation_delta(ex[n]['q'],pose[n]['q']) for n in names)
   pos=max(np.linalg.norm(np.array(ex[n]['p'])-pose[n]['p']) for n in names)
   max_rot=max(max_rot,rot);pos_err=max(pos_err,pos)
   m['exact_rotation_error_deg']=rot;m['exact_pos_error_m']=float(pos)
  if prev is not None:
   pm=measure(interp(prev['pose'],pose,.5),mid_body(prev['body'],r['body']),mid_body(prev['foe'],r['foe']),(prev['support']+r['support'])/2)
   m['midpoint_min_y']=pm['min_y'];m['midpoint_radius']=pm['radius'];m['midpoint_sole_l']=pm['sole_l'];m['midpoint_sole_r']=pm['sole_r']
   m['foot_step_max']=max(np.linalg.norm(np.array(m['feet'][n])-results[-1]['feet'][n]) for n in ['Foot_L','Foot_R'])
   m['hand_step_max']=max(np.linalg.norm(np.array(m['hands'][n])-results[-1]['hands'][n]) for n in ['Hand_L','Hand_R'])
  prev=r
  results.append(m)
 def stat(state):
  fs=[x for x in results if x['state']==state]
  if not fs:return {}
  return {'samples':len(fs),'sole_min_m':min(min(x['sole_l'],x['sole_r']) for x in fs),'sole_max_m':max(max(x['sole_l'],x['sole_r']) for x in fs),'vertex_min_m':min(x['min_y'] for x in fs),'midpoint_vertex_min_m':min(x.get('midpoint_min_y',x['min_y']) for x in fs),'radius_m':max(x['radius'] for x in fs),'midpoint_radius_m':max(x.get('midpoint_radius',x['radius']) for x in fs),'max_foot_step_m_25ms':max(x.get('foot_step_max',0) for x in fs),'max_hand_step_m_25ms':max(x.get('hand_step_max',0) for x in fs)}
 # Geometric radius/contacts meaningful only during exact supported wind/strike;
 # walking may extend naturally beyond ring after damage, not a changed hitbox.
 summary={state:stat(state) for state in set(x['state'] for x in results)}
 summary['max_supported_rotation_error_deg']=max_rot
 summary['max_supported_position_error_m']=pos_err
 summary['min_separation_m']=min(x['separation'] for x in results)
 summary['release_events']=[{'i':r['i'],'seq':r['seq'],'hp':r['playerhp'],'state':r['driver']['status'],'phase':r['driver']['phase'],'separation':r['separation']} for j,r in enumerate(rows) if j and r['playerhp']!=rows[j-1]['playerhp']]
 return summary,results
if __name__=='__main__':
 import sys
 f=Path(sys.argv[1])
 s,r=run(f)
 print(json.dumps(s,indent=2));(f.parent/'geometry-summary.json').write_text(json.dumps(s,indent=2));(f.parent/'geometry-trace.json').write_text(json.dumps(r,indent=2))
