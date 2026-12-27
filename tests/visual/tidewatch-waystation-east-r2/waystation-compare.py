"""Compare actual native samples by exact canonical mesh, material, transform, not transient node ID."""
from collections import Counter
from pathlib import Path
import sys,json,hashlib
a,b,o=map(Path,sys.argv[-3:]);a,b=[json.loads(x.read_text()) for x in (a,b)]
def h(x):return hashlib.sha256(json.dumps(x,sort_keys=True,separators=(',',':')).encode()).hexdigest()
def rows(d,skip=False):
 return Counter(h([d['mesh_shapes'][r['mesh']],[d['materials'].get(i,{}) for i in r['materials']],r['transform'],r['role']]) for r in d['fixtures'] if not (skip and r.get('waystation_asset')))
A=rows(a); B=rows(b,True)
new=[r for r in b['fixtures'] if r.get('waystation_asset')]
assert len(new)==23
assert b['ground']==a['ground'] and b['spawn']==a['spawn'] and sorted(b['labels'],key=lambda x:json.dumps(x,sort_keys=True))==sorted(a['labels'],key=lambda x:json.dumps(x,sort_keys=True))
for x,y in zip(a['cameras'],b['cameras']):
 for k in ['eye','focus','fov','far','name']:assert x[k]==y[k]
 assert len(x['hidden_covers'])==len(y['hidden_covers'])
removed=A-B;added=B-A
print('identical original fixture geometry + material + transform',sum((A&B).values()),'retired primitive pieces',sum(removed.values()),'unexpected unchanged candidate delta',sum(added.values()),'authored kit mounts',len(new))
assert sum(added.values())==0,'unexpected native changes outside exact kit'
report={'original_exact_unchanged_instances':sum((A&B).values()),'removed_original_primitive_meshes':sum(removed.values()),'new_kit_mounts':len(new),'native_labels_equal':True,'ground_grid_equal':True,'spawn_equal':True,'camera_rows_equal':len(a['cameras']),'camera_hidden_cover_counts_equal':True,'unchanged_geometries_count':len(A&B),'native_source_hashes_baseline':a['source'],'native_source_hashes_candidate':b['source'],'status':'PASS'}
o.write_text(json.dumps(report,indent=2)+'\n')
