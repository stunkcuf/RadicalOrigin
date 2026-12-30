"""Extract exact R14 fixture contracts; source diagnostic only, not gameplay video."""
import hashlib,json,math,sys
from pathlib import Path
root=Path(sys.argv[1])
out=Path(sys.argv[2])
summ={}
def sha(f):return hashlib.sha256(f.read_bytes()).hexdigest()
def yaw_delta(a,b):return math.degrees((b-a+math.pi)%(2*math.pi)-math.pi)
def sample(x):
 return {k:x[k] for k in ('tick','sub','serial','action','p','yaw','display','display_yaw','input','authority_move','target_hp','target_distance_authority','target_distance_display','clip','clip_phase','clip_length','pose_elapsed','pose_duration','pose_skill','pose_serial','speed','using_receipt','actual_bottom20mm_skin_vertices')}
for case in ('continuation','stop','interrupt'):
 path=root/f'report-{case}.json'
 p=json.loads(path.read_bytes())
 assert not p['failures'] and p['cold_v17']
 initial=root/'joint-only'/path.name
 q=json.loads(initial.read_bytes()) if initial.exists() else None
 if q:
  assert p['events']==q['events'] and p['rig']==q['rig'] and len(p['rows'])==len(q['rows'])
  for a,b in zip(p['rows'],q['rows']):
   assert {k:v for k,v in a.items() if k!='actual_bottom20mm_skin_vertices'}==b
 assert all(r['actual_bottom20mm_skin_vertices']['candidate_counts_LR']==[631,630] for r in p['rows'])
 rsummary={}
 for id in [1,2]:
  rows=[r for r in p['rows'] if r['id']==id]
  pred=[r for r in rows if r['stage']=='predecessor'][-1]
  assert len(pred['predecessor_full_local_pose'])==56
  first=next(r for r in rows if r['serial']==1)
  second=next(r for r in rows if r['tick']==first['tick']+1)
  active=[r for r in rows if r['serial']==1 and r['pose_elapsed']<.59]
  terminal=next(r for r in rows if (r['serial']==2 if case=='interrupt' else r['serial']==1 and r['pose_elapsed']>=.59))
  end=rows[-1]
  assert first['action']==1 and first['target_hp']==166 and end['clip']=='Idle'
  assert terminal['serial']==2 and terminal['action']==4 if case=='interrupt' else terminal['serial']==1 and terminal['pose_elapsed']==.59
  if case=='continuation':assert all(math.hypot(*r['input'])>.99 for r in active)
  if case=='stop':assert all(math.hypot(*r['input'])<.001 for r in active if r['tick']>=28)
  contacts=[r['actual_bottom20mm_skin_vertices'] for r in active]
  rsummary[str(id)]={
   'predecessor':sample(pred),'first_basic':sample(first),'next_authority_tick':sample(second),
   'authority_yaw_change_degrees':yaw_delta(first['yaw'],second['yaw']),
   'display_yaw_change_first_sample_degrees':yaw_delta(first['display_yaw'],second['display_yaw']),
   'basic_source_samples_before_recovery_or_interrupt':len(active),
   'source_last_preterminal':sample(active[-1]),'terminal':sample(terminal),
   'authority_travel_hit_to_terminal_m':math.dist(first['p'],terminal['p']),
   'target_distance_range_during_basic_m':[min(r['target_distance_authority'] for r in active),max(r['target_distance_authority'] for r in active)],
   'LR_lowest_sole_gap_m_range':[[min(c['min_gap_LR'][i] for c in contacts),max(c['min_gap_LR'][i] for c in contacts)]for i in range(2)],
   'samples_with_any_bottom_vertex_within_2cm':sum(any(c['within_2cm_LR']) for c in contacts),
   'samples_with_any_bottom_vertex_below_minus_2cm':sum(any(c['below_minus_2cm_LR']) for c in contacts),
   'idle':sample(end)}
 summ[case]={'raw_json_sha256':sha(path),'raw_bytes':path.stat().st_size,'raw_samples':len(p['rows']),'cold_v17':p['cold_v17'],'sole_probe_invariance_against_first_run':q is not None,'rig':p['rig'],'events':p['events'],'actors':rsummary}
out.write_text(json.dumps({'scope':'exact source-time seeded authority and local-recipient compact-wire display; actual bottom20mm original skin vertices evaluated under stock modifier, not physics sole-contact solver, not target real-time graphics/WAN', 'cases':summ},indent=2)+'\n')
for case,d in summ.items():
 print(case,d['raw_samples'],d['raw_json_sha256'])
 for id,r in d['actors'].items():
  print(id,'yaw deg',round(r['authority_yaw_change_degrees'],3),'travel',round(r['authority_travel_hit_to_terminal_m'],4),'separation',r['target_distance_range_during_basic_m'],'contact',r['samples_with_any_bottom_vertex_within_2cm'],'/',r['basic_source_samples_before_recovery_or_interrupt'],'minmax',r['LR_lowest_sole_gap_m_range'],'below',r['samples_with_any_bottom_vertex_below_minus_2cm'])
