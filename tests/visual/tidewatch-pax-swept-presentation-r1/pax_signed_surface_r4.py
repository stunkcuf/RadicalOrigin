"""INTERNAL QA: exact original GLB skin + native Godot fitted surface arrays, offline surface intersections.
Run: blender -b -t 8 --python this.py -- rig.glb geometry.json traces.json report.json
Surface crossings are triangle-pair counts, not volumetric depth or a collision-free verdict.
"""
import sys,json,struct,math
import numpy as np
from mathutils import Quaternion
from mathutils.bvhtree import BVHTree
from pathlib import Path
def read_glb(path):
 b=Path(path).read_bytes(); n=struct.unpack_from('<I',b,12)[0];return json.loads(b[20:20+n]),b[28+n:]
def accessor(g,b,i):
 a=g['accessors'][i]; v=g['bufferViews'][a['bufferView']]; d=np.dtype({5121:'u1',5123:'<u2',5125:'<u4',5126:'<f4',5120:'i1',5122:'<i2'}[a['componentType']]);cols={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']]
 x=np.ndarray((a['count'],cols),dtype=d,buffer=b,offset=v.get('byteOffset',0)+a.get('byteOffset',0),strides=(v.get('byteStride',d.itemsize*cols),d.itemsize)).copy()
 if a.get('normalized'):x=x.astype(float)/np.iinfo(d).max
 return x
def tr(x):
 a=np.eye(4);a[:3,3]=x[0];a[:3,:3]=(np.array(Quaternion((x[1][3],*x[1][:3])).to_matrix())*np.array(x[2])[None,:]) if len(x)==3 else np.array(x[1:]).T;return a
def pose(row,parents):
 res=[]
 for (p,q,s),parent in zip(row,parents):
  m=np.eye(4);m[:3,:3]=np.array(Quaternion((q[3],*q[:3])).to_matrix())*np.array(s)[None,:];m[:3,3]=p
  res.append(m if parent<0 else res[parent]@m)
 return np.array(res)
def transform(v,m):return v@m[:3,:3].T+m[:3,3]
def skin(v,j,w,m):
 out=np.zeros_like(v,dtype=float)
 for col in range(j.shape[1]):
  idx=j[:,col];ww=w[:,col];use=ww!=0; jj=idx[use]; vv=v[use]
  out[use]+=ww[use,None]*(np.einsum('nij,nj->ni',m[jj,:3,:3],vv)+m[jj,:3,3])
 return out
def join(parts):
 vs=[];fs=[];n=0
 for v,f in parts:vs.append(v);fs.append(f.astype(np.int64)+n);n+=len(v)
 return np.concatenate(vs),np.concatenate(fs)
def build_tree(v,f,lo=None,hi=None):
 if lo is not None:
  p=v[f];f=f[(p.max(1)>=lo).all(1)&(p.min(1)<=hi).all(1)]
 if not len(f):return None
 ids,f2=np.unique(f,return_inverse=True)
 return BVHTree.FromPolygons(v[ids].tolist(),f2.reshape((-1,3)).tolist(),all_triangles=True,epsilon=0.)
def overlap(a,b):
 v,f=a;w,k=b
 lo=np.maximum(v.min(0),w.min(0));hi=np.minimum(v.max(0),w.max(0))
 if (lo>hi).any():return 0
 x=build_tree(v,f,lo,hi);y=build_tree(w,k,lo,hi)
 return len(x.overlap(y)) if x and y else 0
def sources(rig_path,geometry_path,trace_path):
 g,b=read_glb(rig_path);geo=json.load(open(geometry_path)); traces=json.load(open(trace_path))['traces']
 names=geo['bone_names'];js=g['skins'][0]['joints'];jmap=np.array([names.index(g['nodes'][i]['name']) for i in js])
 inv=accessor(g,b,g['skins'][0]['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1); orig_inv=np.empty_like(inv);orig_inv[jmap]=inv
 rest=np.array([tr(x) for x in geo['bone_global_rest']]); err=float(abs(rest@orig_inv-np.eye(4)).max())
 assert err<.001,err
 parts={}
 for node in g['nodes']:
  if 'mesh' not in node or node.get('skin')!=0:continue
  parts[node['name']]=[]
  for prim in g['meshes'][node['mesh']]['primitives']:
   a=prim['attributes'];parts[node['name']].append(dict(v=accessor(g,b,a['POSITION']),j=jmap[accessor(g,b,a['JOINTS_0'])],w=accessor(g,b,a['WEIGHTS_0']),f=accessor(g,b,prim['indices']).reshape(-1,3),uv=accessor(g,b,a['TEXCOORD_0']) if 'TEXCOORD_0' in a else None,mat=g['materials'][prim['material']]['name']))
 return g,geo,traces,parts,orig_inv,rest,err
def original(parts,delta):
 return {name:join([(skin(p['v'],p['j'],p['w'],delta),p['f']) for p in pp]) for name,pp in parts.items()}
def fitted(dat,delta=None,m=None,non_grip=False):
 out=[]
 grip={'Black leather','Leather wrap bevel','Grip seam stitch'}
 for s in dat['surfaces']:
  if non_grip and s['material'] in grip:continue
  v=np.array(s['vertices']);f=np.array(s['indices']).reshape(-1,3)
  if delta is not None:
   j=np.array(s['bones']).reshape(len(v),-1);w=np.array(s['weights']).reshape(len(v),-1);v=skin(v,j,w,delta)
  if m is not None:v=transform(v,m)
  out.append((v,f))
 return join(out)
def main():
 rig,geometry,trace,out=sys.argv[-4:];g,geo,traces,parts,inv,rest,err=sources(rig,geometry,trace)
 # Head, hair and eye detail are excluded in this first screen; explicitly separate them from torso.
 tested={k:v for k,v in parts.items() if k in ['PAX_Backpack','PAX_Bedroll','PAX_Body_R2','PAX_Canister','PAX_Hand_L','PAX_Hand_R','PAX_WaistPouch']}
 rows=[]; sockets=[]; targets=[0,.10,.15,.25,.32,.38];meta=json.load(open(trace))['case_metadata']
 for key in json.load(open(str(Path(trace).parent/'screen-selection.json'))):
  seq=traces[key];st,ch=meta[key]['style'],meta[key]['choice']; gear=geo['gear'][f'{st}:{ch}']; chest=geo['gear'].get(f'chest:{ch}')
  for target in targets:
   row=min(seq,key=lambda r:abs(r['t']-target)); rec={'trace':key,'t':row['t']}
   for method in ['candidate','r3_same_base','directional']:
    glob=pose(row[method],geo['parents']);s=tr(row[method+'_socket']);sockets.append(float(abs(glob[geo['bone_names'].index('Hand.R')]@tr(geo['socket'])-s).max()))
    body=original(tested,glob@inv); armor=fitted(chest,glob@np.linalg.inv(rest)) if chest else None
    weapon=fitted(gear['weapon'],m=s@tr(gear['weapon_root'])@tr(gear['weapon']['mesh_transform']))
    nongrip=fitted(gear['weapon'],m=s@tr(gear['weapon_root'])@tr(gear['weapon']['mesh_transform']),non_grip=True)
    r={'weapon_body':overlap(weapon,body['PAX_Body_R2']),'weapon_accessories':sum(overlap(weapon,body[n]) for n in ['PAX_Backpack','PAX_Bedroll','PAX_Canister','PAX_WaistPouch']),'weapon_left_hand':overlap(weapon,body['PAX_Hand_L']),'weapon_right_hand_non_grip':overlap(nongrip,body['PAX_Hand_R']),'right_hand_all_weapon':overlap(weapon,body['PAX_Hand_R']),'left_hand_body':overlap(body['PAX_Hand_L'],body['PAX_Body_R2']),'right_hand_body':overlap(body['PAX_Hand_R'],body['PAX_Body_R2'])}
    if armor:r.update(chest_body=overlap(armor,body['PAX_Body_R2']),weapon_armor=overlap(weapon,armor),left_hand_armor=overlap(body['PAX_Hand_L'],armor),right_hand_armor=overlap(body['PAX_Hand_R'],armor))
    rec[method]=r
   rows.append(rec)
  print('screened',key,flush=True)
  summary={}
  for m in ('candidate','r3_same_base','directional'):
   vals={}
   for k in set(k for r in rows for k in r[m]):
    arr=[r[m][k] for r in rows if k in r[m]];vals[k]={'nonzero_frames':sum(x>0 for x in arr),'sample_count':len(arr),'max_triangle_pairs':max(arr)}
   summary[m]=vals
  Path(out).write_text(json.dumps({'status':'OFFLINE sampled surface crossings; no swept volume/penetration depth, no head/hair screen; exact changing native receipt base; not runtime approval','native_rest_inverse_bind_max_abs':err,'socket_matrix_max_abs':max(sockets),'screened_traces':len(rows)//len(targets),'rows':rows,'summary':summary},indent=2))
if __name__=='__main__':main()
