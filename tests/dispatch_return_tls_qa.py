#!/usr/bin/env python3
"""Two-person isolated real TLS realm, original 3080 and current 3081.
Actual world courier route, mixed-client visibility and durable reward.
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

def main(old,candidate,recovery,pack,oldpack):
    for build, data, authority in [(3080,oldpack,old),(3081,pack,candidate),(3080,oldpack,recovery)]:
        pin=json.loads((ROOT/f"updates/candidates/{build}.json").read_text())
        assert hashlib.sha256(data.read_bytes()).hexdigest()==pin["windows"]["sha256"]
        assert hashlib.sha256(authority.read_bytes()).hexdigest()==pin["native"]["executableSha256"]
    with tempfile.TemporaryDirectory(prefix="dispatch-return-tls-") as temp:
        base=Path(temp);seed=base/"seed";seed.mkdir();flags=base/"flags";flags.mkdir()
        names=("Rook","Aster")
        passes=dict(zip(names,issue(seed/cold.POLICY,2)))
        ids={n:hashlib.sha256(hashlib.sha256(("Eldryth/1/"+v).encode()).hexdigest().encode()).hexdigest() for n,v in passes.items()}
        heroes={}
        for name in names:
            rich=name=="Rook"
            gear=[3,2]
            heroes[ids[name]]=dict(name=name,people=2 if rich else 4,style=1,clears=0,ore=0,seal=0,commission_active=False,commissions=2,expeditions=1,atlas=0,heartwood=0 if rich else 1,aether=0,relics=0,relic=0,tidal=0,routes=0,glass=0,story=[0]*8,supplies=[0,0,0],weapon_choice=[1,1],armor=gear.copy(),advancement=[130,1,0,0] if rich else [65,0,0,0])
            (seed/(cold.WORLD+"."+ids[name]+".fog")).write_bytes(live.EMPTY_MAP)
        (seed/cold.LEDGER).write_text(json.dumps(dict(version=14,profiles=heroes)))
        (seed/cold.WORLD).write_bytes(live.EMPTY_MAP)
        (seed/cold.BINDING).write_text("127.0.0.1:24781\n")
        cold.backup(seed,base/"snapshot")
        db=base/"checkpoint.db";live.seed(base/"snapshot",db)
        phases=[("prior",old,3080),("upgrade",candidate,3081),("restart",candidate,3081),("recovery",recovery,3080),("forward",candidate,3081)]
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
                    home=base/f"dispatch-return-tls-client-{phase}-{name}"
                    auth=home/"godot/app_userdata/Radical Origins";auth.mkdir(parents=True)
                    (auth/"test.pass").write_text(passes[name])
                    (auth/"eldryth_test_ca.crt").write_bytes((cert/"eldryth.crt").read_bytes())
                    env=dict(os.environ,XDG_DATA_HOME=str(home),XDG_CONFIG_HOME=str(home),XDG_CACHE_HOME=str(home),RO_RELAY_FLAGS=str(flags))
                    result=subprocess.run(["godot","--headless","--main-pack",oldpack if name=="Rook" else pack,"--script",ROOT/"tests"/"dispatch_return_tls_qa.gd","--","--isolated-local-qa",phase,name,str(build)],env=env,stdout=subprocess.PIPE,stderr=subprocess.STDOUT,text=True,timeout=300)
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
                if phase!="prior":
                    expected.update(aether=1,advancement=[155,1,0,0] if name=="Rook" else [90,0,0,0])
                if name=="Rook":expected["supplies"]=[0,int(phase in ("recovery","forward")),0]
                assert ledger["profiles"][ids[name]]==expected,(phase,name,ledger["profiles"][ids[name]],expected)
            if previous:
                for path in [cold.WORLD]+[cold.WORLD+"."+ids[n]+".fog" for n in names]:
                    oldmap,newmap=json.loads(previous[path]),json.loads(files[path])
                    for field in ("rows","broad"):assert all(int(a)&int(b)==int(a) for a,b in zip(oldmap[field],newmap[field]))
                    for field in ("towns","provinces"):assert int(oldmap[field])&int(newmap[field])==int(oldmap[field])
            previous=files
            print("PASS: exact durable",phase,"two identities, v14 stock/gear and no map rewind",flush=True)
        print("PASS: 3080 -> 3081 -> cold 3081 -> 3080 recovery -> 3081 forward; two mixed clients, two personal deliveries, stamp/cooldown reconnect; exact v14 counters, new resin and no map rewind")
if __name__=="__main__":main(*(Path(p).resolve(strict=True) for p in sys.argv[1:]))
