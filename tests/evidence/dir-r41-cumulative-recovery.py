from pathlib import Path
import hashlib,json,subprocess,zipfile,shutil,tarfile
root=Path(__file__).resolve().parent; old=root.parent/'r152'
inp=root/'inputs/tests/evidence'; patches=root/'patches'; base=root/'live_subset'; (base/'game').mkdir(parents=True,exist_ok=False)
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def verify(p,pin):assert sha(p)==pin,(p,sha(p),pin)
def gitapply(d,p,includes=(),rev=False):
 flags=(['-R'] if rev else [])+['--include='+i for i in includes]
 for check in [['--check'],[]]:subprocess.run(['git','apply',*check,*flags,str(p)],cwd=d,check=True)
targets=['game/trial_hud.gd','game/realm_journey.gd','game/realm_avatar.gd','game/approved_gear_presenter.gd','game/gear_combat_pose.gd']
arc=old/'original/RadicalOrigins-Relief-Pact-Preview-3128.zip'
assert hashlib.file_digest(arc.open('rb'),'sha256').hexdigest()=='884937b85e7c04d8e978f855b7fef1d553550a4db729f3eddb893f2518996baa'
official=json.loads((root/'inputs/tests/release3255/source-chain.json').read_text())
frozen=json.loads((root/'inputs/tests/release3256/source-chain.json').read_text())
assert len(official['patches'])==127 and official['patches']==frozen['patches'][:-1]
with zipfile.ZipFile(arc) as z:
 for target in targets:
  if 'source-project/'+target in z.namelist():(base/target).write_bytes(z.read('source-project/'+target))
for row in official['patches']:
 p=old/'patches'/row['file'];b=p.read_bytes();assert hashlib.sha256(b).hexdigest()==row['sha256'] and hashlib.sha1(b'blob '+str(len(b)).encode()+b'\0'+b).hexdigest()==row['gitBlob']
 gitapply(base,p,targets)
verify(base/'game/trial_hud.gd','20dcbd65c10b6ccd351841abc13ac3e6207116a147e0a9072717914737f98a25')
verify(base/'game/realm_journey.gd','0bf7b12210e81b77a3439ae2f034ac6be3163402b5fed1d74c645ee4b3558fe7')
print('127 exact official patches restored selected files')
# Reuse exact already retained R146 source restoration recipe for R106 HUD.
subprocess.run(['python',str(root/'extracted/R146/recover_hud.py'),str(base/'game/trial_hud.gd'),str(patches),str(root/'hud106')],check=True)
r106=root/'r106';r106.mkdir()
for n in ['game.gd','trial_runtime.gd']:shutil.copy(root/'extracted/R117/source'/n,r106/n)
gitapply(r106,inp/'dir-r29-cumulative-ux.patch',rev=True)
verify(r106/'game.gd','767c103d7f2b6f887040f3a6ecb1708a999a8fa75a4286e3efa7bd70cb513a54')
verify(r106/'trial_runtime.gd','0aff24ab627d689e553aa2d1326c2b88acde81dbecac8d80096dc694ad275a2c')
shutil.copy(root/'hud106/game/trial_hud.gd',r106/'trial_hud.gd')
# Exact R04 Journey and actual R102 route patch, subsequent retained chain does not edit Journey.
j=root/'journey102';shutil.copytree(base,j)
gitapply(j,patches/'3256-mouse-combat-controls.patch',targets[1:])
gitapply(j,patches/'3257-source-over-frozen-3256.patch',targets[1:])
verify(j/'game/realm_journey.gd','9ee1942753761a3e632f0c573ed81f9e6aee49f3007df15f1c6577c8bdd31008')
gitapply(j,patches/'r102-route-guidance.patch',['game/realm_journey.gd'])
for n in ['realm_journey.gd','realm_avatar.gd','approved_gear_presenter.gd','gear_combat_pose.gd']:shutil.copy(j/'game'/n,r106/n)
verify(r106/'realm_avatar.gd','56f4a0d5b64106e9bc4a681233cbbc53e9bbbd6f2172f2668c85223e5c0bf284')
# Exact R3 helper and original reversible production patch: retained private archive; do not bundle private archive/source.
rd=root/'r3';rd.mkdir()
arc=next((root/'original').glob('*.tar.gz'));verify(arc,'f43a2411c2912f0333bac27fe612bd7846dac7b9c8c5c9442d8a3d9cb224d304')
with tarfile.open(arc) as t:
 for name in ['source-wip/realm_avatar.original.gd','source-wip/realm_avatar.patch','source-wip/realm_avatar.gd','roster_skin_binding.gd']:
  (rd/Path(name).name).write_bytes(t.extractfile('./'+name).read())
verify(rd/'realm_avatar.patch','53c8ce52f8d8210f753299ec02068f9f4ebdff75e570fa2a59611d1214893dbf')
verify(rd/'roster_skin_binding.gd','011cfb63b6e7ff13ef3c64c4d5b9d96f9d75a3532fa7680088f0b5f4288bcca5')
assert (rd/'realm_avatar.original.gd').read_bytes()==(r106/'realm_avatar.gd').read_bytes()
print('R106 exact base source pins:')
for p in sorted(r106.glob('*.gd')):print(p.name,sha(p))
