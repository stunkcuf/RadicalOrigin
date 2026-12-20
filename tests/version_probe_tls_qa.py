#!/usr/bin/env python3
"""Exact 3066/3067/3068 TLS upgrade, explicit legacy fallback and cold v14 recovery. Isolated disposable v14 DB only."""
import hashlib,json,os,shlex,subprocess,sys,tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(ROOT/"scripts"))
import realm_live as live
import realm_snapshot as cold
from issue_pass import issue
from supplies_live_qa import wait
from trial_qa import isolated_env,digest

def main(legacypack,oldpack,pack,output,legacynative,oldnative,newnative):
    legacypack,oldpack,pack=[p.resolve(strict=True) for p in (legacypack,oldpack,pack)]
    assert hashlib.sha256(legacypack.read_bytes()).hexdigest()=="7d8663a62469b945217f31efd7692b87a382ada21facc59463b61341387f41ab"
    assert hashlib.sha256(oldpack.read_bytes()).hexdigest()=="dfa3c2c2379fa7f6a51795d507994728c3e966b40ef87871def1c190fe3df919"
    assert hashlib.sha256(pack.read_bytes()).hexdigest()=="a6267bb79792d9c374b960f33ed3adfb2d0a29de2f3d5ca66cb72d9bdb1248a6"
    output.mkdir(parents=True,exist_ok=False)
    with tempfile.TemporaryDirectory(prefix="version-probe-") as temp:
        base=Path(temp);seed=base/"seed";seed.mkdir()
        names=("Rook","Aster")
        passes=dict(zip(names,issue(seed/cold.POLICY,2)))
        ids={n:hashlib.sha256(hashlib.sha256(("Eldryth/1/"+v).encode()).hexdigest().encode()).hexdigest() for n,v in passes.items()}
        heroes={}
        for i,name in enumerate(names):
            heroes[ids[name]]=dict(name=name,people=i,style=i,clears=0,ore=0,seal=0,commission_active=False,commissions=2,expeditions=1,atlas=0,heartwood=0,aether=0,relics=0,relic=0,tidal=0,routes=0,glass=0,story=[0]*8,supplies=[0,0,0],weapon_choice=[1,1],armor=[3,2],advancement=[130,0,1,0])
            (seed/(cold.WORLD+"."+ids[name]+".fog")).write_bytes(live.EMPTY_MAP)
        (seed/cold.LEDGER).write_text(json.dumps(dict(version=14,profiles=heroes)))
        (seed/cold.WORLD).write_bytes(live.EMPTY_MAP)
        (seed/cold.BINDING).write_text("127.0.0.1:24781\n")
        cold.backup(seed,base/"snapshot")
        db=base/"checkpoint.db";live.seed(base/"snapshot",db)
        cert=base/"cert";cert.mkdir()
        subprocess.run(["openssl","req","-x509","-newkey","rsa:2048","-nodes","-days","1","-keyout",cert/"eldryth.key","-out",cert/"eldryth.crt","-subj","/CN=localhost","-addext","subjectAltName=DNS:localhost"],check=True,capture_output=True)
        # Both the previous and candidate native authority must match the pins.
        binaries={}
        for build,data in [(3066,legacypack),(3067,oldpack),(3068,pack)]:
            wrapper=base/("authority-"+str(build))
            wrapper.write_text("#!/bin/sh\nexec godot --main-pack "+shlex.quote(str(data))+' "$@"\n')
            wrapper.chmod(0o700);binaries[build]=wrapper
        if oldnative is not None:
            for build,path,want in [(3066,legacynative,"e50771a80fa1699525cee3b915e7a7ad4fd3ed5ce8566c178926d069e3b19c5a"),
                                    (3067,oldnative,"77312a48e54f8372cca6556ceaeaa766252a7ea1ff997b0f9d7f714b1752fd63"),
                                    (3068,newnative,"da54012e2951f40ef12db3dd1dc07014390a58ca9e59c4f84bfcc524cdf2f169")]:
                path=path.resolve(strict=True)
                data=path.read_bytes()
                assert data[:4]==b"\x7fELF" and hashlib.sha256(data).hexdigest()==want
                binaries[build]=path
            print("Exact pinned embedded native authority mode",flush=True)
        clients={n:isolated_env(base,"version-probe-"+n) for n in names}
        for n,(env,_,_) in clients.items():
            env["XDG_CACHE_HOME"]=str(Path(env["XDG_DATA_HOME"])/"cache")
            home=Path(env["XDG_DATA_HOME"])/"godot/app_userdata/Radical Origins"
            (home/"test.pass").write_text(passes[n]);(home/"eldryth_test_ca.crt").write_bytes((cert/"eldryth.crt").read_bytes())
        previous=None
        for phase,build in [("legacy",3066),("prior",3067),("upgrade",3068),("recovery",3067),("forward",3068)]:
            logfile=output/(phase+"-authority.log")
            with logfile.open("w") as stream:
                proc=subprocess.Popen([sys.executable,"-Bu",ROOT/"scripts/realm_live.py",db,"serve",binaries[build],cert],stdout=stream,stderr=subprocess.STDOUT)
            try:
                wait(proc,logfile,"Eldryth TLS ready")
                def client(n):
                    env,_,_=clients[n]
                    data=oldpack if phase=="prior" or (phase=="upgrade" and n=="Aster") else pack
                    args=["godot","--headless","--main-pack",data,"--script",ROOT/"tests/version_probe_tls_qa.gd","--","--isolated-local-qa",phase,n,str(build),str(int(phase=="forward"))]
                    res=subprocess.run(args,env=env,capture_output=True,text=True,timeout=90)
                    text=res.stdout+res.stderr
                    (output/(phase+"-"+n+".log")).write_text(text)
                    print(text,flush=True)
                    assert res.returncode==0 and "SCRIPT ERROR" not in text and "PASS:" in text,(phase,n)
                if phase in ("upgrade","forward"):
                    with ThreadPoolExecutor(max_workers=2) as pool:
                        for f in [pool.submit(client,n) for n in names]:f.result()
                else:
                    for n in names:client(n)
            finally:
                proc.terminate();proc.wait(timeout=12)
            assert "SCRIPT ERROR" not in logfile.read_text()
            with live.writer(db) as conn:files=live.read_state(conn)
            ledger=json.loads(files[cold.LEDGER]);assert ledger["version"]==14 and set(ledger["profiles"])==set(ids.values())
            for n in names:
                expected=dict(heroes[ids[n]])
                if n=="Rook" and phase in ("recovery","forward"):expected["supplies"]=[0,1,0]
                assert ledger["profiles"][ids[n]]==expected,(phase,n)
            for env,fixture,original in clients.values():assert digest(fixture)==original
            if previous:
                for path in [cold.WORLD]+[cold.WORLD+"."+value+".fog" for value in ids.values()]:
                    before,after=json.loads(previous[path]),json.loads(files[path])
                    for field in ("rows","broad"):assert all(a&b==a for a,b in zip(before[field],after[field]))
                    for field in ("towns","provinces"):assert before[field]&after[field]==before[field]
            previous=files
            print("PASS durable phase",phase,flush=True)
        print("PASS: exact legacy fallback, current-first admission, old/current client compatibility, cold recovery/forward, both v14 identities and new herb retained",flush=True)

if __name__=="__main__":main(*(Path(p) for p in sys.argv[1:]))
