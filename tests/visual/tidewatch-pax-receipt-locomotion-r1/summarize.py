"""Run from recovery11. Source-only, matching actual isolated native tests."""
import json,hashlib,pathlib,statistics,collections
P=pathlib.Path('.')
def sha(path):return hashlib.sha256(path.read_bytes()).hexdigest()
def describe(kind):
 paths=sorted((P/'evidence').glob(f'receipt-locomotion-{kind}-*.json'))
 paths=[p for p in paths if not p.name.endswith('.traces.json')]
 reports=[json.loads(p.read_text()) for p in paths]
 rows=[y for x in reports for y in x['cases']]
 result={k:sum(x[k] for x in reports) for k in ['checks','native_frame_pairs','run_cap_frames','candidate_cap_frames','accepted_observations','direction_observations']}
 result.update(cases=len(rows),case_accepted=sum(x['accepted_observations'] for x in rows),case_direction_known=sum(x['direction_observations'] for x in rows),unique=len(set((x['style'],x['choice'],x['prior'],tuple(x['dir']),x['rate']) for x in rows)),failures=sum(len(x['failures']) for x in reports),optional_asset_ready=[r['actual_directions_optional_asset'] for r in reports])
 for k in ['first_clip','candidate_first_clip','profile','rate','prior']: result[k]=dict(collections.Counter(x[k] for x in rows))
 result['pair_metrics']={}
 for k in ['first_joint_rad','first_local_m','first_world_m','peak_joint_rad_s','peak_local_m_s','peak_world_m_s','postcut_peak_joint_rad_s','postcut_peak_local_m_s']:
  result['pair_metrics'][k]={'max':[max(x[k][i] for x in rows) for i in range(2)],'median':[statistics.median(x[k][i] for x in rows) for i in range(2)],'candidate_worse_cases':sum(x[k][1]>x[k][0] for x in rows),'candidate_better_cases':sum(x[k][1]<x[k][0] for x in rows)}
 result['peak_values']={k:max(x[k] for x in rows) for k in ['peak_base_rad_s','peak_candidate_base_rad_s','peak_root_m_s','peak_rate','candidate_peak_rate']}
 result['guards']=reports[0]['guards']
 result['raw']=[]
 for path in paths:
  traces=pathlib.Path(str(path)+'.traces.json')
  result['raw'].append({'report':path.name,'report_sha256':sha(path),'trace':traces.name,'trace_sha256':sha(traces),'focused_trace_count':len(json.loads(traces.read_text()))})
 return result
summary={'base_commit':'61428b60f7f2c145acbf93eb31b72ec87d5abadb','source_chain':'129/129 retained archive and patch SHA checks; runtime/launcher 3255 last verified; 3256 immutable HOLD','scope':'Source only; exact prior native avatar install/authority simulation/wire receipts/rendered-root interpolation excerpt. R2 modifier clock plus receipt-based locomotion selection trial; no authored R2 directional lower motion, no actual game mount/graphics/performance/physical Windows evidence. Root catch-up not altered.','matrix':'4 styles x 3 weapon choices x 4 prior actions x 9 input directions x 4 rates; 3 prior-motion profiles balanced across rates, not separately Cartesian; optional exact signed asset subset all 4 styles choice 0 prior 1 x 9 directions x 4 rates. Guard suites repeated per shard.','primary':describe('shard'),'optional':describe('optional'),'art_r2_independent':{str(p):sha(p) for p in [P/'repro/qa/directional-qa.json',P/'repro/qa/directional-traces.json',P/'evidence/art-native-r2-rerun.json']},'environment':{'recovered_exact':160,'total':307,'new_exact':75,'missing':147,'full_packs':0,'native_test':json.loads((P/'visual-native/recovered-environment-qa.json').read_text()),'original_signal_tower_near_sha256':sha(P/'visual-native/assets/tidewatch_r1/tidewatch_signal_tower.glb'),'original_signal_tower_far_sha256':sha(P/'visual-native/assets/tidewatch_r1/tidewatch_signal_tower-far.glb')}}
(P/'publish/proof/summary.json').write_text(json.dumps(summary,indent=2,sort_keys=True)+'\n')
print(json.dumps({k:summary['primary']['pair_metrics'][k] for k in ['first_local_m','first_world_m','peak_local_m_s','peak_world_m_s','postcut_peak_local_m_s']},indent=1))
print('traces',sum(x['focused_trace_count'] for x in summary['primary']['raw']),sum(x['focused_trace_count'] for x in summary['optional']['raw']))
