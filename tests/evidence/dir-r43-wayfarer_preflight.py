"""R43 alternative role screen, read-only exact source imports and zero edits.
Computes sampled inter-part/context clearance + locks any originally overlapping
nonadjacent within-mesh triangle vertices. It is an exploratory upper bound,
not an authoring grant or proof of self-clearance in changed geometry.
Run from workspace using original R39 Blender source.
"""
import sys, json, gzip, hashlib, math
from pathlib import Path
from collections import defaultdict
import bpy
from mathutils.bvhtree import BVHTree
import numpy as np
native_path,import_path,out_path=map(Path,sys.argv[sys.argv.index('--')+1:])
x=json.load(gzip.open(native_path)); r=x['roles'][0]; q=json.loads(import_path.read_text())
assert r['name']=='Lost Wayfarer'
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def matrix(a):
 m=np.eye(4);m[:3,:3]=np.asarray(a[:3]).T;m[:3,3]=a[3];return m
def mesh_data(row):
 ss=x['meshes'][row['mesh']];v=[];f=[];offsets=[0]
 for s in ss:
  points=np.asarray(s['v'],dtype=float).reshape(-1,3);tri=np.asarray(s['i'],dtype=int).reshape(-1,3)
  f.extend(tri+len(v));v.extend(points);offsets.append(len(v))
 return np.asarray(v),np.asarray(f,dtype=int),offsets
def world(v,m):return v@m[:3,:3].T+m[:3,3]
def combine(items):
 vv=[];ff=[];offset=0
 for v,f in items:
  ff.extend((f+offset).tolist());vv.extend(v.tolist());offset+=len(v)
 return BVHTree.FromPolygons(vv,ff,all_triangles=True)
data={row['path']:mesh_data(row) for row in r['rest_rows']}
keys=list(data)
editable=['Rig/Torso','Rig/Cowl','Rig/PaxMantle/AuthoredMesh']
maxcap=dict(zip(editable,[60,50,55]))
obj={}
for row in r['rest_rows']:
 k=row['path']; name='dawn_censer' if 'ClassWeapon' in k else k.split('/')[1]
 ir=next(a for v in q.values() for a in v if a['path']==name)
 assert not ir['skin'] and ir['position']==[0,0,0] and ir['rotation']==[0,0,0] and ir['scale']==[1,1,1],k
 ss=x['meshes'][row['mesh']];assert len(ir['surfaces'])==len(ss)
 for b,c,m in zip(ir['surfaces'],ss,row['mats']):
  assert all(b[key]==c[key] for key in ['v','n','i','uv']) and b['lod']==c['lod_levels'],(k,b['material'])
  assert b['material']==x['materials'][m]['name'] and not b['bone_array'] and not b['weight_array']
  assert not any(b['material_values'][key] for key in ['albedo_texture','normal_texture','roughness_texture'])
 v,f,offs=data[k]; o=bpy.data.objects['Lost Wayfarer / '+k+' mesh']
 cv=np.asarray([z.co[:] for z in o.data.vertices]); expected=v[:,[0,2,1]]*np.array([1,-1,1])
 assert cv.shape==expected.shape and np.max(np.abs(cv-expected))<2e-6,k
 # exact original coordinate ordering, independent source geometry
 obj[k]={'blender_object':o.name,'vertices':len(v),'triangles':len(f),'surface_count':len(ss),'surface_offsets':offs,
         'vertex_coordinate_sha256_f32le':hashlib.sha256(cv.astype('<f4').tobytes()).hexdigest(),
         'vertex_order_max_delta_m':float(np.max(np.abs(cv-expected))),
         'surfaces':[{'name':x['materials'][m]['name'],'triangles':len(s['i'])//3,'vertices':len(s['v']),'uv_vertices':len(s['uv']),'lod_levels':s['lod_levels'],'normal_material_baseline':x['materials'][m]} for s,m in zip(ss,row['mats'])]}
print('All eight actual native/stock import and Blender order identities passed',flush=True)
scene=[(world(v,matrix(row['xf'])),f) for row in r['context'] for v,f,_ in [mesh_data(row)] if len(f)]
context=combine(scene)
rest={row['path']:matrix(row['xf']) for row in r['rest_rows']}
root=matrix(r['root']); nodes={k:matrix(v) for k,v in r['rest_nodes'].items()}
def parent(k):
 if k=='Rig/Torso':return 'Rig'
 return '/'.join(k.split('/')[:2])
def parent_xf(n,k):
 return root@n['Rig'] if parent(k)=='Rig' else root@n['Rig']@n[parent(k)]
relative={k:np.linalg.inv(parent_xf(nodes,k))@rest[k] for k in keys}
def pose(p):
 n={k:matrix(v) for k,v in p['nodes'].items()};return {k:parent_xf(n,k)@relative[k] for k in keys}
poses=[rest]+[{row['path']:matrix(row['xf']) for row in r[k]} for k in ['original_rows','peak_rows']]+[pose(p) for p in r['idle']+r['ack']]
def nearest(bvh,pts):
 a=[]
 for p in pts:
  _,_,_,d=bvh.find_nearest(p);a.append(d if d is not None else 1e3)
 return np.asarray(a)
lower={k:np.full(len(data[k][1]),np.inf) for k in editable}
for i,p in enumerate(poses):
 w={k:world(data[k][0],p[k]) for k in keys}
 for k in editable:
  v=w[k];f=data[k][1];tri=v[f];ctr=tri.mean(axis=1)
  bvh=combine([(w[j],data[j][1]) for j in keys if j!=k])
  dv=np.minimum(nearest(bvh,v),nearest(context,v))
  dc=np.minimum(nearest(bvh,ctr),nearest(context,ctr))
  radii=np.linalg.norm(tri-ctr[:,None,:],axis=-1).max(axis=1)
  edges=np.linalg.norm(tri-tri[:,[1,2,0],:],axis=-1)
  corner_r=np.maximum(edges,edges[:,[2,0,1]])
  b=np.maximum(dc-radii,(dv[f]-corner_r).max(axis=1))
  lower[k]=np.minimum(lower[k],np.maximum(0,b))
 if i%40==0:print('pose',i,'/',len(poses),flush=True)
def stats(mm):return {'vertices':len(mm),'fixed':int((mm==0).sum()),'at_least_10mm':int((mm>=10).sum()),'at_least_25mm':int((mm>=25).sum()),'max_mm':int(mm.max())}
def floorcap(cap):return np.floor((cap+1e-10)*1000).astype(int)
for k,(v,f,offs) in data.items():
 cap=np.zeros(len(v))
 if k in editable:
  fc=np.minimum(maxcap[k]/1000,.45*np.maximum(0,lower[k]-.02))
  cap=np.full(len(v),maxcap[k]/1000);np.minimum.at(cap,f.ravel(),np.repeat(fc,3))
  # Original Cowl seam and base face/neck kept intact; shoulder mantle attachment and original
  # top band locked; preserve lower torso/pelvis and upper neck interface regardless of clearance.
  if k=='Rig/Cowl':cap[v[:,1]<1.79]=0
  elif k=='Rig/Torso':cap[(v[:,1]<.79)|(v[:,1]>1.60)]=0
  elif k=='Rig/PaxMantle/AuthoredMesh':cap[v[:,1]>-.14]=0
 groups=defaultdict(list)
 for i,pt in enumerate(v):groups[tuple(np.round(pt,6))].append(i)
 for g in groups.values():cap[g]=np.min(cap[g])
 before=floorcap(cap)
 # Zero existing overlapping nonadjacent triangle vertices + coincident partners. This
 # deliberately shuts down ambiguous woven intersections; does not guarantee no new ones.
 pairs=[]
 if k in editable:
  b=combine([(v,f)]);pv=[{tuple(np.round(v[i],6)) for i in row} for row in f]
  pairs=sorted({(a,z) for a,z in b.overlap(b) if a<z and not(pv[a]&pv[z])})
  if pairs:cap[np.unique(f[np.unique(np.asarray(pairs).ravel())].ravel())]=0
  for g in groups.values():cap[g]=np.min(cap[g])
 after=floorcap(cap)
 obj[k].update({'between_part_cap_stats':stats(before),'overlap_lock_stats':stats(after),'original_nonadjacent_overlap_pairs':len(pairs),
                'between_part_cap_mm':before.tolist(),'overlap_locked_cap_mm':after.tolist()})
 for i,s in enumerate(obj[k]['surfaces']):
  a,z=offs[i:i+2];s['between_part']=stats(before[a:z]);s['overlap_locked']=stats(after[a:z])
 print(k,stats(before),stats(after),'overlap',len(pairs),flush=True)
out={'status':'PREFLIGHT_ONLY_HOLD_NOT_AUTHORING_GRANT','decision':'DIR-20270102-0754-R43','role':'Lost Wayfarer existing PAX-style Cleric placeholder (not historical high-fidelity design)','anchor_m':r['root'][3],
     'source_blend_sha256':sha(Path(bpy.data.filepath)),'native_evidence_sha256':sha(native_path),'source_import_sha256':sha(import_path),'poses':len(poses),'context_meshes':len(scene),'context_triangles':sum(len(f) for _,f in scene),
     'rest_nodes':r['rest_nodes'],'right_censer_relative_to_parent':relative['Rig/ArmR/ClassWeapon/Asset/dawn_censer'].tolist(),'meshes':obj,
     'method':'Original indexed source/native import parity, sampled strict cross-part and context cap plus fixed joints/attachment regions, source overlap-pair vertex lock. Only torso/cowl/mantle screened. No guarantee of new self-intersection or continuous motion clearance; Art independently determines actual broad-region feasibility. Do not author/mount from this exploratory report.'}
out_path.write_text(json.dumps(out,separators=(',',':'))+'\n')
