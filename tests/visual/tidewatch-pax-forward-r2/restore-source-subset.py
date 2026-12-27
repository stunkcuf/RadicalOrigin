#!/usr/bin/env python3
"""Reconstruct original 3256 game source and a strictly partial code-only WIP.
Never exports or touches any live state. Existing destination is refused.
Read the matching recovery manifest and exact archived inputs before running.
"""
import argparse, hashlib, json, pathlib, shutil, subprocess, zipfile
def digest(p,algorithm="sha256"):
    h=hashlib.new(algorithm)
    with p.open("rb") as f:
        for b in iter(lambda:f.read(1024*1024),b""):h.update(b)
    return h.hexdigest()
def verify_patch(p,entry):
    assert digest(p)==entry["sha256"],f"SHA mismatch: {p}"
    data=p.read_bytes()
    blob=hashlib.sha1(f"blob {len(data)}\0".encode()+data).hexdigest()
    assert blob==entry["gitBlob"],f"git blob mismatch: {p}"
def apply(p,dst,includes):
    flags=["--include="+s for s in includes]
    subprocess.run(["git","apply","--check",*flags,str(p.resolve())],cwd=dst,check=True)
    subprocess.run(["git","apply",*flags,str(p.resolve())],cwd=dst,check=True)
def main():
    ap=argparse.ArgumentParser()
    for name in ["archive","release_chain","release_patches","wip_manifest","wip_repo","current_pins","dest"]:ap.add_argument(name,type=pathlib.Path)
    a=ap.parse_args()
    assert not a.dest.exists(),"new isolated destination required"
    chain=json.loads(a.release_chain.read_text())
    wip=json.loads(a.wip_manifest.read_text())
    pins=json.loads(a.current_pins.read_text())["files"]
    assert digest(a.archive)==chain["archiveSha256"]==wip["archive_sha256"]
    assert len(chain["patches"])==128
    for entry in chain["patches"]:verify_patch(a.release_patches/entry["file"],entry)
    for entry in wip["applied_patches"]:verify_patch(a.wip_repo/entry["path"],entry)
    a.dest.mkdir(parents=True)
    count=0
    prefix="source-project/game/"
    with zipfile.ZipFile(a.archive) as z:
        for member in z.infolist():
            if not member.filename.startswith(prefix) or member.is_dir():continue
            rel=pathlib.PurePosixPath(member.filename.removeprefix("source-project/"))
            assert not rel.is_absolute() and ".." not in rel.parts
            target=a.dest.joinpath(*rel.parts);target.parent.mkdir(parents=True,exist_ok=True)
            with z.open(member) as f,target.open("wb") as g:shutil.copyfileobj(f,g)
            count+=1
    for entry in chain["patches"]:apply(a.release_patches/entry["file"],a.dest,["game/**"])
    assert digest(a.dest/"game/trial_sim.gd")==wip["exact_sim_sha256"]
    for i,entry in enumerate(wip["applied_patches"]):
        apply(a.wip_repo/entry["path"],a.dest,entry["includes"])
        if i==2:
            assert digest(a.dest/"game/trial_runtime.gd")==wip["art_trace_runtime_sha256"]
    exact=[];missing=[];different=[]
    for name,meta in pins.items():
        f=a.dest/"game"/name
        if not f.is_file():missing.append(name)
        elif digest(f)!=meta["sha256"] or f.stat().st_size!=meta["bytes"]:different.append(name)
        else:exact.append(name)
    assert sorted(exact)==sorted(wip["verified_subset"])
    assert len(missing)==wip["missing_count"] and len(different)==wip["different_count"]
    print(json.dumps({"status":"PARTIAL SOURCE ONLY — no export or release",
                      "archive_game_files":count,"verified_release_patches":len(chain["patches"]),
                      "verified_partial_wip_pins":len(exact),"missing":len(missing),"different":len(different)},indent=2))
if __name__=="__main__":main()
