#!/usr/bin/env python3
"""Read-only offline input check, not asset extraction or a game screenshot.
Only read exact 3255 graphics pack filenames in an authorized existing cache.
No download, token handling, writes to game/cache, replacement, or live mutation.
A present import target is not a loaded/visually tested model. Report fail closed.
"""
import argparse
from pathlib import Path, PurePosixPath
import hashlib, struct, json, re

# Same six packs and mount order as the verified 3255 bridge.
PINS = (
    (3138, 143991700, "b26e3969487d296906089040d2222b1ec270b9b56fb34d2f5e5e3c48c9219cc3"),
    (3137, 97020536, "3327b095afc934ee88816a8f7b9a508bd91d4c31af633676f66a964f43b5ea70"),
    (3138, 52369928, "c52d010a65d319ed3042c89a339fe423eb05e2269a400243ae1e510ba827baf8"),
    (3140, 82105100, "cdb188e869effd19641b96eef7002d660ee2c288b23dbc5abc7f7fbb00936bf4"),
    (3141, 144970692, "0a9b40d61b0e8715c5a751e3cc6607c33ea3d7ed7ed649a136009bc30ad53f64"),
    (3142, 24722152, "4f71fd42de4c1b69ec4c592f9a0da1083159e808fa0cdd18a1e0bb11d5f45e98"),
)
def index_verified(path, size, digest):
    b = path.read_bytes()
    if len(b)!=size or hashlib.sha256(b).hexdigest()!=digest:
        raise ValueError("size/hash mismatch")
    if b[:8] != b"GDPC\x04\x00\x00\x00":
        raise ValueError("unsupported format")
    base, idx=struct.unpack_from("<QQ",b,24)
    if not 104<=base<=idx<=len(b)-4: raise ValueError("index position")
    count,=struct.unpack_from("<I",b,idx)
    if not 1<=count<=100000: raise ValueError("entry count")
    names=set(); pos=idx+4
    for _ in range(count):
        n,=struct.unpack_from("<I",b,pos);pos+=4
        if not 1<=n<=8192 or pos+n+36>len(b): raise ValueError("entry bounds")
        name=b[pos:pos+n].rstrip(b"\0").decode();pos+=n
        off,sz=struct.unpack_from("<QQ",b,pos); md5=b[pos+16:pos+32]; flags,=struct.unpack_from("<I",b,pos+32);pos+=36
        # Fail closed on encrypted/removal/other unsupported flag. Do not extract.
        name=name.removeprefix("res://")
        parts=PurePosixPath(name)
        if not name or parts.is_absolute() or ".." in parts.parts or "\\" in name or flags or name in names or base+off+sz>idx:
            raise ValueError("unsupported/unsafe entry")
        if hashlib.md5(memoryview(b)[base+off:base+off+sz]).digest()!=md5: raise ValueError("entry digest")
        names.add(name)
    return names

def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--cache",type=Path,required=True)
    p.add_argument("--source",type=Path,required=True)
    p.add_argument("--report",type=Path,required=True)
    a=p.parse_args()
    source=a.source.resolve(); cache=a.cache.resolve(); report=a.report.resolve()
    if report.is_relative_to(source) or report.is_relative_to(cache):
        p.error("report must be outside source and cache")
    available={}; packs=[]
    for build,size,digest in PINS:
        name=f"{build}-{digest}.pck"; path=cache/name
        row={"build":build,"bytes":size,"sha256":digest,"filename":name,"status":"ABSENT"}
        if path.is_file():
            try:
                names=index_verified(path,size,digest)
                row.update(status="VERIFIED",entries=len(names))
                for n in names: available[n]=build
            except (ValueError, OSError, struct.error, UnicodeError) as e: row.update(status="REJECTED",reason=str(e))
        packs.append(row)
    unresolved=[]
    for f in sorted(source.rglob("*.glb.import")):
        if ".godot" in f.relative_to(source).parts: continue
        m=re.search(r'^path="res://([^"]+)"',f.read_text(),re.M)
        target=m.group(1) if m else None
        if target is None or not (source/target).is_file():
            unresolved.append({"import":str(f.relative_to(source)),"target":target,"verified_pack_build":available.get(target)})
    full=all(r["status"]=="VERIFIED" for r in packs)
    covered=sum(r["verified_pack_build"] is not None for r in unresolved)
    result={"status":"INDEX_COVERAGE_ONLY_REQUIRES_ACTUAL_RESOURCE_LOAD_AND_GRAPHICS_QA" if full and covered==len(unresolved) else "BLOCKED_PACK_OR_IMPORT_COVERAGE", "packs":packs,"unresolved_imports":unresolved,"verified_pack_count":sum(r["status"]=="VERIFIED" for r in packs),"covered_import_targets":covered,"unresolved_count":len(unresolved),"required_graphics_bytes":sum(r["bytes"] for r in packs)}
    report.write_text(json.dumps(result,indent=2)+"\n")
    print(result["status"],result["verified_pack_count"],"/6 exact packs;",covered,"/",len(unresolved),"missing import targets covered")
    return 0 if full and covered==len(unresolved) else 3
if __name__=="__main__": raise SystemExit(main())
