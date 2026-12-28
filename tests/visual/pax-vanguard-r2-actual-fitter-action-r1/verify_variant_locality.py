import json,sys,collections,itertools
from scipy.sparse import csr_matrix
from scipy.sparse.csgraph import maximum_bipartite_matching
from pathlib import Path
import numpy as np
from scipy.spatial import cKDTree
p=Path(sys.argv[1]);sys.path.insert(0,str(Path(__file__).parent/'pax7/src'));from grip_shape import shape
base=json.load(open(p/'fitter-base.geometry.json'))['gear'];r2=json.load(open(p/'fitter-r2.geometry.json'))['gear']
out=[]
for tier in range(3):
 for choice in range(3):
  key=f'0:{tier}:{choice}'
  for i in (3,4):
   a=base[key]['surfaces'][i];b=r2[key]['surfaces'][i]
   v=np.array(a['vertices']); e=shape(a,'flange',.15,0)
   av=np.column_stack([e,np.array(a['uv'])]);bv=np.column_stack([b['vertices'],b['uv']])
   d,ix=cKDTree(av).query(bv,p=np.inf)
   r,ri=cKDTree(bv).query(av,p=np.inf)
   assert d.max()<8e-6 and r.max()<8e-6 and len(av)==len(bv)
   # Compare actual indexed triangle corner geometry and UV in canonical expected position space.
   # Weld *identical* canonical coordinates first (duplicated vertices at flat-normal seams).
   _,canon=np.unique(av,axis=0,return_inverse=True)
   aa=collections.Counter(tuple(sorted(canon[t])) for t in np.array(a['indices']).reshape(-1,3))
   bb=collections.Counter(tuple(sorted(canon[ix[t]])) for t in np.array(b['indices']).reshape(-1,3))
   topology_diff=sum((aa-bb).values())+sum((bb-aa).values())
   af=av[np.array(a['indices']).reshape(-1,3)];bf=bv[np.array(b['indices']).reshape(-1,3)]
   centers=cKDTree(af.mean(axis=1)); pairs=[]; tolerance=8e-6
   for j,face in enumerate(bf):
    for k in centers.query_ball_point(face.mean(axis=0),tolerance,p=np.inf):
     # Orientation-preserving cyclic rotations only, not reversed triangles.
     if min(np.max(abs(face-np.roll(af[k],shift,axis=0))) for shift in range(3))<tolerance:pairs.append((j,k))
   rr,cc=zip(*pairs)
   match=maximum_bipartite_matching(csr_matrix((np.ones(len(rr)),(rr,cc)),shape=(len(bf),len(af))),perm_type='column')
   matched=int(np.count_nonzero(match>=0))
   assert matched==len(af)==len(bf),(key,i,matched,len(af),len(bf))
   changed=np.linalg.norm(e-v,axis=1)>1e-9
   assert np.all(v[changed,1]<-.084)
   out.append({'tier':tier,'choice':choice,'surface':i,'vertex_count':len(v),'triangles':len(a['indices'])//3,'max_forward_error_um':float(d.max()*1e6),'max_reverse_error_um':float(r.max()*1e6),'max_expected_displacement_mm':float(np.max(np.linalg.norm(e-v,axis=1))*1000),'expected_changed_vertices':int(changed.sum()),'expected_unchanged_y':bool(np.array_equal(e[:,1],v[:,1])),'exact_coordinate_weld_multiset_diff':topology_diff,'oriented_faces_bijectively_matched_within_8um':matched})
(p/'variant-locality.json').write_text(json.dumps(out,indent=2))
print('18 revised variant surfaces; maximum position/UV error um',max(max(x['max_forward_error_um'],x['max_reverse_error_um']) for x in out),'corner multiset differences',sum(x['exact_coordinate_weld_multiset_diff'] for x in out),'; oriented faces tolerance matched',sum(x['oriented_faces_bijectively_matched_within_8um'] for x in out))
