import json,sys,hashlib,pathlib,numpy as np
p=json.load(open(sys.argv[1])); src=json.load(open(sys.argv[2])); out={k:p[k] for k in ['scope','actor','label','label_transform','actor_colliders','candidate_meshes','stock_meshes','binds','stock_restore','transitions','fails']}
out['stock_lineage_local_transform_max_error']=max(float(np.max(np.abs(np.array(x['local'])-np.array(y['relative_transform'])))) for x,y in zip(p['stock_meshes'],src['meshes']))
a=np.array([x['rig'][3] for x in p['stock_idle']]);out['stock_rig_translation_min_max']=[a.min(axis=0).tolist(),a.max(axis=0).tolist()];out['stock_actor_label_same_all']=all(x['plate_visible'] and x['actor_same'] and x['plate_same'] for x in p['stock_idle']);out['context_counts']={g:sum(x['group']==g for x in p['context']) for g in ['shelter','forge']};out['clip_bounds']={}
for c in sorted(set(x['clip'] for x in p['samples'])):
 rows=[x for x in p['samples'] if x['clip']==c];bounds=np.array([x['bounds'] for x in rows]);dmin=(float('inf'),None);n=0
 for obj in p['context']:
  a=np.array(obj['world_box'])
  for row in rows:
   for part,q in row['parts'].items():
    q=np.array(q);d=float(np.linalg.norm(np.maximum(np.maximum(a[0]-q[1],q[0]-a[1]),0)))
    if d<dmin[0]:dmin=(d,[obj['group'],obj['path'],row['t'],part])
    if np.all(np.minimum(a[1],q[1])-np.maximum(a[0],q[0])>0.00001):n+=1
 out['clip_bounds'][c]={'samples':len(rows),'swept_world_box':[bounds[:,0].min(axis=0).tolist(),bounds[:,1].max(axis=0).tolist()],'minimum_context_aabb_distance_m':dmin,'positive_box_overlaps':n,'rest_bounds':rows[0]['bounds'],'final_bounds':rows[-1]['bounds']}
out['raw_sha256']=hashlib.sha256(pathlib.Path(sys.argv[1]).read_bytes()).hexdigest();print(json.dumps(out,indent=2))
