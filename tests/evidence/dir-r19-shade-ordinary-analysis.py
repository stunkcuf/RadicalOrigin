#!/usr/bin/env python3
"""Pair exact actual native source-time JSON; retain all frame receipts/digests and
all 24 transforms at transition/discontinuity rows. No contact/foot-lock or visual acceptance."""
import collections, hashlib, itertools, json, math, pathlib, sys
qa=pathlib.Path(sys.argv[1])
out=pathlib.Path(sys.argv[2]);out.mkdir(parents=True,exist_ok=True)
def digest(path): return hashlib.sha256(path.read_bytes()).hexdigest()
def objhash(x): return hashlib.sha256(json.dumps(x,sort_keys=True,separators=(',',':')).encode()).hexdigest()
def error(p,q):return max(abs(x-y) for k,v in p.items() for aa,bb in zip(v,q[k]) for x,y in zip(aa,bb))
def runs(rows,pred):
 return [{'frames':len(z),'start_tick':z[0]['tick'],'start_sub':z[0]['sub'],'end_tick':z[-1]['tick'],'end_sub':z[-1]['sub'],'seconds':len(z)/60,'start_stage':z[0]['stage'],'end_stage':z[-1]['stage']} for k,g in itertools.groupby(rows,pred) if k for z in [list(g)]]
keys=['n','tick','accepted_tick','stage','sub','age','root','yaw','p','ayaw','seq','cast','release','hp','stock_mode','stock_sample','stock_stride','stock_latch','stock_previous','stock_floor_error','other']
def audit(ver,base):
 sp,cp=base/'stock/report.json',base/'candidate/report.json'
 stock=json.loads(sp.read_text()); cand=json.loads(cp.read_text())
 a,b=stock['rows'],cand['rows']
 assert len(a)==len(b) and stock['parts']==cand['parts'] and len(stock['parts'])==24 and not stock['failures'] and not cand['failures']
 assert stock['ticks']==cand['ticks'] and stock['cold_v17'] and cand['cold_v17']
 assert all(x[k]==y[k] for x,y in zip(a,b) for k in keys)
 assert all(x['pose']==y['stock_pose'] for x,y in zip(a,b))
 assert all(x['pose']==y['pose'] for x,y in zip(a,b) if y['driver']['mode']=='stock')
 assert all(y['driver']['mode']=='stock' for y in b if y['cast'] or y['release'])
 assert all(y['driver']['consumed']==0 for y in b if y['driver']['receipt_mode']!='walk')
 transitions=[]
 fallback_changes=[]
 for i,(prior,y) in enumerate(zip(b,b[1:]),1):
  if prior['driver']['mode']!=y['driver']['mode']:
   el={'frame':i,'tick':y['tick'],'sub':y['sub'],'stage':y['stage'],'from':prior['driver']['mode'],'to':y['driver']['mode'],'reason':y['driver']['reason'],'weight':y['driver']['weight'],'component_delta':error(prior['pose'],y['pose']),'stock_component_delta':error(a[i-1]['pose'],a[i]['pose'])}
   if y['driver']['mode']!='stock':
    assert el['weight']==0 and el['component_delta']==0
    transitions.append(el)
   else:fallback_changes.append(el)
 def peak(rows):
  val,i=max((error(x['pose'],y['pose']),i) for i,(x,y) in enumerate(zip(rows,rows[1:]),1));r=rows[i]
  return {'max_component':val,'frame':i,'tick':r['tick'],'sub':r['sub'],'stage':r['stage']}
 def counts(rows):return dict(collections.Counter(x['driver']['mode']+':'+x['driver']['reason'] for x in rows))
 def travel(rows):
  return {k:sum(x['driver'][k] for x in rows) for k in ['receipt_distance','display_distance','consumed']}
 modes=counts(b)
 result={'raw_sha256':{'stock':digest(sp),'candidate':digest(cp)},'ticks':len(stock['ticks']),'frames':len(a),'same_authoritative_tick_rows':True,'same_display_root_authority_fields_and_stock_cache':True,'all_stock_24_transforms_exact':True,'fallback_24_transforms_exact':True,'all_cast_release_stock':True,'cast_frames':sum(bool(x['cast']) for x in b),'release_frames':sum(bool(x['release']) for x in b),'other_actor_matching_frames':sum(bool(x['other']) for x in b),'no_rake_mount':cand.get('rake_mounted')==False if 'rake_mounted' in cand else None,'cold_v17_both':True,'part_paths':stock['parts'],'mode_counts':modes,'stage_counts':{stage:counts(list(g)) for stage,g in itertools.groupby(b,lambda x:x['stage'])},'transitions_into_overlay':transitions,'fallback_transitions':fallback_changes,'full_blend_frames':sum(x['driver']['weight']==1 for x in b),'longest_walk':sorted(runs(b,lambda x:x['driver']['mode']=='walk'),key=lambda x:-x['frames'])[:6],'nominal_3mps_runs':runs(b,lambda x:x['driver']['mode']=='walk' and x['driver']['receipt_mode']=='walk' and abs(x['driver']['speed']-3)<.2),'walk_travel':travel([x for x in b if x['driver']['mode']=='walk']),'walk_zero_hold_travel':travel([x for x in b if x['driver']['reason']=='hold']),'nominal_3mps_travel':travel([x for x in b if x['driver']['mode']=='walk' and abs(x['driver']['speed']-3)<.2]),'stock_peak':peak(a),'candidate_peak':peak(b),'first_tick':stock['ticks'][0],'last_tick':stock['ticks'][-1]}
 # Exact canonical hash of every full pose + raw receipt/phase/root row; enough
 # to reproduce verification after restoring the source and pack guards.
 frame_audit=[]
 special={0,len(b)-1}
 for e in transitions+fallback_changes:
  # v1 churn kept as compact digest only; v2 full transforms at all boundaries.
  if ver=='v2' or e['reason']=='cast_or_release':special.update([max(0,e['frame']-1),e['frame'],min(len(b)-1,e['frame']+1)])
 special.update([result['candidate_peak']['frame']-1,result['candidate_peak']['frame']])
 for i,(x,y) in enumerate(zip(a,b)):
  row={k:y[k] for k in keys}
  row.update({'driver':y['driver'],'stock_pose_sha256':objhash(x['pose']),'candidate_stock_pose_sha256':objhash(y['stock_pose']),'shown_pose_sha256':objhash(y['pose']),'stock_feet':x['feet'],'shown_feet':y['feet'],'component_delta_from_previous':error(b[i-1]['pose'],y['pose']) if i else 0.})
  if i in special:row.update({'stock_pose':x['pose'],'candidate_pose':y['pose']})
  frame_audit.append(row)
 (out/(ver+'-audit.json')).write_text(json.dumps({'source':result,'authority_ticks':stock['ticks'],'frame_audit':frame_audit},separators=(',',':'),sort_keys=True))
 return result
v1=audit('v1',qa/'v1');v2=audit('v2',qa)
assert len(v1['transitions_into_overlay'])==157 and len(v2['transitions_into_overlay'])==7
assert v2['no_rake_mount']
summary={'scope':'exact headless isolated 20Hz authority, 60Hz explicitly stepped native source-time runtime; not real-time graphics or gameplay video; no live promotion','v1':v1,'v2':v2,'full_raw_archive_sha256':digest(qa/'full-reports.tar.xz'),'source_parent':'cddbd3f7d897fe6392ed2ba62f6d8e7500ff54da','candidate_driver_sha256':digest(out/'dir-r19-shade-ordinary-driver.gd'),'rejected_driver_sha256':digest(out/'dir-r19-shade-ordinary-v1-rejected.gd'),'fixture_sha256':digest(out/'dir-r19-shade-ordinary-fixture.gd'),'runtime_sha256':digest(qa/'trial_runtime.gd'),'mount_sha256':digest(qa/'mount.gd'),'hold':'no clean ordinary three-second nominal chase, stationary planted turn or complete pose->cast acceptance; stale fallback can jump; native human/GPU proof absent'}
(out/'dir-r19-shade-ordinary-summary.json').write_text(json.dumps(summary,indent=2,sort_keys=True)+'\n')
print('paired exact result:',len(v1['transitions_into_overlay']),len(v2['transitions_into_overlay']),v2['candidate_peak'])
