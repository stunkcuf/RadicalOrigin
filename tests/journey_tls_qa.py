#!/usr/bin/env python3
"""Two-person isolated real TLS realm, original 3064/3065 and current 3066.
Actual mixed-client journey selection and acknowledged mastery training.
Restart, exact prior recovery, earn new resin, and forward without save rewind.
"""
import hashlib,json,os,subprocess,sys,tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(ROOT/"scripts"))
import realm_live as live
import realm_snapshot as cold
from issue_pass import issue
from supplies_live_qa import wait

def main(old,candidate,recovery,pack,oldpack,prior_build=3065):
    with tempfile.TemporaryDirectory(prefix="journey-tls-") as temp:
        base=Path(temp);seed=base/"seed";seed.mkdir();flags=base/"flags";flags.mkdir()
        names=("Rook","Aster")
        passes=dict(zip(names,issue(seed/cold.POLICY,2)))
        ids={n:hashlib.sha256(hashlib.sha256(("Eldryth/1/"+v).encode()).hexdigest().encode()).hexdigest() for n,v in passes.items()}
        heroes={}
        for name in names:
            rich=name=="Rook"
            gear=[3,2]
            heroes[ids[name]]=dict(name=name,people=2 if rich else 4,style=1,clears=0,ore=0,seal=0,commission_active=False,commissions=2,expeditions=1,atlas=0,heartwood=0 if rich else 1,aether=0,relics=0,relic=0,tidal=0,routes=0,glass=0,story=[0]*8,supplies=[0,0,0],weapon_choice=[1,1],armor=gear.copy(),advancement=[130,1,0,0] if rich else [130,0,0,0])
            (seed/(cold.WORLD+"."+ids[name]+".fog")).write_bytes(live.EMPTY_MAP)
        (seed/cold.LEDGER).write_text(json.dumps(dict(version=14,profiles=heroes)))
        (seed/cold.WORLD).write_bytes(live.EMPTY_MAP)
        (seed/cold.BINDING).write_text("127.0.0.1:24781\n")
        cold.backup(seed,base/"snapshot")
        db=base/"checkpoint.db";live.seed(base/"snapshot",db)
        phases=[("prior",old,prior_build),("upgrade",candidate,3066),("restart",candidate,3066),("recovery",recovery,prior_build),("forward",candidate,3066)]
        previous=None
        for phase,binary,build in phases:
            cert=base/("cert-"+phase);cert.mkdir()
            subprocess.run(["openssl","req","-x509","-newkey","rsa:2048","-nodes","-days","1","-keyout",cert/"eldryth.key","-out",cert/"eldryth.crt","-subj","/CN=localhost","-addext","subjectAltName=DNS:localhost"],check=True,capture_output=True)
            log=base/(phase+".log")
            with log.open("w") as stream:
                proc=subprocess.Popen([sys.executable,"-Bu",ROOT/"scripts/realm_live.py",db,"serve",binary,cert],stdout=stream,stderr=subprocess.STDOUT)
            try:
                wait(proc,log,"Eldryth TLS ready")
                def client(name):
                    home=base/f"journey-tls-client-{phase}-{name}"
                    auth=home/"godot/app_userdata/Radical Origins";auth.mkdir(parents=True)
                    (auth/"test.pass").write_text(passes[name])
                    (auth/"eldryth_test_ca.crt").write_bytes((cert/"eldryth.crt").read_bytes())
                    env=dict(os.environ,XDG_DATA_HOME=str(home),XDG_CONFIG_HOME=str(home),XDG_CACHE_HOME=str(home),RO_RELAY_FLAGS=str(flags))
                    result=subprocess.run(["godot","--headless","--main-pack",oldpack if name=="Rook" else pack,"--script",ROOT/"tests"/"journey_tls_qa.gd","--","--isolated-local-qa",phase,name,str(build)],env=env,stdout=subprocess.PIPE,stderr=subprocess.STDOUT,text=True,timeout=180)
                    print(result.stdout,flush=True)
                    if result.returncode or "SCRIPT ERROR" in result.stdout:raise AssertionError("Failed "+phase+" "+name)
                if phase=="upgrade":
                    with ThreadPoolExecutor(max_workers=2) as pool:
                        for future in [pool.submit(client,n) for n in names]:future.result()
                else:
                    for name in names:client(name)
            finally:
                proc.terminate();proc.wait(timeout=10)
                print(log.read_text()[-1500:],flush=True)
            with live.writer(db) as conn:files=live.read_state(conn)
            ledger=json.loads(files[cold.LEDGER]);assert ledger["version"]==14
            assert set(ledger["profiles"])==set(ids.values())
            for name in names:
                expected=dict(heroes[ids[name]])
                if name=="Rook":expected["supplies"]=[0,int(phase in ("recovery","forward")),0]
                elif phase!="prior":expected["advancement"]=[130,0,1,0]
                assert ledger["profiles"][ids[name]]==expected,(phase,name,ledger["profiles"][ids[name]],expected)
            if previous:
                for path in [cold.WORLD]+[cold.WORLD+"."+ids[n]+".fog" for n in names]:
                    oldmap,newmap=json.loads(previous[path]),json.loads(files[path])
                    for field in ("rows","broad"):assert all(int(a)&int(b)==int(a) for a,b in zip(oldmap[field],newmap[field]))
                    for field in ("towns","provinces"):assert int(oldmap[field])&int(newmap[field])==int(oldmap[field])
            previous=files
            print("PASS: exact durable",phase,"two identities, v14 stock/gear and no map rewind",flush=True)
        print(f"PASS: {prior_build} -> 3066 -> cold 3066 -> {prior_build} recovery -> 3066 forward; two simultaneous mixed clients, journey tracking, acknowledged mastery training; exact v14 counters, new resin and no map rewind")
if __name__=="__main__":main(*(Path(p).resolve(strict=True) for p in sys.argv[1:6]),prior_build=int(sys.argv[6]) if len(sys.argv)>6 else 3065)
