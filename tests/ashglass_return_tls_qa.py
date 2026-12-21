#!/usr/bin/env python3
"""Exact prior/current native TLS clients, returning to Ashglass while a companion stays.
Cold restart, compatible recovery earnings and forward without rewinding.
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
    for build, data, authority in [(3085,oldpack,old),(3087,pack,candidate),(3085,oldpack,recovery)]:
        pin=json.loads((ROOT/f"updates/candidates/{build}.json").read_text())
        assert hashlib.sha256(data.read_bytes()).hexdigest()==pin["windows"]["sha256"]
        assert hashlib.sha256(authority.read_bytes()).hexdigest()==pin["native"]["executableSha256"]
    with tempfile.TemporaryDirectory(prefix="ashglass-return-tls-") as temp:
        base=Path(temp);seed=base/"seed";seed.mkdir();flags=base/"flags";flags.mkdir()
        names=("Rook","Aster")
        passes=dict(zip(names,issue(seed/cold.POLICY,2)))
        ids={n:hashlib.sha256(hashlib.sha256(("Eldryth/1/"+v).encode()).hexdigest().encode()).hexdigest() for n,v in passes.items()}
        heroes={}
        for name in names:
            rich=name=="Rook"
            gear=[3,2]
            heroes[ids[name]]=dict(name=name,people=2 if rich else 4,style=1 if rich else 3,clears=0,ore=0,seal=0,commission_active=False,commissions=2,expeditions=0,atlas=0,heartwood=0,aether=0,relics=0,relic=0,tidal=0,routes=1,glass=0,story=[0]*8,supplies=[0,0,0],weapon_choice=[1,1],armor=gear.copy(),advancement=[130,0,1,0])
            (seed/(cold.WORLD+"."+ids[name]+".fog")).write_bytes(live.EMPTY_MAP)
        (seed/cold.LEDGER).write_text(json.dumps(dict(version=14,profiles=heroes)))
        (seed/cold.WORLD).write_bytes(live.EMPTY_MAP)
        (seed/cold.BINDING).write_text("127.0.0.1:24781\n")
        cold.backup(seed,base/"snapshot")
        db=base/"checkpoint.db";live.seed(base/"snapshot",db)
        phases=[("prior",old,3085),("upgrade",candidate,3087),("restart",candidate,3087),("recovery",recovery,3085),("forward",candidate,3087)]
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
                    home=base/f"ashglass-return-tls-client-{phase}-{name}"
                    auth=home/"godot/app_userdata/Radical Origins";auth.mkdir(parents=True)
                    (auth/"test.pass").write_text(passes[name])
                    (auth/"eldryth_test_ca.crt").write_bytes((cert/"eldryth.crt").read_bytes())
                    env=dict(os.environ,XDG_DATA_HOME=str(home),XDG_CONFIG_HOME=str(home),XDG_CACHE_HOME=str(home),RO_RELAY_FLAGS=str(flags))
                    result=subprocess.run(["godot","--headless","--main-pack",oldpack if name=="Aster" else pack,"--script",ROOT/"tests"/"ashglass_return_tls_qa.gd","--","--isolated-local-qa",phase,name,str(build)],env=env,stdout=subprocess.PIPE,stderr=subprocess.STDOUT,text=True,timeout=300)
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
                if phase!="prior":expected.update(expeditions=1,aether=2,advancement=[220,0,1,0])
                expected["supplies"]=[0,int(name=="Rook" and phase in ("recovery","forward")),0]
                assert ledger["profiles"][ids[name]]==expected,(phase,name,ledger["profiles"][ids[name]],expected)
            if previous:
                for path in [cold.WORLD]+[cold.WORLD+"."+ids[n]+".fog" for n in names]:
                    oldmap,newmap=json.loads(previous[path]),json.loads(files[path])
                    for field in ("rows","broad"):assert all(int(a)&int(b)==int(a) for a,b in zip(oldmap[field],newmap[field]))
                    for field in ("towns","provinces"):assert int(oldmap[field])&int(newmap[field])==int(oldmap[field])
            previous=files
            print("PASS: exact durable",phase,"two identities, v14 stock/gear and no map rewind",flush=True)
        print("PASS: 3085 -> 3087 -> cold 3087 -> 3085 recovery -> 3087 forward; two simultaneous mixed clients, actual Ashglass return, two individual victory rewards and new recovery resin")
if __name__=="__main__":main(*(Path(p).resolve(strict=True) for p in sys.argv[1:]))
