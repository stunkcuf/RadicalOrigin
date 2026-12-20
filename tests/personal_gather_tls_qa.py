#!/usr/bin/env python3
"""Exact 3079 -> 3080 -> 3079 recovery -> 3080 against isolated TLS supervisor.
Two existing v14 heroes with distinct armor, weapon loadouts and resources.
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
    for build, data, authority in [(3079, oldpack, old), (3080, pack, candidate), (3079, oldpack, recovery)]:
        pin=json.loads((ROOT/f"updates/candidates/{build}.json").read_text())
        assert hashlib.sha256(data.read_bytes()).hexdigest()==pin["windows"]["sha256"]
        assert hashlib.sha256(authority.read_bytes()).hexdigest()==pin["native"]["executableSha256"]
    with tempfile.TemporaryDirectory(prefix="personal-gather-tls-") as temp:
        base=Path(temp); seed=base/"seed"; seed.mkdir(); flags=base/"flags"; flags.mkdir()
        names=("Rook","Aster")
        passes=dict(zip(names,issue(seed/cold.POLICY,2)))
        ids={n:hashlib.sha256(hashlib.sha256(("Eldryth/1/"+v).encode()).hexdigest().encode()).hexdigest() for n,v in passes.items()}
        heroes={}
        for name in names:
            rich=name=="Rook"
            heroes[ids[name]]=dict(name=name,people=2 if rich else 4,style=0 if rich else 3,clears=0,ore=0,seal=0,commission_active=False,commissions=2,expeditions=0,atlas=0,heartwood=0,aether=0,relics=0,relic=0,tidal=0,routes=0,glass=0,story=[1143]+[0]*7,supplies=[0,0,0],weapon_choice=[3,1] if rich else [2,2],armor=[3,1] if rich else [2,2],advancement=[130,1,0,0] if rich else [65,0,0,0])
            (seed/(cold.WORLD+"."+ids[name]+".fog")).write_bytes(live.EMPTY_MAP)
        (seed/cold.LEDGER).write_text(json.dumps(dict(version=14,profiles=heroes)))
        (seed/cold.WORLD).write_bytes(live.EMPTY_MAP)
        (seed/cold.BINDING).write_text("127.0.0.1:24781\n")
        cold.backup(seed,base/"snapshot")
        db=base/"checkpoint.db"; live.seed(base/"snapshot",db)
        phases=[("prior",old,3079,[("Rook","prior"),("Aster","prior")]),
                ("upgrade",candidate,3080,[("Rook","gather"),("Aster","gather")]),
                ("restart",candidate,3080,[("Rook","verify"),("Aster","verify")]),
                ("recovery",recovery,3079,[("Rook","recover"),("Aster","recover")]),
                ("forward",candidate,3080,[("Rook","forward"),("Aster","forward")])]
        previous=None
        for phase,binary,build,clients in phases:
            cert=base/("cert-"+phase);cert.mkdir()
            subprocess.run(["openssl","req","-x509","-newkey","rsa:2048","-nodes","-days","1","-keyout",cert/"eldryth.key","-out",cert/"eldryth.crt","-subj","/CN=localhost","-addext","subjectAltName=DNS:localhost"],check=True,capture_output=True)
            log=base/(phase+".log")
            with log.open("w") as stream:
                proc=subprocess.Popen([sys.executable,"-Bu",ROOT/"scripts/realm_live.py",db,"serve",binary,cert],stdout=stream,stderr=subprocess.STDOUT)
            try:
                wait(proc,log,"Eldryth TLS ready")
                def run_client(hero,mode):
                    home=base/f"personal-gather-tls-client-{phase}-{hero}"
                    auth=home/"godot/app_userdata/Radical Origins";auth.mkdir(parents=True)
                    (auth/"test.pass").write_text(passes[hero])
                    (auth/"eldryth_test_ca.crt").write_bytes((cert/"eldryth.crt").read_bytes())
                    env=dict(os.environ,XDG_DATA_HOME=str(home),XDG_CONFIG_HOME=str(home),XDG_CACHE_HOME=str(home),RO_QA_SYNC=str(flags))
                    result=subprocess.run(["godot","--headless","--main-pack",oldpack if phase=="prior" or (mode=="gather" and hero=="Rook") else pack,"--script",ROOT/"tests"/"personal_gather_tls_qa.gd","--","--isolated-local-qa",mode,hero,str(build)],env=env,stdout=subprocess.PIPE,stderr=subprocess.STDOUT,text=True,timeout=240)
                    print(result.stdout,flush=True)
                    if result.returncode or "SCRIPT ERROR" in result.stdout: raise AssertionError("Failed "+phase+" "+hero)
                if phase=="upgrade":
                    with ThreadPoolExecutor(max_workers=2) as pool:
                        futures=[pool.submit(run_client,hero,mode) for hero,mode in clients]
                        for future in futures: future.result()
                    assert all((flags/("repeat-"+name)).exists() for name in names)
                else:
                    for hero,mode in clients: run_client(hero,mode)
            finally:
                proc.terminate();proc.wait(timeout=10)
                print(log.read_text()[-1500:],flush=True)
            with live.writer(db) as conn: files=live.read_state(conn)
            ledger=json.loads(files[cold.LEDGER])
            assert ledger["version"]==14,ledger
            assert set(ledger["profiles"])==set(ids.values())
            for name in names:
                actual=ledger["profiles"][ids[name]]
                expected=dict(heroes[ids[name]])
                if phase!="prior":
                    expected["supplies"]=[0,1 if phase in ("recovery","forward") else 0,1]
                    expected["advancement"]=list(expected["advancement"])
                    expected["advancement"][0]+=10
                assert actual==expected,(phase,name,actual,expected)
                if previous:
                    for path in (cold.WORLD,cold.WORLD+"."+ids[name]+".fog"):
                        old_map,new_map=json.loads(previous[path]),json.loads(files[path])
                        for field in ("rows","broad"): assert all(int(a)&int(b)==int(a) for a,b in zip(old_map[field],new_map[field]))
                        for field in ("towns","provinces"): assert int(old_map[field])&int(new_map[field])==int(old_map[field])
            previous=files
            print("PASS: durable",phase,"schema",ledger["version"],"two identities, exact expected state, no map rewind",flush=True)
        print("PASS: exact native 3079 -> 3080 -> 3080 cold -> 3079 recovery -> 3080, concurrent mixed clients, both gathered same herbs and independently crafted tonics, v14 gear and XP preserved, new recovery rewards and no fog rewind")
if __name__=="__main__":
    main(*(Path(p).resolve(strict=True) for p in sys.argv[1:]))
