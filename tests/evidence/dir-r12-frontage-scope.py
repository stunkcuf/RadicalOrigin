import json,math,numpy as np
p=json.load(open('recovery68/out/scatter.json')); t=p['batches'][0]; c=p['batches'][1]
pos=np.array([x['transform'][3] for x in t]); crown=np.array([x['transform'][3] for x in c]); route=np.array([x['p'] for x in json.load(open('recovery66/out/native.json'))['route_points']])[:,[0,2]]
plan=json.load(open('recovery66/inspection/tidewatch_approach_r1/qa/placement-plan.json'))
groups=[x for x in plan['trees'] if x['id']!='A02']; target=np.array([g['proposed_root_xyz'] for g in groups])[:,[0,2]]
def match(i):
 a=np.array(t[i]['transform']); o=a[3]; h=np.linalg.norm(a[1]); scale=h/5.8 if abs(np.linalg.norm(a[0])/h-.43/5.8)<1e-5 else h/4.6
 if abs(np.linalg.norm(a[0])/h-.43/5.8)<1e-5: up=2.6; step=1.22
 else:up=2;step=.72
 root=o-np.array([0,up*scale,0])
 ids=[]; errs=[]
 for j in range(3):
  expected=root+np.array([math.cos(j*2),4.4+j*step,math.sin(j*2)])*scale
  err=np.linalg.norm(crown-expected,axis=1); k=int(err.argmin()); errs.append(float(err[k]));ids.append(k)
 return ids,max(errs),root
for g in groups:
 i=g['source_trunk']; ids,err,root=match(i)
 print(g['id'],i,ids,err,'expected',[x['source_instance_id'] for x in g['parts'][1:]])
# list candidates in same broad rear landscape with nearest-tree redundancy
for i,o in enumerate(pos):
 x,y,z=o
 if not (100<x<250 and 70<z<145) or i in [223,548,114,249,880,882]:continue
 ids,err,root=match(i)
 if err>.002:continue
 droute=float(np.min(np.linalg.norm(route-o[[0,2]],axis=1))); dt=float(np.min(np.linalg.norm(target-o[[0,2]],axis=1))); dd=np.linalg.norm(pos[:,[0,2]]-o[[0,2]],axis=1);dd[i]=1e6;n=int(dd.argmin())
 if droute<22 or dt<9 or dd[n]>13:continue
 print('candidate',i,'root',np.round(root,3).tolist(),'crowns',ids,'nearest',n,round(dd[n],2),'route',round(droute,2),'target',round(dt,2))
import hashlib
# Select complete distinct stock donor groups in the same rear Windreach band.
# Nearest stock tree remains; no source exemplar is consumed.
donor_ids=[241,266,356,485,557,422,505]
preserve={223,548,824,114,249,880,882,5,11,69,93,95}
assert not set(donor_ids)&preserve
rows=[]
for g,i in zip(groups,donor_ids):
 ids,err,root=match(i); assert err<.002
 dest=np.array(g['proposed_root_xyz'])
 exact_src=[g['source_trunk']]+[a['source_instance_id'] for a in g['parts'][1:]]
 slots=[i]+ids
 parts=[]
 for j,(src,slot,old) in enumerate(zip(exact_src,slots,g['parts'])):
  k=0 if j==0 else 1
  raw=p['batches'][k][src]
  original=p['batches'][k][slot]
  native_transform=np.array(raw['transform'])
  assert np.max(np.abs(native_transform-np.array(old['source_transform'])))<1e-4
  desired=np.array(old['proposed_world_transform'])
  assert np.max(np.abs(desired[:3]-native_transform[:3]))<1e-4
  parts.append(dict(batch=k,slot=slot,exemplar_slot=src,old_transform=original['transform'],old_rgba=original['rgba'],proposed_transform=desired.tolist(),proposed_rgba=raw['rgba'],triangles=72))
 remaining=[int(j) for j in range(len(t)) if j not in donor_ids]
 dd=np.linalg.norm(pos[remaining][:,[0,2]]-root[[0,2]],axis=1)
 n=remaining[int(dd.argmin())]
 rows.append(dict(group=g['id'],donor_trunk=i,donor_root=root.tolist(),retained_neighbor=n,retained_neighbor_distance_m=float(dd.min()),donor_route_center_distance_m=float(np.min(np.linalg.norm(route-root[[0,2]],axis=1))),destination=dest.tolist(),offset_from_donor=(dest-root).tolist(),proposed_bounds=g['world_bounds'],parts=parts))
assert len({(x['batch'],x['slot']) for row in rows for x in row['parts']})==28
out=dict(scope='R12 source-only bounded same-cost donor slot contract; no mount, observed native source setter data, not runtime/visual/clearance acceptance',plan_sha256=hashlib.sha256(open('recovery66/inspection/tidewatch_approach_r1/qa/placement-plan.json','rb').read()).hexdigest(),scatter_source_sha256=p['source_sha256'],scatter_counts=p['counts'],ceiling={'architecture_triangles_near':183518,'architecture_triangles_far':60710,'architecture_surfaces_each':131,'stock_trunk_instances':907,'stock_canopy_instances':2718,'stock_trunk_canopy_triangles':(907+2718)*72,'old_slots_removed':28,'replacement_slots':28,'triangles_removed':2016,'triangles_replaced':2016,'net_triangles_each':0,'net_batch_surfaces':0,'new_textures':0},preserve_trunk_ids=sorted(preserve),rows=rows)
json.dump(out,open('recovery68/out/same-cost-plan.json','w'),indent=2)
for r in rows: print(r['group'],r['donor_trunk'],r['parts'][1]['slot'],r['parts'][2]['slot'],r['parts'][3]['slot'],'old',np.round(r['donor_root'],3),'new',np.round(r['destination'],3),'retained',r['retained_neighbor'],round(r['retained_neighbor_distance_m'],2))
