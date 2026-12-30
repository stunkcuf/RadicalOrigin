#!/usr/bin/env python3
"""Reconstruct native stock fit geometry in Chest frame. Requires NumPy.
Run from the extracted handoff: python reconstruct_fit.py --row -1 --armor 0 --badge 0 --output rest.obj
Rows -1=bind rest; 0..229 are actual post-modifier direct native presentation samples.
OBJ coordinates default Godot (X right, Y up, front -Z). --blender-axes writes X right, Y front, Z up.
No runtime install, no asset modification, no animation retarget, no texture/appearance preview.
"""
import argparse,json
from pathlib import Path
import numpy as np

def mat(t):
 m=np.eye(4);m[:3,:3]=np.asarray(t[:3]).T;m[:3,3]=t[3];return m
def apply(m,v):return np.asarray(v)@m[:3,:3].T+m[:3,3]
def native_mesh(data,pose,chest):
 assert np.max(np.abs(mat(data['skeleton_from_mesh'])-np.eye(4)))<1e-5
 inv=np.linalg.inv(chest)
 binds=np.asarray([inv@pose[b['bone']]@mat(b['inverse_bind']) for b in data['binds']])
 for s in data['surfaces']:
  v=np.asarray(s['v']);f=np.asarray(s['indices']).reshape(-1,3)
  n=s['influences'];ib=np.asarray(s['bone_bind_indices']).reshape(-1,n);w=np.asarray(s['weights']).reshape(-1,n)
  assert np.max(np.abs(w.sum(axis=1)-1))<.001
  out=np.zeros_like(v)
  for i in range(len(binds)):
   ii,jj=np.nonzero((ib==i)&(w>0))
   if len(ii):np.add.at(out,ii,apply(binds[i],v[ii])*w[ii,jj,None])
  yield out,f
def badge_mesh(data):
 for s in data['surfaces']:yield apply(mat(data['badge_from_mesh']),s['v']),np.asarray(s['indices']).reshape(-1,3)
def main():
 p=argparse.ArgumentParser(description=__doc__)
 p.add_argument('--row',type=int,default=-1)
 p.add_argument('--armor',type=int,choices=[0,1,2],default=0)
 p.add_argument('--badge',type=int,choices=range(5),default=0)
 p.add_argument('--blender-axes',action='store_true')
 p.add_argument('--whole-body', action='store_true', help='Include all original body meshes; default body plus hands, pack and bedroll')
 p.add_argument('--output',required=True,type=Path)
 a=p.parse_args();base=Path(__file__).resolve().parent
 m=json.loads((base/'native-fit-meshes.json').read_bytes());r=json.loads((base/'native-fit-poses.json').read_bytes())['rows']
 if a.row<-1 or a.row>=len(r):raise ValueError('row index')
 row=None if a.row==-1 else r[a.row]
 pose=np.asarray([mat(x) for x in (m['bone_global_rest'] if row is None else row['bone_global_pose'])])
 chest=pose[m['chest_index']]@mat(m['badge_transform_local'])
 if row is not None:assert np.max(np.abs(mat(row['root_from_skeleton'])@chest-mat(row['root_from_chest_frame'])))<1e-5
 meshes=[b for b in m['body'] if a.whole_body or b['mesh'] in ['PAX_Body_R2','PAX_Hand_L','PAX_Hand_R','PAX_Backpack','PAX_Bedroll','PAX_Canister','PAX_WaistPouch']]
 if a.armor:meshes.append(next(b['geometry'] for b in m['armors'] if b['id']==a.armor))
 badges=next(b['meshes'] for b in m['badges'] if b['rank']==a.badge)
 with a.output.open('w') as f:
  f.write('# R11 stock 3257 chest frame, diagnostic static pose, units m\n')
  if row:f.write(f"# row {a.row} {row['stage']} frame {row['frame']} {row['clip']}\n")
  else:f.write('# bind rest; no modifier\n')
  off=1
  for name,sets in [(b['mesh'],native_mesh(b,pose,chest)) for b in meshes]+[(('MatchedSet' if '/MatchedSet/' in b['path'] else 'ResonantClasp')+'_'+str(i),badge_mesh(b)) for i,b in enumerate(badges)]:
   for j,(v,faces) in enumerate(sets):
    if a.blender_axes:v=v[:,[0,2,1]]*np.array([1,-1,1])
    f.write(f'o {name}_{j}\n')
    np.savetxt(f,v,fmt='v %.9g %.9g %.9g')
    np.savetxt(f,faces+off,fmt='f %d %d %d')
    off+=len(v)
 print(a.output,off-1,'vertices; static diagnostic only')
if __name__=='__main__':main()
