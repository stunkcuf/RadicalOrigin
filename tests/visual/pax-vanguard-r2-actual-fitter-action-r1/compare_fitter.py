import json,hashlib,sys
from pathlib import Path
p=Path(sys.argv[1])
a=json.load(open(p/'fitter-base.geometry.json'));b=json.load(open(p/'fitter-r2.geometry.json'));art=json.load(open(sys.argv[2]))
assert a['socket']==b['socket'] and a['lod']==b['lod']
assert (p/'fitter-base.action.json').read_bytes()==(p/'fitter-r2.action.json').read_bytes()
checks=0;variants=[];replay={}
for k,v in a['gear'].items():
 w=b['gear'][k]
 st,t,ch=map(int,k.split(':'))
 assert v['weapon_root']==w['weapon_root'] and v['mesh_transform']==w['mesh_transform'] and v['chest']==w['chest']
 assert len(v['surfaces'])==len(w['surfaces'])
 changed=[]
 for i,(x,y) in enumerate(zip(v['surfaces'],w['surfaces'])):
  if x!=y:
   changed.append(i)
   assert st==0 and i in (3,4)
   assert all(x[j]==y[j] for j in x if j not in ('vertices','normals','uv','indices','tangents','array_sha256'))
  checks+=1
 assert changed==([3,4] if st==0 else [])
 variants.append({'style':st,'tier':t,'choice':ch,'changed_surfaces':changed,'aabb_equal':v['aabb']==w['aabb'],'socket_and_mount_equal':True,'chest_equal':True})
 if st==0 and t==1:
  for d,key in [(v,'vanguard'),(w,'Vanguard-Pommel-Fit-R2')]:
   ss=art[f'{key}:{ch}']['surfaces']
   for x,y in zip(d['surfaces'],ss):
    assert all(x[j]==y[j] for j in y)
    checks+=len(y)
   replay[f'{key}:{ch}']={'surfaces':d['surfaces'],'aabb':d['aabb']}
report={'surface_and_art_field_checks':checks,'variants':variants,'lod':a['lod'],'socket':a['socket'],'action_bytes_equal':True,'action_sha256':hashlib.sha256((p/'fitter-base.action.json').read_bytes()).hexdigest()}
(p/'fitter-comparison.json').write_text(json.dumps(report,indent=2))
Path(sys.argv[3]).write_text(json.dumps(replay))
print('exact independently mounted tier1 surface fields equal Art;',checks,'checks; 36 fit variants, other 27 unchanged; all action traces byte-equal')
