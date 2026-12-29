"""Compare fresh headless fixed-step source traces. Never a video/FPS test."""
from pathlib import Path
import json, statistics, math, hashlib, sys
a,b=[json.load(open(p)) for p in sys.argv[1:3]]
A,B=a['rows'],b['rows']
assert not a['failures'] and not b['failures']
assert len(A)==len(B)>0
keys=['stage','tick','sub','id','local','p','yaw','hp','action','serial','basic','power','atlas','display','display_yaw','display_step_speed','dodge_active','dodge_reason','rig_bones','rig_meshes','pose_skill','pose_duration','pose_elapsed']
diff={k:sum(x[k]!=y[k] for x,y in zip(A,B)) for k in keys}
assert not any(diff.values()),diff
assert a['events'][:-1]==b['events']
def stats(values):
 return dict(min=min(values),max=max(values),median=statistics.median(values),span=max(values)-min(values))
def stages(rows,name,id):
 return [r for r in rows if r['stage']==name and r['id']==id]
directions={}
for s in ['fresh_'+s for s in ['W','S','A','D','WA','SD','WD','SA']]+['atlas_W','atlas_S','target_A']:
 directions[s]={}
 for id in [1,2]:
  x=stages(A,s,id);y=stages(B,s,id)
  assert len(x)==len(y)==195
  # exclude first 1 second, and first stationary/other fixture cases.
  steady=[r for r in x if r['index']>=20]; old=[r for r in y if r['index']>=20]
  last=x[-1]
  d={'seconds':len(x)/60,'distance_between_first_last_receipts_m':math.dist(x[0]['p'],last['p']),'end_yaw':last['yaw'],'receipt_speed':stats([r['accepted_speed'] for r in steady]),'alignment':stats([r['alignment'] for r in steady]),'receipt_used':sum(r['using_receipt'] for r in steady),'steady_count':len(steady),'candidate_rate':stats([r['rate'] for r in steady]),'legacy_rate':stats([r['rate'] for r in old]),'candidate_clip':sorted(set(r['clip'] for r in steady)),'legacy_clip':sorted(set(r['clip'] for r in old))}
  # Peer deliberately idle during the selected target move.
  if s!='target_A' or id==1:
   assert all(r['family']=='forward' and r['using_receipt'] for r in steady),(s,id)
  directions[s][str(id)]=d
stop={}
for s in ['fresh_stop_'+s for s in ['W','S','A','D','WA','SD','WD','SA']]+['atlas_stop','atlas_stop2','target_stop','turn_stop']:
 stop[s]={}
 for id in [1,2]:
  x=stages(A,s,id)
  stop[s][str(id)]={'seconds':len(x)/60,'end_clip':x[-1]['clip'],'end_speed':x[-1]['speed'],'end_family':x[-1]['family'],'end_accepted_speed':x[-1]['accepted_speed']}
  assert x[-1]['family']=='idle' and x[-1]['clip']=='Idle'
actions={}
for s,id in [('local_basic_complete',1),('remote_basic_complete',2),('moving_basic',1),('accepted_dodge_and_recovery',1)]:
 x=stages(A,s,id);y=stages(B,s,id)
 act=[r for r in x if r['pose_duration']>0 and r['pose_elapsed']<r['pose_duration']]
 assert act and not any(r['using_receipt'] for r in act)
 actions[s]={'seconds':len(x)/60,'first_receipt':x[0],'end':x[-1],'active_pose_duration':max(r['pose_duration'] for r in act),'active_subframes':len(act),'legacy_action_rows_same':all((r['pose_skill'],r['pose_duration'],r['pose_elapsed'])==(o['pose_skill'],o['pose_duration'],o['pose_elapsed']) for r,o in zip(x,y))}
guard={s:[{k:r[k] for k in ['tick','sub','id','valid','reason','using_receipt','family','accepted_speed']} for r in A if r['stage']==s and r['sub']==0] for s in ['gap_guard','gap_recover']}
out=dict(scope=a['scope'],baseline={'avatar_sha':b['avatar_sha'],'runtime_sha':b['runtime_sha']},candidate={'avatar_sha':a['avatar_sha'],'runtime_sha':a['runtime_sha']},rows=len(A),matching_columns=diff,matching_events=True,directions=directions,stops=stop,actions=actions,guard=guard,events=a['events'],trace_sha256={str(k):hashlib.sha256(Path(k).read_bytes()).hexdigest() for k in sys.argv[1:3]})
print(json.dumps(out,indent=2))
