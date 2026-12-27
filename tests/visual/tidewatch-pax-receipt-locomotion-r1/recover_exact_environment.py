import json,collections,hashlib,pathlib,struct,os,shutil
from pathlib import Path
P=Path
ledger=json.load(open('recovery10/evidence/combined-source-recovery-85.json'))
pins=ledger['files']; known=collections.defaultdict(list)
for rel,v in pins.items():
 if not v['verified_in']:known[(Path(rel).name,v['bytes'])].append(rel)
# Only exact byte match against existing pinned filenames/length.
new={}; candidates=[]
for root in list(Path('.').glob('recovery*')):
 for dr,ds,fs in os.walk(root):
  ds[:]=[d for d in ds if d not in {'.godot','.git','isolated-data','isolated-cache','isolated-config','private-helper','publish','recovered-exact','recheck'}]
  for name in fs:
   if not any(key[0]==name for key in known):continue
   f=Path(dr)/name
   try:size=f.stat().st_size
   except OSError:continue
   for rel in known.get((name,size),[]):
    if rel in new:continue
    if hashlib.sha256(f.read_bytes()).hexdigest()==pins[rel]['sha256']:new[rel]={'source':str(f),'method':'retained exact file','data':f.read_bytes()}
# Exact original near tower was delivered as R2 name; R3 pin reuses its bytes.
# Match GLB and embedded image bytes by hash, not regenerated texture pixels.
for f in Path('recovery11/recovery-inputs').glob('*.glb'):
 b=f.read_bytes(); h=hashlib.sha256(b).hexdigest()
 for rel,v in pins.items():
  if not v['verified_in'] and v['sha256']==h and len(b)==v['bytes']:
   new[rel]={'source':str(f),'method':'exact original GLB byte reuse','data':b}
 jsonsize=struct.unpack_from('<I',b,12)[0]; j=json.loads(b[20:20+jsonsize]);boff=20+jsonsize+8
 for im in j.get('images',[]):
  if 'bufferView' not in im:continue
  v=j['bufferViews'][im['bufferView']]; q=b[boff+v.get('byteOffset',0):boff+v.get('byteOffset',0)+v['byteLength']]
  h=hashlib.sha256(q).hexdigest()
  for rel,pin in pins.items():
   if not pin['verified_in'] and pin['sha256']==h and pin['bytes']==len(q):
    new[rel]={'source':str(f)+' :: '+str(im.get('name','')),'method':'exact GLB embedded image byte span','data':q}
out=Path('recovery11/recovered-exact')
for rel,info in new.items():
 x=out/rel;x.parent.mkdir(parents=True,exist_ok=True);x.write_bytes(info.pop('data'))
 assert hashlib.sha256(x.read_bytes()).hexdigest()==pins[rel]['sha256']
 pins[rel]['verified_in'].append(str(out))
 pins[rel]['recovery_source']=info
 print(rel,info['method'])
count=sum(bool(v['verified_in']) for v in pins.values())
ledger.update({'base_pin_manifest':'tests/visual/tidewatch-vegetation-detail/combined-source-pins.json','previous_exact_union':85,'verified_exact':count,'missing':len(pins)-count,'new_exact':list(new),'full_graphics_packs_recovered':0,'note':'Exact bytes only. Newly recovered source retained in private archive; GLB embedded image spans matched exact pinned byte length and SHA, never generated import metadata.'})
Path('recovery11/evidence/combined-source-recovery.json').write_text(json.dumps(ledger,indent=2))
print('RESULT:',count,'/',len(pins),'NEW',len(new),'MISSING',len(pins)-count)
