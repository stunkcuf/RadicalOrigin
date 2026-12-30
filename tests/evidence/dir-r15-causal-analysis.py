from pathlib import Path
import json,hashlib
R=Path(__file__).resolve().parent
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def summary_row(r):
 return {'tick':r['authority_tick'],'label':r['label'],'source_time':r['source_time'],'renderer_clock':r['render_clock'],'command_seq':r['client_seq'],'sent_tick':r['sent_tick'],'world_hp':r['world']['hp'],'display_snapshot_hp':r['frame']['hp'],'world_local':r['world']['1'],'world_peer':r['world']['2'],'snapshot_local':r['frame']['1'],'snapshot_peer':r['frame']['2'],'local_pose':r['local_pose'],'peer_pose':r['peer_pose'],'controller':r['controller'],'private_report':r['private_report'],'notice':r['combat_notice'],'fx_events':r['fx_events'],'extra':r['extra']}
out={'decision':'DIR-20261230-0450-R15','parent_head':'8bcc186ed2d01edf9afbcb2d8c82883768d96937','scope':'Exact frozen 3257 bridge/embedded compiled flow and six graphics packs, R13 source runtime/avatar/held driver code loaded for stock comparison only, no held AnimationLibrary. Isolated actual local authority, real local input and queue, peer compact encode/decode; explicit 20Hz source authority and 60Hz fixed display callbacks, 64x64 headless. No network transport timing, physical native/GPU/WAN/render acceptance.', 'cases':[]}
for p in sorted((R/'result').glob('*/*.json')):
 d=json.loads(p.read_text());assert not d['failures'] and d['cold_v17']
 rows=d['rows'];first=lambda label,tick=None:next(r for r in rows if r['label']==label and (tick is None or r['authority_tick']==tick))
 pre=first('before first key press'); sent=first('after local input/real send_action'); peer=first('after peer authority queue')
 assert pre['world']['hp']==sent['world']['hp']==peer['world']['hp']==222
 assert not pre['world']['1']['queued'] and not pre['world']['2']['queued']
 assert sent['world']['1']['queued'] and not sent['world']['2']['queued'] and peer['world']['2']['queued']
 assert all(r['world']['1']['action_id']==r['world']['2']['action_id']==0 for r in [pre,sent,peer])
 assert all(r['local_pose']['pose_serial']==r['peer_pose']['pose_serial']==-1 and not r['fx_events'] for r in [pre,sent,peer])
 enc=first('encoded both recipients',26)
 assert enc['world']['hp']==166 and enc['frame']['hp']==222
 for id_ in ['recipient1','recipient2']:
  assert enc['extra'][id_]['hp']==166 and enc['extra'][id_]['1']['action_id']==enc['extra'][id_]['2']['action_id']==1
 for id_ in ['local_receipts','peer_receipts']:
  packet=enc['extra'][id_][0];assert packet['decoded']['result']==0 and packet['decoded']['damage']==28 and packet['wire']==[370242,0,1,1,0,280,1,0]
 ss=first('snapshot delivered (before render)',26); assert ss['frame']['hp']==166 and not ss['fx_events']
 draw=next(r for r in rows if r['authority_tick']==26 and r['label']=='rendered' and r['extra']['sub']==0)
 assert draw['local_pose']['pose_serial']==draw['peer_pose']['pose_serial']==1 and {x['actor'] for x in draw['fx_events']}=={1,2}
 assert all(x['serial']==1 and x['action']==1 for x in draw['fx_events'])
 if d['case']=='snapshot_first':
  assert not draw['private_report'] and not draw['combat_notice']
  rr=first('private report delivered after snapshot first render',26)
 else:
  rr=first('private report delivered before snapshot',26);assert rr['frame']['hp']==222 and not rr['fx_events'] and rr['local_pose']['pose_serial']==-1
 assert rr['private_report']['result']==0 and rr['private_report']['damage']==28 and rr['combat_notice']=='Strike • 28 damage'
 case={'case':d['case'],'raw_sha256':sha(p),'log_sha256':sha(p.parent/'run.log'),'cadence':d['cadence'],'source_runtime_sha256':d['runtime_sha'],'source_avatar_sha256':d['avatar_sha'],'cold_v17':d['cold_v17'],'first_causal':[summary_row(r) for r in [pre,sent,peer,first('after authority step',26),enc,rr,ss,draw,first('first accepted receipt settled')]],'additional':[]}
 if d['case']=='reject':
  for label,tick in [('duplicate input sequence rejected',25),('old snapshot and duplicate report ignored',26),('fresh cooldown presses',26),('encoded both recipients',27),('private report delivered before snapshot',27),('local actual Shift queued',27),('encoded both recipients',28),('out-of-range actual local press',46),('encoded both recipients',47),('private report delivered before snapshot',47)]:
   case['additional'].append(summary_row(first(label,tick)))
  r=first('private report delivered before snapshot',27);assert r['private_report']['result']==2 and r['world']['hp']==166 and r['world']['1']['action_id']==1
  r=first('private report delivered before snapshot',47);assert r['private_report']['result']==3 and r['world']['hp']==166 and r['world']['1']['action_id']==2
 if d['case']=='interrupt':
  for label,tick in [('both intentional dodge inputs queued',27),('encoded both recipients',28),('rendered',28)]:
   case['additional'].append(summary_row(first(label,tick)))
  r=first('encoded both recipients',28);assert r['world']['1']['action_id']==r['world']['2']['action_id']==2 and r['world']['hp']==166 and r['world']['1']['action']==r['world']['2']['action']==4
 if d['case'].startswith('buffer'):
  for label,tick in [('first signature press',26),('encoded both recipients',27),('before near-ready signature buffer',134),('near-ready signature press',134)]:
   case['additional'].append(summary_row(first(label,tick)))
  p0=first('near-ready signature press');assert p0['controller']['queued_skill']==2 and p0['client_seq']==2 and not p0['world']['1']['queued']
  if d['case']=='buffer':
   p1=first('target clear cancels local buffered intent');assert not p1['controller']['queued_skill'] and p1['client_seq']==2;case['additional'].append(summary_row(p1))
  else:
   p1=first('buffer poll',137);p2=first('buffer accepted once',138)
   assert p1['client_seq']==3 and p1['world']['1']['action_id']==2 and p2['world']['1']['action_id']==3 and p2['world']['hp']==82
   case['additional'] += [summary_row(p1),summary_row(first('encoded both recipients',138)),summary_row(p2)]
 f=first('final idle/recovery');assert f['local_pose']['clip']=='Idle' and f['peer_pose']['clip']=='Idle';case['final']=summary_row(f)
 out['cases'].append(case)
# Full preserved first instrumentation was invalid due alias and receiver guard.
out['prior_invalid_attempts']=[{'case':p.parent.name,'raw_sha256':sha(p),'log_sha256':sha(p.parent/'run.log'),'reason':'queued Array alias retroactively mutated history and hosting guard prevented actual private report receive; invalid evidence, superseded by corrected version.'} for p in sorted((R/'initial-result').glob('*/*.json'))]
(R/'publish/tests/evidence/dir-r15-causal-summary.json').write_text(json.dumps(out,indent=2)+'\n')
print('Verified exact causal receipts, ordering and guard results from raw cases',len(out['cases']))
