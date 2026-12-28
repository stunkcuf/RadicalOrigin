"""Locate R2 residual far-hand nonleather intersections per actual native surface.
No proposed geometric change; output exact material, hand skin joint, face IDs and local centroid.
"""
import json,sys,collections
from pathlib import Path
import numpy as np
root=Path(__file__).resolve().parent;ev=root.parent/'evidence'
sys.path.insert(0,str(root/'pax6/src'));from pax_receipt_surface_r3 import *
geo=json.load(open(root/'pax3/qa/continuity-fresh.json.geometry.json'));names=geo['bone_names']
data=json.load(open(ev/'fitter-base.action.json'));fits={rev:json.load(open(ev/f'fitter-{rev}.geometry.json'))['gear'] for rev in ('base','r2')}
h=json.load(open(ev/'hand-lod.json'))['levels']['3']['PAX_Hand_R']
bi=np.array([b['bone'] for b in h['binds']]);ib=np.array([tr(b['pose']) for b in h['binds']])
ss=[]
for s in h['surfaces']:
 v=np.array(s['vertices']);ix=np.array(s['indices']).reshape(-1,3);j=np.array(s['bones']).reshape(len(v),-1);w=np.array(s['weights']).reshape(len(v),-1);ss.append((v,ix,j,w))
lod=json.load(open(ev/'actual-hand-lod-contact.json'))
rows=[];by_material=collections.Counter();by_joint=collections.Counter();by_phase=collections.Counter();faces=collections.Counter();examples=[]
grip={'Black leather','Leather wrap bevel','Grip seam stitch'}
for r in lod['rows']:
 if r['level']!='3' or not r['r2']['nongrip']:continue
 tc=data['traces'][r['path']];row=next(x for x in tc['rows'] if x['kind']==r['kind'] and x['t']==r['t'])
 gl=pose(row['pose'],geo['parents']);delta=gl[bi]@ib;k=f'0:{r["tier"]}:{r["choice"]}';gear=fits['r2'][k]
 m=tr(row['socket'])@tr(gear['weapon_root'])@tr(gear['mesh_transform'])
 body=[(skin(v,j,w,delta),ix) for v,ix,j,w in ss];res=[]
 for surf,s in enumerate(gear['surfaces']):
  if s['material'] in grip:continue
  local=np.array(s['vertices']);ix=np.array(s['indices']).reshape(-1,3);world=transform(local,m)
  bt=BVHTree.FromPolygons(world.tolist(),ix.tolist(),all_triangles=True,epsilon=0.)
  for hs,((v,handidx,j,w),(posed,_)) in enumerate(zip(ss,body)):
   ht=BVHTree.FromPolygons(posed.tolist(),handidx.tolist(),all_triangles=True,epsilon=0.)
   pairs=bt.overlap(ht)
   for wface,hface in pairs:
    hv=handidx[hface];weights=collections.Counter()
    for vi in hv:
     for slot,joint in enumerate(j[vi]):weights[names[bi[joint]]]+=float(w[vi,slot])
    joint=weights.most_common(1)[0][0]
    by_material[s['material']]+=1;by_joint[joint]+=1;by_phase[row['kind']]+=1;faces[(hs,hface,joint)]+=1
    rec={'weapon_surface':surf,'material':s['material'],'weapon_face':wface,'hand_surface':hs,'hand_face':hface,'dominant_joint':joint,'weapon_centroid_local_m':local[ix[wface]].mean(0).tolist(),'hand_centroid_bind_m':v[hv].mean(0).tolist()}
    res.append(rec)
 assert len(res)==r['r2']['nongrip'],(len(res),r)
 rows.append({'path':r['path'],'tier':r['tier'],'choice':r['choice'],'kind':r['kind'],'t':r['t'],'pairs':res})
 if len(rows)%30==0:print('localized',len(rows),flush=True)
out={'status':'R2 far-only residual native surface crossings; no new revision selected','rows':rows,'by_material':by_material,'by_joint':by_joint,'by_phase':by_phase,'top_hand_faces':[{'surface':s,'face':f,'joint':j,'pairs':n} for (s,f,j),n in faces.most_common(20)]}
(ev/'far-hand-residual-localization.json').write_text(json.dumps(out,indent=2))
print(json.dumps({k:v for k,v in out.items() if k!='rows'},indent=2),flush=True)
