"""Nearest-surface diagnostic for two localized far Hand.R faces vs exact near/mid.
Unsigned distances only; a nearest point is not a penetration depth or edit recipe.
"""
import json,sys
from pathlib import Path
import numpy as np
root=Path(__file__).resolve().parent;ev=root.parent/'evidence'
sys.path.insert(0,str(root/'pax6/src'));from pax_receipt_surface_r3 import *
geo=json.load(open(root/'pax3/qa/continuity-fresh.json.geometry.json'));data=json.load(open(ev/'fitter-base.action.json'))
native=json.load(open(ev/'hand-lod.json'))['levels'];loc=json.load(open(ev/'far-hand-residual-localization.json'))
faces=[x['face'] for x in loc['top_hand_faces']]
def native_mesh(level,gl):
 h=native[str(level)]['PAX_Hand_R'];bi=np.array([b['bone'] for b in h['binds']]);ib=np.array([tr(b['pose']) for b in h['binds']]);delta=None if gl is None else gl[bi]@ib
 ss=[]
 for s in h['surfaces']:
  v=np.array(s['vertices']);f=np.array(s['indices']).reshape(-1,3);j=np.array(s['bones']).reshape(len(v),-1);w=np.array(s['weights']).reshape(len(v),-1)
  ss.append((v if delta is None else skin(v,j,w,delta),f))
 return ss
def screen(label,gl):
 far=native_mesh(3,gl);ref={}
 for lv in (0,1,2):
  v,f=join(native_mesh(lv,gl));ref[lv]=BVHTree.FromPolygons(v.tolist(),f.tolist(),all_triangles=True,epsilon=0.)
 rows=[]
 for face in faces:
  vs=far[0][0][far[0][1][face]]
  points=np.vstack([vs,vs.mean(0),(vs+np.roll(vs,1,axis=0))/2])
  distances={}
  for lv,tree in ref.items():
   distances[str(lv)]=[float(tree.find_nearest(tuple(p))[3]*1000) for p in points]
  rows.append({'face':face,'points':['vertex0','vertex1','vertex2','centroid','edge20','edge01','edge12'],'xyz_m':points.tolist(),'unsigned_nearest_surface_distance_mm':distances})
 return {'sample':label,'faces':rows}
out=[screen('bind',None)]
for path in (0,12,24):
 tc=data['traces'][path]
 for row in [next(r for r in tc['rows'] if r['kind']=='prior' and r['t']==.128),next(r for r in tc['rows'] if r['kind']=='dodge' and r['t']==0)]:
  out.append(screen(f'{path}:{row["kind"]}:{row["t"]}',pose(row['pose'],geo['parents'])))
(ev/'far-face-surface-distance.json').write_text(json.dumps(out,indent=2))
for row in out:
 print(row['sample'],[(x['face'],{l:round(max(v),3) for l,v in x['unsigned_nearest_surface_distance_mm'].items()}) for x in row['faces']])
