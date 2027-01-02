"""Post-process Wayfarer indexed cap preflight; no source changes."""
import sys,json,gzip,collections,numpy as np
p,native=sys.argv[1:3];q=json.load(open(p));x=json.load(gzip.open(native));r=x['roles'][0]
for row in r['rest_rows']:
 k=row['path'];m=q['meshes'][k];ss=x['meshes'][row['mesh']]
 if k not in ['Rig/Torso','Rig/Cowl','Rig/PaxMantle/AuthoredMesh']:continue
 for i,s in enumerate(ss):
  off=m['surface_offsets'][i];end=m['surface_offsets'][i+1]
  mm=np.array(m['overlap_locked_cap_mm'][off:end]);v=np.array(s['v']);f=np.array(s['i']).reshape(-1,3)
  p0,p1,p2=v[f[:,0]],v[f[:,1]],v[f[:,2]]
  areas=np.linalg.norm(np.cross(p1-p0,p2-p0),axis=1)/2
  fully=(mm[f]>=10).all(axis=1);partially=(mm[f]>=10).any(axis=1)
  graph=collections.defaultdict(set)
  for idx in np.where(fully)[0]:
   for vi in f[idx]:graph[tuple(np.round(v[vi],6))].add(int(idx))
  remaining=set(map(int,np.where(fully)[0]));islands=[]
  while remaining:
   stack=[remaining.pop()];component=set(stack)
   while stack:
    t=stack.pop()
    for vi in f[t]:
     for a in graph[tuple(np.round(v[vi],6))]&remaining:
      remaining.remove(a);component.add(a);stack.append(a)
   islands.append(float(areas[list(component)].sum()))
  total=float(areas.sum())
  m['surfaces'][i]['overlap_locked_area_diagnostic']={
   'total_surface_m2':total,'fully_eligible_10mm_m2':float(areas[fully].sum()),
   'partially_eligible_10mm_m2':float(areas[partially].sum()),
   'largest_full_eligible_component_m2':max(islands,default=0),
   'fully_eligible_components':len(islands)}
open(p,'w').write(json.dumps(q,separators=(',',':'))+'\n')
