"""Verify existing boot parts, then reconstruct the exact native authority."""
from pathlib import Path
import base64, gzip, hashlib, struct, json,sys
d=Path(sys.argv[1])
blob=b"".join(base64.b64decode((d/f"boot-{i}.b64").read_text()) for i in range(51))
raw=gzip.decompress(blob)
h=lambda b:hashlib.sha256(b).hexdigest()
assert h(raw)=="e9698110dde51053067832e82d24a9a0fda2e494f4f1dd1ff481ada70f071728"
prefix=bytearray(raw[:75827976]);pack=(d/"native.pck").read_bytes()
tail=pack+struct.pack("<Q",len(pack))+b"GDPC";struct.pack_into("<Q",prefix,75826792,len(tail))
exe=prefix+tail
(d/"authority").write_bytes(exe);(d/"authority").chmod(0o700)
pins={"pack":{"build":3148,"bytes":len(pack),"sha256":h(pack),"chunkBytes":720000},"native":{"build":3148,"bytes":len(tail),"sha256":h(tail),"executableSha256":h(exe),"chunkBytes":720000}}
(d/"pins.json").write_text(json.dumps(pins,indent=2)+"\n")
print(json.dumps(pins,indent=2))
