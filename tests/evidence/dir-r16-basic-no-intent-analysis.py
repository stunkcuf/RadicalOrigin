#!/usr/bin/env python3
"""Read-only numerical diagnostic for actual R14 no-intent replay.
Usage: python ... GUIDE.zip R14_RECOVERY_DIR R83_QA_DIR > audit.json
No output geometry or authored poses. Historical blade coordinates are
compared with actual no-hit geometry, then hypothetically rigid-carried
by new root/yaw as a geometric sensitivity test, not actual action.
"""
import hashlib, json, math, pathlib, sys, zipfile
import numpy as np
from scipy.spatial.transform import Rotation
P=pathlib.Path
def sha(b):return hashlib.sha256(b).hexdigest()
def read(p):return json.loads(p.read_text())
def norm(a):return float(np.linalg.norm(a))
def pos(a):return np.asarray(a,dtype=np.float64)
def norm2(a):return (a*a).sum(axis=-1)
def dot(a,b):return (a*b).sum(axis=-1)
def nearseg(x,a,b):
 d=b-a
 return a+np.clip(dot(x-a,d)/np.maximum(norm2(d),1e-24),0,1)[...,None]*d
def closest(p,q,t):
 # Each candidate records a point on blade and actual triangle.
 d=q-p; u=t[:,1]-t[:,0]; v=t[:,2]-t[:,0]; n=np.cross(u,v); nn=norm2(n)
 best=np.full(len(t),np.inf); bp=np.zeros_like(t[:,0]);bt=bp.copy()
 def take(x,y,valid=True):
  z=norm2(x-y); choose=(z<best)&valid
  best[choose]=z[choose];bp[choose]=np.broadcast_to(x,bp.shape)[choose];bt[choose]=np.broadcast_to(y,bt.shape)[choose]
 def inside(z):
  w=z-t[:,0];uv=dot(u,v);uu=norm2(u);vv=norm2(v);den=uu*vv-uv*uv
  a=(dot(w,u)*vv-dot(w,v)*uv)/np.maximum(den,1e-24)
  b=(dot(w,v)*uu-dot(w,u)*uv)/np.maximum(den,1e-24)
  return (den>1e-24)&(a>=-1e-9)&(b>=-1e-9)&(a+b<=1+1e-9)
 for x in (p,q):
  y=x-(dot(x-t[:,0],n)/np.maximum(nn,1e-24))[:,None]*n
  take(x,y,inside(y))
 den=dot(n,d); s=dot(t[:,0]-p,n)/np.where(abs(den)>1e-16,den,1)
 x=p+s[:,None]*d;take(x,x,(abs(den)>1e-16)&(s>=0)&(s<=1)&inside(x))
 for i,j in ((0,1),(1,2),(2,0)):
  a,b=t[:,i],t[:,j];e=b-a;w=p-a
  take(p,nearseg(p,a,b));take(q,nearseg(q,a,b))
  take(nearseg(a,p,q),a);take(nearseg(b,p,q),b)
  aa=norm2(d);bb=dot(d,e);cc=norm2(e);dd=dot(d,w);ee=dot(e,w);den=aa*cc-bb*bb
  s=(bb*ee-cc*dd)/np.maximum(den,1e-24);r=(aa*ee-bb*dd)/np.maximum(den,1e-24)
  take(p+s[:,None]*d,a+r[:,None]*e,(den>1e-24)&(s>=0)&(s<=1)&(r>=0)&(r<=1))
 i=int(best.argmin());return float(best[i]),bp[i],bt[i],i
# independent sanity: direct crossing, parallel offset, closest edge, degenerate face
tri=np.array([[[0.,0,0],[1,0,0],[0,1,0]]])
for p,q,want in [([.2,.2,-1],[.2,.2,1],0),([-.2,.3,1],[.9,.3,1],1),([-.2,.2,0],[-.2,.8,0],.2),([2,0,0],[3,0,0],1)]:
 d,*_=closest(np.array(p),np.array(q),tri);assert abs(math.sqrt(d)-want)<1e-7

guidepath,root,qa=map(P,sys.argv[1:])
assert sha(guidepath.read_bytes())=='e8a0df69e268304b107e95153b4132e7545795503ae0e67200a07002b4a6f5e4'
z=zipfile.ZipFile(guidepath); assert z.testzip() is None
guide=json.loads(z.read('qa/action-guide.json'))
assert sha(z.read('qa/action-guide.json'))=='6178425aa2a0a9cc08260f93d6a0597b60e78d9fc2d3c94b000d8941390d73dd'
contract=json.loads(z.read('input/guardian/guardian-pose-contract.json'))
assert z.read('input/guardian/guardian-pose-contract.json')==(root/'guardian-pose-contract.json').read_bytes()
def ix(r):return int(r['tick']),int(r['sub'])
def indexed(rows):return {(r['id'],*ix(r)):r for r in rows}
def dist(p,q,parts,geometry):
 # Exact rigid native triangles. Segment/triangle AABB bounds are only
 # acceleration; every candidate surviving its lower bound is evaluated.
 # Vertex distance supplies a conservative initial upper bound.
 best=float('inf');rec=None
 for part,tf in parts.items():
  t=pos(tf);world=geometry[part]@t[:3]+t[3]
  slo,shi=np.minimum(p,q),np.maximum(p,q)
  lower=norm2(np.maximum(np.maximum(world.min(axis=1)-shi,slo-world.max(axis=1)),0))
  if lower.min()>best+1e-12:continue
  verts=world.reshape(-1,3)
  upper=float(norm2(verts-nearseg(verts,p,q)).min())
  ids=np.flatnonzero(lower<=min(best,upper)+1e-12)
  assert len(ids)>0 or best<upper
  if not len(ids):continue
  dd,bp,tp,idx=closest(p,q,world[ids])
  if dd<best:
   best=dd;rec={'gap_m':math.sqrt(max(dd,0)), 'part':part,'triangle':int(ids[idx])}
 assert rec
 return rec
out={}
for scenario in ('continuation','stop','interrupt'):
 op=root/f'camresult/{scenario}/report-{scenario}.json'
 npth=qa/f'{scenario}/report-{scenario}.json'
 ogp=root/f'camresult/{scenario}/guardian-{scenario}.json'
 ngp=qa/f'{scenario}/guardian-{scenario}.json'
 o,n=read(op),read(npth);og,ng=read(ogp),read(ngp)
 assert z.read(f'input/stock/report-{scenario}.json')==op.read_bytes()
 assert not n['failures'] and n['cold_v17'] and (o['runtime_sha'],o['avatar_sha'],o['rig'])==(n['runtime_sha'],n['avatar_sha'],n['rig'])
 assert og['rows']==contract[scenario]['samples'] and og['geometry']==ng['geometry']
 geom={}
 for k,v in ng['geometry'].items():
  f=pos(v['faces']).reshape(-1,3,3);pin=contract[scenario]['native_part_pins'][k]
  assert sha(f.astype('<f8').tobytes())==pin['faces_f64le_sha256']
  assert v['resource']==pin['resource'] and len(f)==pin['triangles'] and not v['skin']
  geom[k]=f
 assert len(geom)==24 and sum(map(len,geom.values()))==93174
 a,b=indexed(o['rows']),indexed(n['rows'])
 assert set(a)==set(b)
 # All input, authority player position, prior approach/selection and exact
 # geometry match. Keep the actual no-Basic yaw/pose divergence.
 assert all(a[k]['input']==b[k]['input'] and a[k]['authority_move']==b[k]['authority_move'] and a[k]['p']==b[k]['p'] for k in a)
 assert all(a[k]==b[k] for k in a if k[1]<=25)
 assert all(r['action']!=1 and r['pose_skill']!=1 for r in b.values())
 of,nf={ix(r):r for r in og['rows']},{ix(r):r for r in ng['rows']}
 assert set(of)==set(nf) and all(of[k]==nf[k] for k in of if k[0]<=25)
 assert all(r['hp']==222. for r in nf.values())
 gates={(r['id'],r['tick']):r for r in n['prepost_gate_rows']}
 for r in gates.values():
  assert r['foe_hp_before']==r['foe_hp_after']==222 and not r['hub_fault'] and r['zone']==0
  assert r['range_m']==3.4 and r['actor_basic_cd']==0
  assert r['foe_reachable_reconstructed']==(r['distance_reconstructed']<=3.4 and r['line_reconstructed']) # actual observed gate parity on this scene, not general definition
  assert r['foe_reachable_after']==(r['distance_after']<=3.4 and r['line_after'])
 if scenario=='interrupt':
  assert all(n['prepost_gate_rows'][i]['actor_action']!=1 for i in range(len(n['prepost_gate_rows'])))
  assert all(gates[j,28]['actor_action']==4 and gates[j,28]['actor_serial']==1 for j in [1,2])
 blocks=[]
 for name,entry in guide.items():
  if f'_{scenario}_' not in name.lower():continue
  actor=1 if '_local_' in name.lower() else 2
  rows=[]
  for gr in entry['source_sequence']:
   if gr['serial']!=1 or gr['skill']!=1 or gr['action_elapsed_s']>=.59:continue
   t,sub=ix(gr);ar=a[actor,t,sub];nr=b[actor,t,sub]
   assert gr['display']==ar['display'] and gr['display_yaw']==ar['display_yaw']
   old,new=of[t,sub],nf[t,sub]
   assert gr['target_display']==old['display']==ar['target_display']
   assert nr['target_display']==new['display']
   p,q=pos(gr['blade_start']),pos(gr['blade_tip'])
   # Case A: existing exact historical blade, unchanged world coordinates.
   # Case B: same endpoints rigidly transformed to actual no-attack root/yaw.
   # Neither is a rendered animation or a new authored key; no contact claim.
   world=dist(p,q,new['parts'],geom)
   delta=float(nr['display_yaw']-ar['display_yaw'])
   rot=Rotation.from_rotvec([0,delta,0])
   pp,qq=rot.apply(np.stack([p,q])-pos(ar['display']))+pos(nr['display'])
   carried=dist(pp,qq,new['parts'],geom)
   if t==31 and sub==0:
    orig=dist(p,q,old['parts'],geom)
    assert abs(orig['gap_m']-gr['distance_m'])<.0001
   else:orig={'gap_m':gr['distance_m']}
   # Exact paired geometry deformation for same native triangle vertices.
   delta_max=0.
   for part in new['parts']:
    ot,nt=pos(old['parts'][part]),pos(new['parts'][part]);d=geom[part]@(nt[:3]-ot[:3])+nt[3]-ot[3]
    delta_max=max(delta_max,float(np.linalg.norm(d,axis=-1).max()))
   gate=gates[actor,t]
   rows.append({'tick':t,'sub':sub,'old_gap_m':orig['gap_m'],'historical_blade_new_target':world,
    'root_carried_blade_new_target':carried,'nohit_player_root_delta_m':norm(pos(ar['display'])-nr['display']),
    'nohit_player_yaw_delta_deg':math.degrees(math.atan2(math.sin(delta),math.cos(delta))),
    'target_root_delta_m':norm(pos(old['p'])-new['p']),'target_display_delta_m':norm(pos(old['display'])-new['display']),
    'max_same_native_vertex_displacement_m':delta_max,'target_cast_old':old['cast_kind'],'target_cast_new':new['cast_kind'],
    'target_hp_old':old['hp'],'target_hp_new':new['hp'],'range_reconstructed_m':gate['distance_reconstructed'],
    'line_reconstructed':gate['line_reconstructed'],'range_los_leash_reconstructed':gate['foe_reachable_reconstructed']})
  assert len(rows)==(6 if scenario=='interrupt' else 35)
  legal=[r for r in rows if r['range_los_leash_reconstructed']]
  blocks.append({'name':name,'actor':actor,'phase_samples':len(rows),'at_C':next((r for r in rows if (r['tick'],r['sub'])==(31,0)),None),
   'best_historical_to_nohit':min(rows,key=lambda r:r['historical_blade_new_target']['gap_m']),
   'best_carried_to_nohit':min(rows,key=lambda r:r['root_carried_blade_new_target']['gap_m']),
   'historical_1mm_reconstructed_reachable':[[r['tick'],r['sub']] for r in legal if r['historical_blade_new_target']['gap_m']<=.001],
   'carried_1mm_reconstructed_reachable':[[r['tick'],r['sub']] for r in legal if r['root_carried_blade_new_target']['gap_m']<=.001],
   'rows':rows})
 out[scenario]={'source_pins':{'original_report_sha256':sha(op.read_bytes()),'original_guardian_sha256':sha(ogp.read_bytes()),'nohit_report_sha256':sha(npth.read_bytes()),'nohit_guardian_sha256':sha(ngp.read_bytes()),'runtime_sha256':n['runtime_sha'],'avatar_sha256':n['avatar_sha']},
  'all_authority_and_input_match':True,'exact_predecessor_match':True,'identical_native_geometry':True,'cold_v17_equal':n['cold_v17'],
  'events':n['events'],'gates':n['prepost_gate_rows'],'actors':blocks}
print(json.dumps({'scope':'Actual isolated same-seed 3257 plus R13 source no-Basic-intent fixture. No phased attack; historical world blade line and rigid carried line are geometric diagnostics only. 60Hz sampled; no swept volume/physical contact acceptance; gate sampled pre/post/read-only reconstructed using actual post-player position and previous foe position, without action execution or full eligibility.','cases':out},indent=2))
