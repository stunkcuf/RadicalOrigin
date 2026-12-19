"""Real Godot TLS client + native checkpoint authority, isolated v10 -> v11."""
import hashlib
import json
import os
import subprocess
import sys
import tempfile
import time
from pathlib import Path

ROOT=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(ROOT/"scripts"))
import realm_live as live
import realm_snapshot as cold
from issue_pass import issue

def wait(proc,log,marker):
    deadline=time.monotonic()+35
    while time.monotonic()<deadline:
        if marker in log.read_text(): return
        if proc.poll() is not None: break
        time.sleep(.1)
    raise RuntimeError("Authority failed to start: "+log.read_text()[-1200:])

def run(binary,pack,fallback=None,pictures=None):
    expected_schema=int(os.environ.get("REALM_EXPECT_SCHEMA","11"))
    with tempfile.TemporaryDirectory(prefix="radical-supplies-") as temp:
        base=Path(temp)
        source=base/"seed"
        source.mkdir()
        pass_=issue(source/cold.POLICY,1)[0]
        identity=hashlib.sha256(hashlib.sha256(("Eldryth/1/"+pass_).encode()).hexdigest().encode()).hexdigest()
        (source/cold.LEDGER).write_text('{"version":10,"profiles":{}}')
        (source/cold.WORLD).write_bytes(live.EMPTY_MAP)
        (source/cold.BINDING).write_text("127.0.0.1:24781\n")
        snapshot=base/"old"
        cold.backup(source,snapshot)
        db=base/"checkpoint.db"
        live.seed(snapshot,db)
        phases=[("new",[0,0,1],binary)]
        if fallback:
            phases+= [("fallback",[0,0,1],fallback),("forward",[0,0,0],binary)]
        else:
            phases+= [("resume",[0,0,0],binary)]
        for mode,expected,authority in phases:
            credentials=base/("cert-"+mode)
            credentials.mkdir()
            subprocess.run(["openssl","req","-x509","-newkey","rsa:2048","-nodes","-days","1","-keyout",credentials/"eldryth.key","-out",credentials/"eldryth.crt","-subj","/CN=localhost","-addext","subjectAltName=DNS:localhost"],check=True,capture_output=True)
            log=base/("authority-"+mode+".log")
            with log.open("w") as stream:
                proc=subprocess.Popen([sys.executable,"-Bu",ROOT/"scripts/realm_live.py",db,"serve",authority,credentials],stdout=stream,stderr=subprocess.STDOUT)
            try:
                wait(proc,log,"Eldryth TLS ready")
                client=base/("supplies-client-"+mode)
                auth=client/"godot/app_userdata/Radical Origins"
                auth.mkdir(parents=True)
                (auth/"test.pass").write_text(pass_)
                (auth/"eldryth_test_ca.crt").write_bytes((credentials/"eldryth.crt").read_bytes())
                env=dict(os.environ,XDG_DATA_HOME=str(client),XDG_CONFIG_HOME=str(client),XDG_CACHE_HOME=str(client))
                graphical=pictures is not None and mode in ("fallback","forward")
                render=["--disable-vsync","--max-fps","30","--audio-driver","Dummy","--resolution","1280x720"] if graphical else ["--headless"]
                extra=[str(pictures)] if graphical else []
                result=subprocess.run(["godot",*render,"--main-pack",pack,"--script",ROOT/"tests/supplies_live_qa.gd","--","--isolated-local-qa",mode,*extra],env=env,text=True,stdout=subprocess.PIPE,stderr=subprocess.STDOUT,timeout=210)
                print(result.stdout,flush=True)
                if result.returncode!=0 or "SCRIPT ERROR" in result.stdout:
                    print(log.read_text()[-1800:],flush=True)
                    raise AssertionError("Client phase failed: "+mode)
            finally:
                proc.terminate()
                proc.wait(timeout=10)
            assert "checkpoint unavailable" not in log.read_text(),log.read_text()[-1000:]
            with live.writer(db) as conn:
                files=live.read_state(conn)
                ledger=json.loads(files[cold.LEDGER])
                assert ledger["version"]==expected_schema and set(ledger["profiles"])=={identity}
                hero=ledger["profiles"][identity]
                assert hero["supplies"]==expected and hero["name"]=="Aster" and hero["style"]==1 and hero["people"]==4
                assert hero["commissions"]==0 and hero["story"]==[0]*8 and hero["aether"]==0
                assert hero["commission_active"]==(mode in ("fallback","forward"))
                assert hero["ore"]==int(mode in ("fallback","forward"))
                print("PASS: durable",mode,"ledger v"+str(expected_schema)+", same hero, stock",hero["supplies"],"commission",hero["commission_active"],"ore",hero["ore"],flush=True)
        print("PASS: supervised native checkpoint, v10 -> v"+str(expected_schema)+", new TLS certificate, cold restart, same identity, actual tonic use persisted")
        if fallback:
            print("PASS: 3019 -> compatibility 3018 -> 3019; v11 inventory survived actual rollback gameplay and cold forward recovery")
if __name__=="__main__":
    paths=[Path(arg).resolve(strict=True) for arg in sys.argv[1:]]
    run(*paths)
