#!/usr/bin/env python3
"""Exact 3083 -> 3084 -> 3083 recovery -> 3084 against isolated TLS supervisor.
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
    for build, data, authority in [(3083, oldpack, old), (3084, pack, candidate), (3083, oldpack, recovery)]:
        pin=json.loads((ROOT/f"updates/candidates/{build}.json").read_text())
        assert hashlib.sha256(data.read_bytes()).hexdigest()==pin["windows"]["sha256"]
        assert hashlib.sha256(authority.read_bytes()).hexdigest()==pin["native"]["executableSha256"]
    with tempfile.TemporaryDirectory(prefix="equipment-route-tls-") as temp:
        base=Path(temp); seed=base/"seed"; seed.mkdir(); flags=base/"flags"; flags.mkdir()
        names=("Rook","Aster")
        passes=dict(zip(names,issue(seed/cold.POLICY,2)))
        ids={n:hashlib.sha256(hashlib.sha256(("Eldryth/1/"+v).encode()).hexdigest().encode()).hexdigest() for n,v in passes.items()}
        heroes={}
        for name in names:
            rich=name=="Rook"
            heroes[ids[name]]=dict(name=name,people=2 if rich else 4,style=0 if rich else 3,clears=0,ore=0,seal=0,commission_active=False,commissions=2,expeditions=0,atlas=0,heartwood=0,aether=2 if rich else 1,relics=0,relic=0,tidal=0,routes=0,glass=0,story=[1143]+[0]*7,supplies=[0,1,0],weapon_choice=[0,0] if rich else [2,2],armor=[1,1] if rich else [0,0],advancement=[130,1,0,0] if rich else [65,0,0,0])
            (seed/(cold.WORLD+"."+ids[name]+".fog")).write_bytes(live.EMPTY_MAP)
        (seed/cold.LEDGER).write_text(json.dumps(dict(version=14,profiles=heroes)))
        (seed/cold.WORLD).write_bytes(live.EMPTY_MAP)
        (seed/cold.BINDING).write_text("127.0.0.1:24781\n")
        cold.backup(seed,base/"snapshot")
        db=base/"checkpoint.db"; live.seed(base/"snapshot",db)
        phases=[("prior",old,3083,[("Rook","prior"),("Aster","prior")]),
                ("upgrade",candidate,3084,[("Rook","hunt"),("Aster","hunt")]),
                ("restart",candidate,3084,[("Rook","verify"),("Aster","verify")]),
                ("recovery",recovery,3083,[("Rook","recover"),("Aster","recover")]),
                ("forward",candidate,3084,[("Rook","forward"),("Aster","forward")])]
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
                    home=base/f"equipment-route-tls-client-{phase}-{hero}"
                    auth=home/"godot/app_userdata/Radical Origins";auth.mkdir(parents=True)
                    (auth/"test.pass").write_text(passes[hero])
                    (auth/"eldryth_test_ca.crt").write_bytes((cert/"eldryth.crt").read_bytes())
                    env=dict(os.environ,XDG_DATA_HOME=str(home),XDG_CONFIG_HOME=str(home),XDG_CACHE_HOME=str(home),RO_QA_SYNC=str(flags))
                    result=subprocess.run(["godot","--headless","--main-pack",oldpack if phase=="prior" or (mode=="hunt" and hero=="Rook") else pack,"--script",ROOT/"tests"/"equipment_route_tls_qa.gd","--","--isolated-local-qa",mode,hero,str(build)],env=env,stdout=subprocess.PIPE,stderr=subprocess.STDOUT,text=True,timeout=240)
                    print(result.stdout,flush=True)
                    if result.returncode or "SCRIPT ERROR" in result.stdout: raise AssertionError("Failed "+phase+" "+hero)
                if phase=="upgrade":
                    with ThreadPoolExecutor(max_workers=2) as pool:
                        futures=[pool.submit(run_client,hero,mode) for hero,mode in clients]
                        for future in futures: future.result()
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
                    expected["supplies"]=[0,1 if phase in ("recovery","forward") else 0,0]
                    expected["aether"]=0
                    expected["weapon_choice" if name=="Rook" else "armor"]=[1,1]
                    expected["advancement"]=list(expected["advancement"])
                    expected["advancement"][0]+=25
                assert actual==expected,(phase,name,actual,expected)
                if previous:
                    for path in (cold.WORLD,cold.WORLD+"."+ids[name]+".fog"):
                        old_map,new_map=json.loads(previous[path]),json.loads(files[path])
                        for field in ("rows","broad"): assert all(int(a)&int(b)==int(a) for a,b in zip(old_map[field],new_map[field]))
                        for field in ("towns","provinces"): assert int(old_map[field])&int(new_map[field])==int(old_map[field])
            previous=files
            print("PASS: durable",phase,"schema",ledger["version"],"two identities, exact expected state, no map rewind",flush=True)
        print("PASS: exact native 3083 -> 3084 -> 3084 cold -> 3083 recovery -> 3084, concurrent mixed clients, both earned Aether and personal Sunresin in one hunt and independently crafted armor/weapon, v14 gear and XP preserved, new recovery rewards and no fog rewind")
if __name__=="__main__":
    main(*(Path(p).resolve(strict=True) for p in sys.argv[1:]))
