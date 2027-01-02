"""Join independent Dev cap and Art's exact protected island selectors, original native triangle order.
No model editing and no authoring grant.
"""
import sys,json,gzip,hashlib
from pathlib import Path
import numpy as np
dev,art,native,out=map(Path,sys.argv[1:]);p=json.loads(dev.read_text());a=json.loads(art.read_text());x=json.load(gzip.open(native));r=x['roles'][0]
assert p['native_evidence_sha256']==a['source']['native_evidence_sha256']==hashlib.sha256(native.read_bytes()).hexdigest()
assert p['source_blend_sha256']==a['source']['editable_sha256']
result=[]
for row in r['rest_rows']:
 k=row['path'];d=p['meshes'][k];s=a['meshes'][k]
 assert d['vertices']==s['vertices']
 if 'islands' not in s:continue
 vs=[];fs=[];slots=[]
 for i,ss in enumerate(x['meshes'][row['mesh']]):
  f=np.array(ss['i']).reshape(-1,3);v=np.array(ss['v']);fs.extend(f+len(vs));vs.extend(v);slots.extend([i]*len(f))
 v=np.array(vs);f=np.array(fs);slots=np.array(slots)
 assert len(v)==d['vertices'] and len(f)==d['triangles']
 mm=np.array(d['overlap_locked_cap_mm']); protected=set(s['protected_group_vertex_indices'])
 for region in s['islands']:
  ids=np.array(region['source_triangle_indices']);vs=sorted(set(f[ids].ravel().tolist()));assert vs==region['source_vertex_indices']
  assert (slots[ids]==region['material_slot']).all()
  aa,bb,cc=v[f[ids,0]],v[f[ids,1]],v[f[ids,2]]
  area=np.linalg.norm(np.cross(bb-aa,cc-aa),axis=1)/2
  assert abs(area.sum()-region['area_m2'])<1e-8
  screened=set(region['clear_10mm']['screened_vertex_indices']);eligible={i for i in vs if mm[i]>=10 and i in screened and i not in protected}
  valid=np.array([set(f[i]).issubset(eligible) for i in ids])
  if region['area_m2']>=.1:
   result.append({'mesh':k,'material':region['material'],'original_area_m2':float(area.sum()),'vertices':len(vs),
    'Art_locked_groups':region['locked_groups'],'Art_groups':region['unique_groups'],
    'Dev_cap_at_least_10mm_vertices':int((mm[vs]>=10).sum()),
    'joint_eligible_vertices':len(eligible),'joint_fully_eligible_triangles':int(valid.sum()),
    'joint_fully_eligible_area_m2':float(area[valid].sum())})
report={'status':'HOLD — both independent screens reject primary shell within current same-topology scope','native_evidence_sha256':p['native_evidence_sha256'],'source_blend_sha256':p['source_blend_sha256'],'dev_preflight_sha256':hashlib.sha256(dev.read_bytes()).hexdigest(),'art_screen_sha256':hashlib.sha256(art.read_bytes()).hexdigest(),'regions_at_least_0_1m2':result,'scope':'Exact selected indexed triangles/vertices, joint >=10mm radius and Art protected/screened vertices; not authoring or clearance guarantee. Region area diagnostic, not image or gameplay quality measure.'}
out.write_text(json.dumps(report,indent=2)+'\n');print(json.dumps(report,indent=2))
