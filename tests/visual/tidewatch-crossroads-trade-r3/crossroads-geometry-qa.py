"""Check exact native CPU source rows/mesh arrays. Not GPU readback.
Arguments: native-qa.json native-context.json macro-native.json
"""
import json,math,sys
from pathlib import Path
qa,context,macro=[json.load(open(p)) for p in sys.argv[1:4]]
paths=[(14,24),(26,24),(82,17),(134,24),(188,24),(188,46)]
def seg(p,a,b):
 dx=b[0]-a[0];dz=b[1]-a[1];t=max(0,min(1,((p[0]-a[0])*dx+(p[1]-a[1])*dz)/(dx*dx+dz*dz)))
 return math.hypot(p[0]-a[0]-t*dx,p[1]-a[1]-t*dz)
roots={tuple(p) for p in qa['unique_new_roots']};recovered=set()
checks=[]
clearances=[];heights=[];macro_d=[];vertex_counts=[];old_equal=[]
for cam in context['cameras']:
 # exact source rows, compare stable tuples independent of Resource object IDs
 def identity(r):return (tuple(r['p']),r['kind'],r['scale'],r['angle'],tuple(r['color']))
 before={identity(r) for r in cam['baseline']};after={identity(r) for r in cam['candidate']}
 old_equal.append(before<=after)
 for row in cam['candidate']:
  p=tuple(row['p'])
  if p not in roots:continue
  recovered.add(p)
  mesh=context['meshes'][row['mesh']]
  vs=mesh['vertices'];radius=max(math.hypot(v[0],v[2]) for v in vs)*row['scale']
  # Actual shader max horizontal deformation .042/.025 object-space,
  # multiplied by scale. Conservative wind-padded bounding circle.
  wind=math.hypot(.042,.025)*row['scale'] if row['kind']!=2 else 0
  clearance=min(seg((p[0],p[2]),a,b) for a,b in zip(paths,paths[1:]))-radius-wind
  clearances.append(clearance)
  heights.append(max(v[1] for v in vs)*row['scale']-.045)
  macro_d.append(min(math.hypot(p[0]-m['root'][0],p[2]-m['root'][2]) for m in macro['roots']))
  vertex_counts.append(len(vs))
checks += [all(old_equal),recovered==roots,min(clearances)>8.,max(heights)<.75,qa['checks']>0,not qa['failures']]
result={'status':'PASS' if all(checks) else 'FAIL','source_rows_unchanged_all_cameras':all(old_equal),'unique_roots':len(roots),'observed_unique_roots_in_69m_context_rows':len(recovered),'minimum_wind_padded_distance_from_authored_centerline_m':min(clearances),'maximum_new_visible_height_above_surface_m':max(heights),'nearest_retained_macro_tree_center_m':min(macro_d),'native_uv2_geometry_sha256':qa['geometry_sha256'],'max_potential_additional_triangles':max(c['triangles'][1]-c['triangles'][0] for c in qa['cameras']),'max_native_groups':max(c['groups'][1] for c in qa['cameras']),'native_checks':qa['checks'],'checks':len(checks),'caveat':'Source rows + exact imported mesh arrays. No frame-time, actual terrain lighting, GPU wind or visual contact test.'}
print(json.dumps(result,indent=2));assert all(checks)
