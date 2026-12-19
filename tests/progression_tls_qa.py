"""Disposable two-identity 3019 -> 3040 TLS checkpoint migration, never live."""
import hashlib
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile

ROOT=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(ROOT/"scripts"))
import realm_live as live
import realm_snapshot as cold
from issue_pass import issue
from supplies_live_qa import wait

def run(old, candidate, pack):
    with tempfile.TemporaryDirectory(prefix="radical-progression-") as temp:
        base=Path(temp)
        source=base/"seed"
        source.mkdir()
        passes=dict(zip(("Aster","Briar"),issue(source/cold.POLICY,2)))
        ids={n:hashlib.sha256(hashlib.sha256(("Eldryth/1/"+v).encode()).hexdigest().encode()).hexdigest() for n,v in passes.items()}
        (source/cold.LEDGER).write_text('{"version":10,"profiles":{}}')
        (source/cold.WORLD).write_bytes(live.EMPTY_MAP)
        (source/cold.BINDING).write_text("127.0.0.1:24781\n")
        snapshot=base/"old"
        cold.backup(source,snapshot)
        db=base/"checkpoint.db"
        live.seed(snapshot,db)
        for phase,binary,clients in (
            ("legacy",old,[("Aster","old"),("Briar","old")]),
            ("upgrade",candidate,[("Aster","earn"),("Briar","resume")]),
            ("restart",candidate,[("Aster","resume"),("Briar","resume")]),
        ):
            credentials=base/("cert-"+phase)
            credentials.mkdir()
            subprocess.run(["openssl","req","-x509","-newkey","rsa:2048","-nodes","-days","1","-keyout",credentials/"eldryth.key","-out",credentials/"eldryth.crt","-subj","/CN=localhost","-addext","subjectAltName=DNS:localhost"],check=True,capture_output=True)
            log=base/("authority-"+phase+".log")
            with log.open("w") as stream:
                proc=subprocess.Popen([sys.executable,"-Bu",ROOT/"scripts/realm_live.py",db,"serve",binary,credentials],stdout=stream,stderr=subprocess.STDOUT)
            try:
                wait(proc,log,"Eldryth TLS ready")
                for hero,mode in clients:
                    client=base/f"progression-client-{phase}-{hero}"
                    auth=client/"godot/app_userdata/Radical Origins"
                    auth.mkdir(parents=True)
                    (auth/"test.pass").write_text(passes[hero])
                    (auth/"eldryth_test_ca.crt").write_bytes((credentials/"eldryth.crt").read_bytes())
                    env=dict(os.environ,XDG_DATA_HOME=str(client),XDG_CONFIG_HOME=str(client),XDG_CACHE_HOME=str(client))
                    result=subprocess.run(["godot","--headless","--main-pack",pack,"--script",ROOT/"tests/progression_tls_qa.gd","--","--isolated-local-qa",mode,hero],env=env,stdout=subprocess.PIPE,stderr=subprocess.STDOUT,text=True,timeout=180)
                    print(result.stdout,flush=True)
                    if result.returncode or "SCRIPT ERROR" in result.stdout: raise AssertionError("Failed client: "+phase+" "+hero)
            finally:
                proc.terminate()
                proc.wait(timeout=10)
            assert "checkpoint unavailable" not in log.read_text(),log.read_text()[-1000:]
            with live.writer(db) as conn:
                ledger=json.loads(live.read_state(conn)[cold.LEDGER])
                assert ledger["version"]==(11 if phase=="legacy" else 12)
                assert set(ledger["profiles"])==set(ids.values())
                for name,key in ids.items():
                    profile=ledger["profiles"][key]
                    assert profile["name"]==name and profile["supplies"][0]==1
                    if phase!="legacy": assert profile["advancement"]==([130,1,0,0] if name=="Aster" else [0,0,0,0])
                print("PASS: durable",phase,"schema",ledger["version"],"unchanged identities and independent advancement",flush=True)
        print("PASS: actual 3019 -> 3040 -> 3040 cold TLS checkpoint upgrade; same two identities, supplies, quest completion and trained rank")
if __name__=="__main__":
    run(*(Path(arg).resolve(strict=True) for arg in sys.argv[1:]))
