import argparse, pathlib, hashlib, json, zipfile, subprocess

# Test-only selected code reconstruction. No media reads, save or live writes.
a=argparse.ArgumentParser()
for x in ["archive","chain","patch_dir","fixture","destination","report"]:a.add_argument(x,type=pathlib.Path)
a=a.parse_args()
DST=a.destination
FILES=["trial_protocol.gd","realm_hub_pages.gd","realm_survey.gd","realm_store.gd","trial_sim.gd"]
archive=a.archive
chain=json.loads(a.chain.read_text())
def sha(p):
 h=hashlib.sha256()
 with p.open("rb") as f:
  for chunk in iter(lambda:f.read(1024*1024),b""):h.update(chunk)
 return h.hexdigest()
def blob(data):return hashlib.sha1(f"blob {len(data)}\0".encode()+data).hexdigest()
assert sha(archive)==chain["archiveSha256"]
assert len(chain["patches"])==128
DST.mkdir(exist_ok=False);(DST/"game").mkdir()
with zipfile.ZipFile(archive) as z:
 for name in FILES:
  (DST/"game"/name).write_bytes(z.read("source-project/game/"+name))
touched={n:[] for n in FILES}
for e in chain["patches"]:
 f=a.patch_dir/e["file"]
 b=f.read_bytes()
 assert hashlib.sha256(b).hexdigest()==e["sha256"] and blob(b)==e["gitBlob"],e["file"]
 for n in FILES:
  if not any(line.split(b"\t")[0] in [f"--- a/game/{n}".encode(),f"+++ b/game/{n}".encode()] for line in b.splitlines()):continue
  cmd=["git","apply","--include=game/"+n]
  subprocess.run(cmd+["--check",str(f.resolve())],cwd=DST,check=True)
  subprocess.run(cmd+[str(f.resolve())],cwd=DST,check=True)
  touched[n].append(e["file"])
files={}
for name in FILES:
 p=DST/"game"/name
 q=a.fixture/name
 assert sha(p)==sha(q),name
 files[name]={"sha256":sha(p),"git_blob":blob(p.read_bytes()),"patches":touched[name]}
result={"status":"selected exact source chain reconstruction only","archive_sha256":chain["archiveSha256"],"patch_count":len(chain["patches"]),"files":files}
a.report.write_text(json.dumps(result,indent=2)+"\n")
print(json.dumps(result,indent=2))
