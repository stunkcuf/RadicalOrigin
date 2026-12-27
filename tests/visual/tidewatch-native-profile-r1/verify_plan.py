#!/usr/bin/env python3
import gzip,json,hashlib,pathlib,sys
sample,reach,plan=map(pathlib.Path,sys.argv[1:4])
s=json.load(gzip.open(sample));d=json.load(open(plan))
g={(v['p'][0],v['p'][2]):v for v in s['ground']}
for v in d['plans']:
 errors=[abs(g[tuple(n['xz'])]['p'][1]-n['before_y']) for n in v['nodes']]
 norms=[max(abs(a-b) for a,b in zip(g[tuple(n['xz'])]['normal'],n['before_normal'])) for n in v['nodes']]
 color=[max(abs(a-b) for a,b in zip(g[tuple(n['xz'])]['color'],n['before_color'])) for n in v['nodes']]
 print(v['id'],len(v['nodes']),max(errors),max(norms),max(color),max(n['road_weight'] for n in v['nodes']))
 assert max(errors)<1e-5 and max(norms)<1e-5 and max(color)<1e-5
 assert max(n['road_weight'] for n in v['nodes'])<1e-6
 v['R3_context_baseline_max_height_error_m']=max(errors)
 v['R3_context_baseline_max_normal_component_error']=max(norms)
 v['R3_context_baseline_max_color_component_error']=max(color)
d['R3_context_sample_sha256']=hashlib.sha256(sample.read_bytes()).hexdigest()
d['source_reach_sha256']=hashlib.sha256(reach.read_bytes()).hexdigest()
plan.write_text(json.dumps(d,indent=2))
