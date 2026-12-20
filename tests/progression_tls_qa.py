"""Disposable two-identity TLS checkpoint migration and optional rollback drill, never live."""
import argparse
import hashlib
import json
import os
import re
from pathlib import Path
import subprocess
import shutil
import sys
import tempfile

ROOT=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(ROOT/"scripts"))
import realm_live as live
import realm_snapshot as cold
from issue_pass import issue
from prepare_native_authority import prepare
from supplies_live_qa import wait

CURRENT_BUILD=int(re.search(r"const BUILD:?\s*:?=\s*(\d+)", (ROOT/"game/release_info.gd").read_text()).group(1))

def run(old, candidate, pack, fallback=None, pictures=None, worker_vault=None, prior_build=3019, candidate_build=CURRENT_BUILD):
    if worker_vault and prior_build != 3019:
        raise ValueError("Worker vault legacy fixture requires historical 3019; use native supervised path for prior-live testing")
    with tempfile.TemporaryDirectory(prefix="radical-progression-") as temp:
        base=Path(temp)
        source=base/"seed"
        source.mkdir()
        passes=dict(zip(("Aster","Briar"),issue(source/cold.POLICY,2)))
        ids={n:hashlib.sha256(hashlib.sha256(("Eldryth/1/"+v).encode()).hexdigest().encode()).hexdigest() for n,v in passes.items()}
        (source/cold.LEDGER).write_text(json.dumps(dict(version=10 if prior_build==3019 else 12,profiles={})))
        (source/cold.WORLD).write_bytes(live.EMPTY_MAP)
        (source/cold.BINDING).write_text("127.0.0.1:24781\n")
        snapshot=base/"old"
        cold.backup(source,snapshot)
        db=base/"checkpoint.db"
        live.seed(snapshot,db)
        native_pins={}
        if worker_vault:
            # Use the real pinned engine and exact original/candidate/recovery
            # native exports. Only the Cloudflare storage/network bindings are
            # modeled locally. The real host.mjs reconstructs and starts ELF.
            manifest=json.loads((ROOT/f"updates/candidates/{candidate_build}.json").read_text())
            historical=json.loads((ROOT/"hosting/cloudflare/evidence/3019-deployment-only.json").read_text())["candidate"]
            old_pin=dict(build=3019,bytes=old.stat().st_size-75827976,
                         sha256=historical["tailSha256"],executableSha256=historical["executableSha256"],chunkBytes=720000)
            binaries=[(old,old_pin),(candidate,manifest["native"])]
            if fallback: binaries.append((fallback,manifest["recovery"]["native"]))
            original=worker_vault.read_bytes()
            for binary,pin in binaries:
                tail,actual=prepare(original,binary.read_bytes(),pin)
                assert pin==actual, "Native pin mismatch"
                tailpath=base/(pin["sha256"]+".pck")
                pinpath=base/(pin["sha256"]+".json")
                tailpath.write_bytes(tail)
                pinpath.write_text(json.dumps(pin))
                native_pins[binary]=(tailpath,pinpath)
            (base/"tls").mkdir()

        phases = [
            ("legacy",old,[("Aster","old"),("Briar","old")]),
            ("upgrade",candidate,[("Aster","earn"),("Briar","resume")]),
            ("restart",candidate,[("Aster","resume"),("Briar","resume")]),
        ]
        if fallback:
            phases += [("rollback",fallback,[("Aster","rollback"),("Briar","rollback")]),
                       ("rollback-view",fallback,[("Aster","rollback-view")]),
                       ("forward",candidate,[("Aster","forward"),("Briar","forward")]),
                       ("final",candidate,[("Aster","final"),("Briar","final")])]
        previous = None
        for phase,binary,clients in phases:
            credentials=base/("cert-"+phase)
            credentials.mkdir()
            subprocess.run(["openssl","req","-x509","-newkey","rsa:2048","-nodes","-days","1","-keyout",credentials/"eldryth.key","-out",credentials/"eldryth.crt","-subj","/CN=localhost","-addext","subjectAltName=DNS:localhost"],check=True,capture_output=True)
            log=base/("authority-"+phase+".log")
            with log.open("w") as stream:
                if worker_vault:
                    for file in credentials.iterdir(): shutil.copyfile(file,base/"tls"/file.name)
                    runtime=base/("host-"+phase)
                    runtime.mkdir()
                    host_env=dict(os.environ,XDG_DATA_HOME=str(runtime),XDG_CONFIG_HOME=str(runtime),XDG_CACHE_HOME=str(runtime))
                    host_phase="first" if phase=="legacy" else ("rollback" if phase=="rollback" else "second")
                    proc=subprocess.Popen(["node",ROOT/"tests/cloud_host_qa.mjs",worker_vault,base,host_phase,*native_pins[binary]],env=host_env,stdout=stream,stderr=subprocess.STDOUT)
                else:
                    proc=subprocess.Popen([sys.executable,"-Bu",ROOT/"scripts/realm_live.py",db,"serve",binary,credentials],stdout=stream,stderr=subprocess.STDOUT)
            try:
                wait(proc,log,"Eldryth TLS ready")
                for hero,mode in clients:
                    client=base/f"progression-client-{phase}-{hero}"
                    auth=client/"godot/app_userdata/Radical Origins"
                    auth.mkdir(parents=True)
                    (auth/"test.pass").write_text(passes[hero])
                    (auth/"eldryth_test_ca.crt").write_bytes((credentials/"eldryth.crt").read_bytes())
                    env=dict(os.environ,XDG_DATA_HOME=str(client),XDG_CONFIG_HOME=str(client),XDG_CACHE_HOME=str(client),
                             REALM_QA_PRIOR_BUILD=str(prior_build),REALM_QA_CANDIDATE_BUILD=str(candidate_build))
                    capture = pictures is not None and phase in ("rollback-view","final")
                    options = ["--audio-driver","Dummy","--resolution","1280x720","--max-fps","30","--disable-vsync"] if capture else ["--headless"]
                    args = ["--isolated-local-qa",mode,hero] + ([str(pictures)] if capture else [])
                    result=subprocess.run(["godot",*options,"--main-pack",pack,"--script",ROOT/"tests/progression_tls_qa.gd","--",*args],env=env,stdout=subprocess.PIPE,stderr=subprocess.STDOUT,text=True,timeout=230)
                    print(result.stdout,flush=True)
                    if result.returncode or "SCRIPT ERROR" in result.stdout: raise AssertionError("Failed client: "+phase+" "+hero)
            finally:
                proc.terminate()
                proc.wait(timeout=10)
            assert "checkpoint unavailable" not in log.read_text(),log.read_text()[-1000:]
            if worker_vault:
                files=json.loads((base/"test-vault.json").read_text())["files"]
            else:
                with live.writer(db) as conn: files=live.read_state(conn)
            # Same assertions for the SQLite and real JS-bridge fixtures.
            ledger=json.loads(files[cold.LEDGER])
            assert ledger["version"]==(11 if phase=="legacy" and prior_build==3019 else 12)
            assert set(ledger["profiles"])==set(ids.values())
            for name,key in ids.items():
                profile=ledger["profiles"][key]
                assert profile["name"]==name and profile["supplies"][0]==1
                commission_count = (2 if name=="Aster" else 0) if phase in ("upgrade","restart") else 0
                if phase in ("rollback","rollback-view","forward","final"):
                    commission_count = 3 if name=="Aster" else (2 if phase in ("forward","final") else 1)
                assert profile["commissions"]==commission_count
                assert not profile["commission_active"] and profile["ore"]==profile["seal"]==0
                if phase!="legacy" or prior_build!=3019:
                    expected=[130,1,0,0] if name=="Aster" and phase!="legacy" else ([65,0,0,0] if phase in ("forward","final") else [0,0,0,0])
                    assert profile["advancement"]==expected, (phase,name,profile["advancement"])
                if previous is not None:
                    before=json.loads(previous[cold.LEDGER])["profiles"][key]
                    # Identity, race/class, stock, gear and all unrelated progression retained.
                    for field,value in before.items():
                        if field not in ("commissions","aether","advancement"):
                            assert profile[field]==value, (phase,name,field)
                    assert profile["aether"]>=before["aether"]
                    if profile["commissions"]>before["commissions"]:
                        assert profile["aether"]>before["aether"]
                # Map records cannot lose surveyed bits through a cold restart.
                if previous is not None:
                    for file in (cold.WORLD, cold.WORLD+"."+key+".fog"):
                        old_map,new_map=json.loads(previous[file]),json.loads(files[file])
                        for field in ("rows","broad"):
                            assert all(int(a)&int(b)==int(a) for a,b in zip(old_map[field],new_map[field])), (phase,name,field)
                        for field in ("towns","provinces"):
                            assert int(old_map[field])&int(new_map[field])==int(old_map[field])
            previous=files
            print("PASS: durable",phase,"schema",ledger["version"],"unchanged identities and independent advancement",flush=True)
        print(f"PASS: actual {prior_build} -> {candidate_build} -> {candidate_build} cold TLS checkpoint upgrade; same two identities, supplies, quest completion and trained rank")
        if fallback:
            print("PASS: actual v12 -> recovery 3019 -> v12 with two independent identities, recovery commission rewards, preserved XP/rank, resumed XP and cold restore")
if __name__=="__main__":
    parser=argparse.ArgumentParser(description=__doc__)
    for arg in ("old","candidate","pack"):
        parser.add_argument(arg,type=lambda p: Path(p).resolve(strict=True))
    parser.add_argument("--fallback",type=lambda p: Path(p).resolve(strict=True))
    parser.add_argument("--pictures",type=Path)
    parser.add_argument("--worker-vault",type=lambda p: Path(p).resolve(strict=True),help="Exact original Linux ELF for local real host.mjs / JS vault drill")
    parser.add_argument("--prior-build",type=int,default=3019)
    parser.add_argument("--candidate-build",type=int,default=CURRENT_BUILD)
    args=parser.parse_args()
    if args.pictures:
        args.pictures=args.pictures.resolve()
        args.pictures.mkdir(mode=0o700)
    run(args.old,args.candidate,args.pack,args.fallback,args.pictures,args.worker_vault,args.prior_build,args.candidate_build)
