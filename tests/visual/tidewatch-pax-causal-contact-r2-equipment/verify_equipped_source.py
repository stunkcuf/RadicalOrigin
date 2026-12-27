#!/usr/bin/env python3
"""Exact source reconstruction + combined pin validation, test only."""
import argparse, pathlib, hashlib, json, zipfile, subprocess
p=argparse.ArgumentParser()
for n in ['archive','chain','patch_dir','combined_pins','partial_pins','combined_tree','fixture','dest','report']:p.add_argument(n,type=pathlib.Path)
a=p.parse_args()
def sha(x):return hashlib.sha256(x).hexdigest()
def blob(x):return hashlib.sha1(f"blob {len(x)}\0".encode()+x).hexdigest()
chain=json.loads(a.chain.read_text());combined=json.loads(a.combined_pins.read_text())["files"]
partial=json.loads(a.partial_pins.read_text())
assert blob(a.chain.read_bytes())=="64b93aac973fa8cf3eab5de6526302e5bc2fa611"
assert blob(a.combined_pins.read_bytes())=="1fbb0be5815e5de1ece0dfa7b742ce6c82a0ec01"
assert sha(a.archive.read_bytes())==chain['archiveSha256'] and len(chain['patches'])==128
dest=a.dest;dest.mkdir(exist_ok=False);(dest/'game').mkdir()
names=['approved_gear_presenter.gd','gear_combat_pose.gd','gear_fit_manifest.gd','realm_avatar.gd','trial_runtime.gd','game.gd','trial_protocol.gd','trial_sim.gd','combat_input.gd','realm_weapon.gd','realm_weapon_choice.gd','realm_armor.gd','release_info.gd']
with zipfile.ZipFile(a.archive) as z:
 for n in names:
  member='source-project/game/'+n
  if member in z.namelist():(dest/'game'/n).write_bytes(z.read(member))
touched={n:[] for n in names}
for e in chain['patches']:
 f=a.patch_dir/e['file'];b=f.read_bytes()
 assert sha(b)==e['sha256'] and blob(b)==e['gitBlob']
 use=[n for n in names if any(line.split(b'\t')[0] in [f'--- a/game/{n}'.encode(),f'+++ b/game/{n}'.encode()] for line in b.splitlines())]
 if not use:continue
 for n in use:touched[n].append(e['file'])
 cmd=['git','apply']+['--include=game/'+n for n in use]
 subprocess.run(cmd+['--check',str(f.resolve())],cwd=dest,check=True)
 subprocess.run(cmd+[str(f.resolve())],cwd=dest,check=True)
files={}
for n in names:
 b=(dest/'game'/n).read_bytes()
 entry={'release_sha256':sha(b),'release_git_blob':blob(b),'patches':touched[n]}
 if n in combined:
  data=(a.combined_tree/n).read_bytes()
  assert sha(data)==combined[n]['sha256'] and len(data)==combined[n]['bytes']
  entry['combined_sha256']=sha(data);entry['combined_git_blob']=blob(data)
 if (a.fixture/n).exists():
  data=(a.fixture/n).read_bytes()
  if n=='realm_avatar.gd':
   assert sha(data)==entry['combined_sha256']
  else:assert data==b
  entry['fixture_sha256']=sha(data)
 files[n]=entry
verified={}
for n,meta in partial['verified_files'].items():
 b=(a.combined_tree/n).read_bytes()
 assert sha(b)==meta['sha256']==combined[n]['sha256'] and len(b)==meta['bytes']==combined[n]['bytes']
 verified[n]=meta
assert len(verified)==53 and len(combined)==307
out={'status':'exact selected controller/gear code + partial combined pins; no publish','source_chain_git_blob':blob(a.chain.read_bytes()),'verified_archive_sha256':chain['archiveSha256'],'patch_count':len(chain['patches']),'combined_pin_git_blob':blob(a.combined_pins.read_bytes()),'verified_combined_pins':len(verified),'missing_combined_pins':len(combined)-len(verified),'files':files}
a.report.write_text(json.dumps(out,indent=2)+'\n')
print('verified 128 patches,',len(files),'exact code files,',len(verified),'combined pins')
