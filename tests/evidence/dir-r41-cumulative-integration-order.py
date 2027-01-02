from pathlib import Path
import shutil, subprocess, hashlib, json, difflib, tarfile
root=Path(__file__).resolve().parent
ev=root/'inputs/tests/evidence'
out=root/'rehearsal'
if out.exists():shutil.rmtree(out)
out.mkdir()
records={}
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def hashes(path):return {str(p.relative_to(path)):sha(p) for p in sorted(path.rglob('*')) if p.is_file()}
def copy(src,dst):shutil.copytree(src,dst);return dst
def verify(p,expected):assert sha(p)==expected,(str(p),sha(p),expected)
def proc(args,d):
 return subprocess.run(args,cwd=d,stdout=subprocess.PIPE,stderr=subprocess.PIPE,text=True)
def check(d,p,n,rev=False):
 return proc(['git','apply','--check','-p'+str(n),*(['-R'] if rev else []),str(p)],d)
def apply(d,p,n,rev=False):
 c=check(d,p,n,rev)
 assert c.returncode==0,c.stderr
 c=proc(['git','apply','-p'+str(n),*(['-R'] if rev else []),str(p)],d)
 assert c.returncode==0,c.stderr
def isolated(name,base,p,n,expected):
 d=copy(base,out/name)
 before=hashes(d)
 apply(d,p,n)
 for k,v in expected.items():verify(d/k,v)
 aft=hashes(d)
 r=copy(d,out/(name+'-reverse'))
 apply(r,p,n,True)
 assert hashes(r)==before
 records[name]={'patch_sha256':sha(p),'before':before,'after':aft,'reverse_exact':True}
 return d
P={
 'R117':('dir-r29-cumulative-ux.patch',1),
 'R141':('dir-r37-first-commission-reward.patch',1),
 'R146':('dir-r38-starter-hints-key-hold.patch',1),
 'R147':('dir-r39-first-gather-context-hold.patch',1),
 'R149':('dir-r39-ilyra-local-commission-context-hold.patch',2),
 'R150':('dir-r40-champion-cache-choice.hold.patch',2),
 'R152':('dir-r40-first-shade-recovery.hold.patch',2)}
def patch(n):return ev/P[n][0]
def summary(n):return json.loads((ev/n).read_text())
r117=isolated('R117',root/'r106',patch('R117'),1,{
 'game.gd':'70f94ffadbe05464ce1091650530464dfe2126e1e795013288604cd5787b7336',
 'trial_runtime.gd':'b7b5dcd241d1bb518a61752f1e1a23574274851c7326d061b1a9b02c9f71af03'})
r141=isolated('R141',r117,patch('R141'),1,{
 'trial_runtime.gd':summary('dir-r37-first-commission-reward-summary.json')['candidate_source_sha256']})
s146=summary('dir-r38-starter-hints-key-summary.json')['source_pins']
s147=summary('dir-r39-first-gather-context-summary.json')['source_pins']
for s in [s146,s147]:
 for k,v in s['baseline'].items():verify(r141/k,v)
expected={
 'R146':s146['candidate'],
 'R147':s147['candidate'],
 'R149':{'trial_hud.gd':'3414426b354e2a77b24327a2b712834be3bc6077403f2136d970331f784b047f'},
 'R150':{k.split('/')[1]:v for k,v in summary('dir-r40-champion-cache-choice.summary.json')['source_pins'].items() if k.startswith('candidate/')}}
for k,v in summary('dir-r40-champion-cache-choice.summary.json')['source_pins'].items():
 if k.startswith('baseline/'):verify(r141/k.split('/')[1],v)
ind={n:isolated(n,r141,patch(n),P[n][1],ex) for n,ex in expected.items()}
# R152 independent held preimage is frozen 3257, not the R106 route subset.
j=out/'journey-3257';j.mkdir()
shutil.copy(root.parent/'r152/source3257/game/realm_journey.gd',j/'realm_journey.gd')
verify(j/'realm_journey.gd','9ee1942753761a3e632f0c573ed81f9e6aee49f3007df15f1c6577c8bdd31008')
isolated('R152',j,patch('R152'),2,{'realm_journey.gd':summary('dir-r40-first-shade-recovery.summary.json')['candidate_source_sha256']})
# Observer private fixture only, never production. Exact candidate from retained audit.
ob=out/'observer-base';(ob/'host').mkdir(parents=True)
shutil.copy(root/'extracted/R117/host/tls_motion_source.txt',ob/'host/tls_motion_source.txt')
op=ev/'dir-r29-reconnect-observer.patch'
with tarfile.open(ev/'dir-r29-reconnect-observer-repro.tar.xz') as t:
 b=t.extractfile('host/tls_motion_source.txt').read()
o=isolated('R119-observer',ob,op,1,{'host/tls_motion_source.txt':hashlib.sha256(b).hexdigest()})
# Cumulative source only, no pack/code export; separate private Art input.
d=copy(r141,out/'cumulative')
stages=[]
def stage(n,action):
 before=hashes(d); snapshot=copy(d,out/('pre-'+n))
 detail=action()
 after=hashes(d)
 # Reversible contextual delta computed from exact bytes, not distributed private source.
 p=out/('delta-'+n+'.patch')
 lines=[]
 for k in sorted(before.keys()|after.keys()):
  if before.get(k)==after.get(k):continue
  aa=(snapshot/k).read_text().splitlines(keepends=True) if k in before else []
  bb=(d/k).read_text().splitlines(keepends=True) if k in after else []
  lines.extend(difflib.unified_diff(aa,bb,fromfile='a/'+k if k in before else '/dev/null',tofile='b/'+k if k in after else '/dev/null'))
 p.write_text(''.join(lines))
 x=copy(snapshot,out/('apply-'+n))
 apply(x,p,1)
 assert hashes(x)==after
 apply(x,p,1,True)
 assert hashes(x)==before
 stages.append({'stage':n,'before':before,'after':after,'context_delta_sha256':sha(p),'reverse_exact':True,'detail':detail})
def simple(n):
 p=patch(n);k=P[n][1];apply(d,p,k)
 return {'original_apply':'PASS','original_patch_sha256':sha(p)}
def r3():
 p=root/'r3/realm_avatar.patch'
 apply(d,p,1)
 shutil.copy(root/'r3/roster_skin_binding.gd',d/'roster_skin_binding.gd')
 verify(d/'realm_avatar.gd','dfe2540e63c353910c1b89d99409cfe0a2d05cfc0cac464ba46e2e2bd0364278')
 verify(d/'roster_skin_binding.gd','011cfb63b6e7ff13ef3c64c4d5b9d96f9d75a3532fa7680088f0b5f4288bcca5')
 return {'original_apply':'PASS','original_patch_sha256':sha(p),'private_source_not_bundled':True}
stage('R3',r3)
for n in ['R146','R147','R149']:stage(n,lambda n=n:simple(n))
def r150():
 n='R150';p=patch(n);c=check(d,p,2)
 if c.returncode==0:return simple(n)
 # Actual 3-way check against EXACT original accepted base, not approximate patch fuzz.
 files=['trial_runtime.gd','trial_hud.gd']; results={}; conflict=[]
 for k in files:
  m=proc(['git','merge-file','-p','-L','cumulative','-L','R141 exact base','-L','R150 isolated',str(d/k),str(r141/k),str(ind[n]/k)],d)
  results[k]={'merge_exit':m.returncode,'stderr':m.stderr}
  if m.returncode:
   (out/('conflict-'+k)).write_text(m.stdout);conflict.append(k)
  else:(d/k).write_text(m.stdout)
 # The sole same-anchor conflict is two independent inserted helpers.
 # Preserve exact text from both independently verified candidates.
 for k in conflict:
  m=(out/('conflict-'+k)).read_text()
  assert m.count('<<<<<<< cumulative\n')==1 and m.count('>>>>>>> R150 isolated\n')==1,(k,'ambiguous conflict')
  pre,rest=m.split('<<<<<<< cumulative\n',1); left,rest=rest.split('=======\n',1); right,post=rest.split('>>>>>>> R150 isolated\n',1)
  assert k=='trial_runtime.gd' and left.startswith('# Only the existing base prompt') and right.startswith('# Explicit personal champion-cache choice'),(k,left[:200],right[:200])
  # No shared deleted line: each inserted block must be exactly an independent helper and end before prompt.
  assert left.endswith('\n') and right.endswith('\n') and 'func prompt()->String:' not in left+right
  assert (left+'\nfunc prompt()->String:') in (ind['R147']/k).read_text()
  assert (right+'\nfunc prompt()->String:') in (ind['R150']/k).read_text()
  (d/k).write_text(pre+left+"\n"+right+post)
  results[k]['resolution']='independent exact helper insertions kept, R147 then R150; existing prompt unchanged at seam'
 return {'original_apply':'FAIL','original_error':c.stderr,'three_way':results,'original_patch_sha256':sha(p)}
stage('R150',r150)
stage('R152',lambda:simple('R152'))
# Undo entire sequence using inverse deltas, then exact original R141 and R117.
final=hashes(d)
rb=copy(d,out/'full-rollback')
for s in reversed(stages):apply(rb,out/('delta-'+s['stage']+'.patch'),1,True);assert hashes(rb)==s['before']
apply(rb,patch('R141'),1,True);apply(rb,patch('R117'),1,True)
assert hashes(rb)==hashes(root/'r106')
result={'status':'source-only reversible rehearsal; no native integration or numbered build','independent':records,'cumulative_stages':stages,'final':final,'full_rollback_exact':True,'preimage':hashes(root/'r106')}
(out/'result.json').write_text(json.dumps(result,indent=2)+'\n')
print(json.dumps({'stage_summary':[(s['stage'],s['detail']) for s in stages],'final':final,'full_rollback_exact':True},indent=2))
