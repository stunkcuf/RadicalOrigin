#!/usr/bin/env python3
"""Restore exact historical original people GLBs into a narrow combined-pin tree.
No substitute content, no imports or exports, no game mount."""
import argparse,hashlib,json,pathlib,zipfile,shutil
p=argparse.ArgumentParser()
for n in ['combined_pins','prior_report','prior_tree','people_archive','dest','report']:p.add_argument(n,type=pathlib.Path)
a=p.parse_args()
def sha(b):return hashlib.sha256(b).hexdigest()
assert hashlib.sha1(f"blob {a.combined_pins.stat().st_size}\0".encode()+a.combined_pins.read_bytes()).hexdigest()=="1fbb0be5815e5de1ece0dfa7b742ce6c82a0ec01"
pins=json.loads(a.combined_pins.read_text())['files']
prior=json.loads(a.prior_report.read_text())['verified_files']
assert len(prior)==48 and len(pins)==307
assert sha(a.people_archive.read_bytes())=='3bb27c288bdff93ab2ae35eb2ac63a759d0e863e090794402545e05194e27859'
a.dest.mkdir(exist_ok=False)
for n,meta in prior.items():
 src=a.prior_tree/n;dst=a.dest/n
 assert sha(src.read_bytes())==pins[n]['sha256']==meta['sha256'] and src.stat().st_size==pins[n]['bytes']
 dst.parent.mkdir(parents=True,exist_ok=True);shutil.copy2(src,dst)
with zipfile.ZipFile(a.people_archive) as z:
 for n,meta in pins.items():
  if 'rig-v' in n and n.endswith('.glb'):
   raw=z.read('FivePeoplesSource/project/'+n)
   assert sha(raw)==meta['sha256'] and len(raw)==meta['bytes']
   dst=a.dest/n;dst.parent.mkdir(parents=True,exist_ok=True);dst.write_bytes(raw)
verified={n:m for n,m in pins.items() if (a.dest/n).is_file() and sha((a.dest/n).read_bytes())==m['sha256'] and (a.dest/n).stat().st_size==m['bytes']}
assert len(verified)==53
res={'status':'PARTIAL combined pins only; no exports or live changes','prior_verified':48,'newly_restored':sorted(set(verified)-set(prior)),'restored_verified':len(verified),'missing':len(pins)-len(verified),'verified_files':verified,'remaining_missing_files':sorted(set(pins)-set(verified))}
a.report.write_text(json.dumps(res,indent=2)+'\n')
print('53/307 exact combined pins; 254 missing')
