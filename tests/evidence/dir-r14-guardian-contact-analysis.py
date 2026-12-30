import json, hashlib, math, pathlib, numpy as np
P=pathlib.Path('.')
def read(p):return json.loads(p.read_text())
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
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
art=read(P/'art/qa/trajectory-metrics.json'); result={}; summary=[]; contract={}
for case in ('continuation','stop','interrupt'):
 old=read(P/f'trace/report-{case}.json');new=read(P/f'result/{case}/report-{case}.json')
 assert old==new,case
 g=read(P/f'result/{case}/guardian-{case}.json')
 geos={k:np.array(v['faces'],dtype=np.float64).reshape(-1,3,3) for k,v in g['geometry'].items()}
 assert len(geos)==24 and all(not x['skin'] for x in g['geometry'].values())
 geo_pins={k:{'resource':v['resource'],'triangles':v['triangles'],'skin':v['skin'],'faces_f64le_sha256':hashlib.sha256(geos[k].astype('<f8').tobytes()).hexdigest()} for k,v in g['geometry'].items()}
 frames={(r['tick'],r['sub']):r for r in g['rows']}
 assert all(r['rake_driver'] for r in g['rows'])
 # No target geometry is distributed: exact transforms and per-part geometry SHA.
 contract[case]={'source_match':True,'native_part_pins':geo_pins,'samples':g['rows']}
 for ac in art['cases']:
  if case.lower() not in ac['name'].lower():continue
  actor=ac['actor']; by={(r['tick'],r['sub']):r for r in old['rows'] if r['id']==actor}; rows=[]
  for ar in ac['rows']:
   key=(ar['tick'],ar['sub']); f=frames[key]; orig=by[key]
   assert ar['display']==orig['display'] and ar['display_yaw']==orig['display_yaw'] and ar['target_display']==orig['target_display']==f['display'],key
   w=ar['weapon'];p=np.array(w['start']);q=np.array(w['tip'])
   best=np.inf; rec={}
   # Prioritize torso and proximal limbs; AABB-prune parts and triangles against known upper bound.
   for part,tf in f['parts'].items():
    tx=np.array(tf); world=geos[part]@tx[:3]+tx[3]
    lo=world.min(axis=(0,1));hi=world.max(axis=(0,1));slo=np.minimum(p,q);shi=np.maximum(p,q)
    if norm2(np.maximum(np.maximum(lo-shi,slo-hi),0))>best:continue
    verts=world.reshape(-1,3)
    best=min(best,float(norm2(verts-nearseg(verts,p,q)).min())) if not rec else best
    lower=norm2(np.maximum(np.maximum(world.min(axis=1)-shi,slo-world.max(axis=1)),0))
    ids=np.flatnonzero(lower <= best+1e-12)
    if ids.size==0:continue
    ds,pa,pb,ix=closest(p,q,world[ids])
    if not rec or ds<rec['distance_m']**2+1e-13:
     best=ds;rec={'distance_m':math.sqrt(max(ds,0)), 'part':part,'triangle':int(ids[ix]),'blade_point':pa.tolist(),'surface_point':pb.tolist()}
   assert rec
   rows.append({'tick':key[0],'sub':key[1],'elapsed':ar['elapsed'],'skill':ar['skill'],'serial':ar['serial'],'blade_start':w['start'],'blade_tip':w['tip'],'center_proxy_m':w['target_center_probe_gap'],'target_yaw':f['display_yaw'],'cast_kind':f['cast_kind'],'wind':f['wind'],**rec})
  act=[r for r in rows if r['serial']==1 and r['skill']==1 and r['elapsed']<.59]
  closest_row=min(act,key=lambda r:r['distance_m'])
  at_hit=next(r for r in act if r['tick']==26 and r['sub']==0)
  summary.append({'name':ac['name'],'active_frames':len(act),'total_frames':len(rows),'closest':closest_row,'at_receipt':at_hit,'center_proxy_min':min(r['center_proxy_m'] for r in act),'intersect_frames':sum(r['distance_m']<1e-7 for r in act),'within_10cm':sum(r['distance_m']<=.1 for r in act)})
  result[ac['name']]=rows
  print(ac['name'],len(act), 'min',closest_row['distance_m'],closest_row['tick'],closest_row['sub'],closest_row['part'],'hit',at_hit['distance_m'],flush=True)
(P/'contact-summary.json').write_text(json.dumps({'analysis':'exact sampled segment-to-native triangles; no continuous swept volume, blade thickness or gameplay impact timing; held Art keys analyzed, not installed','art_metrics_sha256':sha(P/'art/qa/trajectory-metrics.json'),'cases':summary},indent=2)+'\n')
(P/'contact-rows.json').write_text(json.dumps(result,separators=(',',':'))+'\n')
(P/'guardian-pose-contract.json').write_text(json.dumps(contract,separators=(',',':'))+'\n')
