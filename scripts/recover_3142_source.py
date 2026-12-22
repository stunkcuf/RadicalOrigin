#!/usr/bin/env python3
"""Recreate the editable 3142 game tree from already retained, authorized sources.
No network, save data, credentials, deployment, or player installation.
"""
import argparse, hashlib, json, re, shutil, struct, subprocess
from pathlib import Path
from zipfile import ZipFile

BASE_SHA="884937b85e7c04d8e978f855b7fef1d553550a4db729f3eddb893f2518996baa"
PATCHES=[
("3129-awakening-audio.patch","39be9fa7b71de08f253ef3df121a5b3c8e0c9a89"),
("3130-witness-trail.patch","e1b89bbb32f7eda18c72616161d8054ba544c87e"),
("3131-threefold-accord.patch","f938acb5ad52ee4435cd3d7debabff3e4cc6b793"),
("3132-accord-masteries.patch","8e8532b184a7f36979b7797ecdb7415f5c01caa1"),
("3133-accord-field-techniques.patch","ae866f1e2db471ff948f0603b675eeb17f86d006"),
("3134-awakening.patch","f39fad2b5ea3ab7545da73fdb466ac843c46bd8f"),
("3135-awakening.patch","811752bcdbf5024fa89e5b7b43195c697201d139"),
("3136-stonewake.patch","855c2f5120b9ce0ce81b1405c19059c7efe61f5f"),
("3137-roster.patch","77110f822aded167d48300099b6a3010f293f247"),
("3138-trails.patch","4fa16e6deec66034ed1f629ffcbda9a3aca255a3"),
("3140-footing.patch","5d3fefdd986051d5f01b44c0c251ee0dd172aadb"),
("3140-field.patch","5fca5b902c573972306d589b88bf797038a2920a"),
("3141-encounters.patch","b1bbf8661447a3aa3e6e2558fe07c3cf26468e15"),
("3142-courts.patch","07192cf4f607d852710bb5a72927df588b3a03f7"),
]
COMBAT="RadicalOrigins-EldrythCombatReview-v1-Source.zip"

def digest(p):
 with p.open("rb") as f:return hashlib.file_digest(f,"sha256").hexdigest()

def restore(base,patchdir,handoffs,portal,out):
 if out.exists():raise SystemExit("Destination must be new.")
 if digest(base)!=BASE_SHA:raise SystemExit("Wrong archived 3128 source bytes.")
 out.mkdir(parents=True)
 with ZipFile(base) as z:
  for i in z.infolist():
   if not i.filename.startswith("source-project/"):continue
   p=out/i.filename.removeprefix("source-project/")
   if not p.resolve().is_relative_to(out.resolve()):raise ValueError("Unsafe path")
   if i.is_dir():p.mkdir(parents=True,exist_ok=True);continue
   p.parent.mkdir(parents=True,exist_ok=True)
   with z.open(i) as f,p.open("wb") as dst:shutil.copyfileobj(f,dst)
 for name,sha in PATCHES:
  p=patchdir/name;raw=p.read_bytes()
  if hashlib.sha1(b"blob "+str(len(raw)).encode()+b"\0"+raw).hexdigest()!=sha:raise ValueError("Patch identity "+name)
  opts=["--exclude=ROADMAP.md","--exclude=docs/*","--exclude=tests/evidence/*"] if name[:4]>="3132" else []
  subprocess.run(["git","apply","--check",*opts,str(p.resolve())],cwd=out,check=True)
  subprocess.run(["git","apply",*opts,str(p.resolve())],cwd=out,check=True)
 assets=out/"game/assets"
 wanted={}
 manifests=list(assets.rglob("*SHA256*.txt"))
 for mf in manifests:
  for line in mf.read_text().splitlines():
   r=line.split(None,1)
   if len(r)==2 and len(r[0])==64 and r[1].strip().endswith(".glb"):
    target=mf.parent/r[1].strip()
    if not target.exists() or digest(target)!=r[0]:wanted.setdefault(r[0],[]).append(target)
 missing=sum(map(len,wanted.values()))
 for folder in ("model-sources","public"):
  for p in (portal/folder).rglob("*.glb"):
   if not wanted:break
   if not p.is_file():continue
   h=digest(p)
   if h in wanted:
    for dst in wanted.pop(h):shutil.copyfile(p,dst)
 for archive in handoffs.glob("*.zip"):
  with ZipFile(archive) as z:
   for i in z.infolist():
    if not i.filename.endswith(".glb"):continue
    blob=z.read(i);h=hashlib.sha256(blob).hexdigest()
    for dst in wanted.pop(h,[]):dst.write_bytes(blob)
 if wanted:
  raise ValueError("Unresolved approved assets: "+str(wanted))
 lods=out/"game/lods";lods.mkdir(exist_ok=True)
 with ZipFile(handoffs/COMBAT) as z:
  for n in z.namelist():
   if n.startswith("project/lods/") and n.endswith(".res"):(lods/Path(n).name).write_bytes(z.read(n))
 if len(list(lods.glob("*.res")))!=5:raise ValueError("Original roster LOD libraries missing")
 absent={p.with_suffix("") for p in assets.rglob("*.import") if not p.with_suffix("").is_file()}
 textures=0
 for glb in assets.rglob("*.glb"):
  b=glb.read_bytes();n,t=struct.unpack_from("<II",b,12);j=json.loads(b[20:20+n]);offset=20+n+8
  for i in j.get("images",[]):
   if "bufferView" not in i:continue
   name=re.sub(r'[<>:"/\\|?*]',"_",i.get("name",""))
   ext={"image/png":".png","image/jpeg":".jpg","image/webp":".webp"}.get(i.get("mimeType"),"")
   dst=glb.parent/(glb.stem+"_"+name+ext)
   if dst not in absent:continue
   v=j["bufferViews"][i["bufferView"]]
   if v.get("buffer",0)!=0:raise ValueError("Unexpected external buffer")
   start=offset+v.get("byteOffset",0);dst.write_bytes(b[start:start+v["byteLength"]]);absent.remove(dst);textures+=1
 if absent:raise ValueError("Missing texture imports "+str(absent))
 wav=assets/"awakening/the_awakening_audio.wav"
 subprocess.run(["ffmpeg","-v","error","-i",str(assets/"awakening/the_awakening.ogv"),"-map","0:a:0","-c:a","pcm_s16le",str(wav)],check=True)
 if digest(wav)!="df03226fc0232c31ff4b9862b58beb0a2aaec085f8e4f5e69d2e874cdaf421f2":raise ValueError("PCM bytes differ")
 print("RESTORED",len(PATCHES),"verified patches;",missing,"GLBs;",textures,"embedded textures; five LOD libraries.")
 print("First Godot editor import may create the WAV import descriptor. Set compress/mode=0 and reimport before exporting. Do not publish a repack under build 3142.")

if __name__=="__main__":
 p=argparse.ArgumentParser(description=__doc__)
 for key in ("base","patchdir","handoffs","portal","out"):p.add_argument("--"+key,type=Path,required=True)
 a=p.parse_args()
 restore(a.base.resolve(),a.patchdir.resolve(),a.handoffs.resolve(),a.portal.resolve(),a.out.resolve())
