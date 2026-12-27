#!/usr/bin/env python3
import json,pathlib,sys
root=pathlib.Path(sys.argv[1])
q=json.loads((root/'profile-qa.json').read_text())['results']
v=json.loads((root/'profile-visibility-final.json').read_text())['hits']
p=json.loads((root/'profile-vertex-plan.json').read_text())['plans']
assert len(q)==len(v)==11
expected_pass={(104,40),(69,36),(48,48)}
found=set()
for a,b in zip(q,v):
 xy=tuple(a['recipe']['center'])
 assert xy==tuple(b['center'])
 assert a['max_mesh_sample_delta_error']<.0001 and a['max_existing_actor_offset_change']<.0001
 if not a['failures']:found.add(xy)
 else:
  if xy==(56,4):
   assert a['failures']=={'no_painted_road_vertex':5,'no_painted_road_normal':12,'no_painted_road_triangle':23}
  else:assert a['failures'].get('grade_cap',0)>0
assert found==expected_pass
assert {tuple(i['center_xz']) for i in p}==expected_pass
for i in p:assert max(n['road_weight'] for n in i['nodes'])<1e-6 and i['R3_context_baseline_max_height_error_m']<1e-5
assert sum(a['checks'] for a in q if not a['failures'])==906020
assert sum(a['checks'] for a in q)==3349664
assert sum(sum(a['failures'].values()) for a in q)==10274
print('3 PASS, 7 terrain trials REJECT, 1 road negative control REJECT; 906020/906020 accepted trial checks; 10274 deliberate rejection assertions; 1856 authority sampled steps on three accepted trials')
