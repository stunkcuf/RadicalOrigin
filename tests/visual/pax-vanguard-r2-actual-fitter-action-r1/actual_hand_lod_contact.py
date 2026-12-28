"""Actual native hand meshes and Skin binds at all four real runtime LODs.
CPU sampled triangle intersections, no volumetric or rendered GPU acceptance.
"""
import sys,json,collections
from pathlib import Path
import numpy as np
root=Path(__file__).resolve().parent;ev=root.parent/'evidence'
sys.path.insert(0,str(root/'pax6/src'));from pax_receipt_surface_r3 import *
geo=json.load(open(root/'pax3/qa/continuity-fresh.json.geometry.json'))
rest=np.array([tr(x) for x in geo['bone_global_rest']])
loaded=json.load(open(ev/'hand-lod.json'));assert not loaded['failures']
levels={}
for level,ms in loaded['levels'].items():
 levels[level]={}
 for name,m in ms.items():
  bi=np.array([b['bone'] for b in m['binds']]);ib=np.array([tr(b['pose']) for b in m['binds']])
  err=float(abs(rest[bi]@ib-np.eye(4)).max());assert err<.001,err
  assert np.allclose(tr(m['mesh_transform']),np.eye(4))
  ss=[]
  for s in m['surfaces']:
   v=np.array(s['vertices']);ix=np.array(s['indices']).reshape(-1,3);j=np.array(s['bones']).reshape(len(v),-1);w=np.array(s['weights']).reshape(len(v),-1)
   assert np.max(abs(w.sum(axis=1)-1))<.001 and np.min(j)>=0 and np.max(j)<len(bi)
   ss.append((v,ix,j,w))
  levels[level][name]=(bi,ib,ss)
fits={rev:json.load(open(ev/f'fitter-{rev}.geometry.json'))['gear'] for rev in ('base','r2')}
grip={'Black leather','Leather wrap bevel','Grip seam stitch'}
def arr(s):return np.array(s['vertices']),np.array(s['indices']).reshape(-1,3)
weaps={}
for rev,ge in fits.items():
 for k,d in ge.items():
  if not k.startswith('0:'):continue
  ss=d['surfaces'];weaps[rev,k]={'all':join([arr(s) for s in ss]),'nongrip':join([arr(s) for s in ss if s['material'] not in grip]),'leather':join([arr(s) for s in ss if s['material'] in grip])}
def contacts(mesh,body,m):
 v,f=mesh;return overlap((transform(v,m),f),body)
data=json.load(open(ev/'fitter-base.action.json'));rows=[];summaries=collections.defaultdict(lambda:collections.defaultdict(lambda:{'samples':0,'base_pairs':0,'r2_pairs':0,'base_nonzero':0,'r2_nonzero':0,'regressions':0,'max_r2':0}))
for path,tc in enumerate(data['traces']):
 tier,ch=tc['tier'],tc['choice'];k=f'0:{tier}:{ch}';gd=fits['base'][k]
 # All paths, four actual controller samples: movement, prior peak, dodge start and midpoint.
 for idx in (3,8,9,14):
  row=tc['rows'][idx];gl=pose(row['pose'],geo['parents'])
  matrix=tr(row['socket'])@tr(gd['weapon_root'])@tr(gd['mesh_transform'])
  for level,ms in levels.items():
   body={}
   for name,(bi,ib,ss) in ms.items():
    delta=gl[bi]@ib;body[name]=join([(skin(v,j,w,delta),ix) for v,ix,j,w in ss])
   rr={'path':path,'tier':tier,'choice':ch,'level':level,'kind':row['kind'],'t':row['t']}
   for rev in ('base','r2'):
    w=weaps[rev,k];rr[rev]={'nongrip':contacts(w['nongrip'],body['PAX_Hand_R'],matrix),'leather':contacts(w['leather'],body['PAX_Hand_R'],matrix),'left':contacts(w['all'],body['PAX_Hand_L'],matrix)}
   for cat,x in rr['base'].items():
    y=rr['r2'][cat];z=summaries[level][cat];z['samples']+=1;z['base_pairs']+=x;z['r2_pairs']+=y;z['base_nonzero']+=int(x>0);z['r2_nonzero']+=int(y>0);z['regressions']+=int(y>x);z['max_r2']=max(z['max_r2'],y)
   rows.append(rr)
 if path%9==8:print('LOD screen',path+1,'of',len(data['traces']),flush=True)
 (ev/'actual-hand-lod-contact.json').write_text(json.dumps({'status':'Actual native Skin binds and LOD geometry, sampled receipts only','rows':rows,'summary':summaries},indent=2))
print(json.dumps(summaries,indent=2),flush=True)
