"""CPU surface-pair diagnostic on real source authority receipts and actual fitted native arrays.
Does not certify contact depth, continuous sweep, GPU/physical game feel, or release readiness.
"""
import sys,json,collections
from pathlib import Path
import numpy as np
sys.path.insert(0,str(Path(__file__).parent/'pax6/src'))
from pax_receipt_surface_r3 import *
root=Path(__file__).resolve().parent
ev=root.parent/'evidence'
g,geo,traces,parts,inv,rest,err=sources(root/'pax3/native/pax-rig-v1.glb',root/'pax3/qa/continuity-fresh.json.geometry.json',root/'pax6/qa/signed-keys.json')
del traces
fits={rev:json.load(open(ev/f'fitter-{rev}.geometry.json'))['gear'] for rev in ('base','r2')}
data=json.load(open(ev/'fitter-base.action.json'))
assert not data['failures']
grip={'Black leather','Leather wrap bevel','Grip seam stitch'}
def arr(s):return np.array(s['vertices']),np.array(s['indices']).reshape(-1,3)
weap={}
for rev,ge in fits.items():
 for k,d in ge.items():
  if not k.startswith('0:'):continue
  ss=d['surfaces'];weap[rev,k]={'all':join([arr(s) for s in ss]),'nonleather':join([arr(s) for s in ss if s['material'] not in grip]),'leather':join([arr(s) for s in ss if s['material'] in grip])}
names=['PAX_Hand_L','PAX_Body_R2','PAX_Backpack','PAX_Bedroll','PAX_Canister','PAX_WaistPouch']
def contacts(mesh,body,m):
 v,f=mesh
 return overlap((transform(v,m),f),body)
rows=[];summaries=collections.defaultdict(lambda:collections.defaultdict(lambda:{'samples':0,'base_pairs':0,'r2_pairs':0,'base_nonzero':0,'r2_nonzero':0,'regressions':0,'improvements':0,'max_r2':0}))
for ix,trc in enumerate(data['traces']):
 tier,ch=trc['tier'],trc['choice'];key=f'0:{tier}:{ch}';gd=fits['base'][key]
 chest=geo['gear'].get(f'chest:{ch}')
 for idx,row in enumerate(trc['rows']):
  gl=pose(row['pose'],geo['parents']);delta=gl@inv
  matrix=tr(row['socket'])@tr(gd['weapon_root'])@tr(gd['mesh_transform'])
  # All actual samples: hand/leather. For six per path additionally full torso, off-hand, bag, armor.
  broad=idx in (0,3,4,8,9,14,17,21)
  tested=['PAX_Hand_R']+names if broad else ['PAX_Hand_R']
  body=original({k:parts[k] for k in tested},delta)
  armor=fitted(chest,gl@np.linalg.inv(rest)) if broad and chest else None
  rr={'path':ix,'tier':tier,'choice':ch,'prior_action':trc['prior_action'],'direction':trc['dir'],'clip':row['clip'],'kind':row['kind'],'t':row['t']}
  for rev in ('base','r2'):
   w=weap[rev,key]
   q={'nongrip':contacts(w['nonleather'],body['PAX_Hand_R'],matrix),'leather':contacts(w['leather'],body['PAX_Hand_R'],matrix)}
   if broad:
    q.update(left=contacts(w['all'],body['PAX_Hand_L'],matrix),body=contacts(w['all'],body['PAX_Body_R2'],matrix),accessories=sum(contacts(w['all'],body[n],matrix) for n in names[2:]),armor=contacts(w['all'],armor,matrix) if armor is not None else 0)
   rr[rev]=q
  for cat,x in rr['base'].items():
   y=rr['r2'][cat]
   for group in ('all',f'tier{tier}',row['kind'],f'prior{trc["prior_action"]}'):
    z=summaries[group][cat];z['samples']+=1;z['base_pairs']+=x;z['r2_pairs']+=y;z['base_nonzero']+=int(x>0);z['r2_nonzero']+=int(y>0);z['regressions']+=int(y>x);z['improvements']+=int(y<x);z['max_r2']=max(z['max_r2'],y)
  rows.append(rr)
 if ix%9==8:print('actual action',ix+1,'of',len(data['traces']),flush=True)
 out={'source':'current exact source actual native controller and authority receipt, candidate geometry only, same traces byte-identical','skeleton_rest_error':err,'paths':len(data['traces']),'rows':rows,'summary':summaries}
 (ev/'actual-action-contact.json').write_text(json.dumps(out,indent=2))
print(json.dumps(summaries['all'],indent=2),flush=True)
