#!/usr/bin/env python3
"""Private loopback TLS QA. Transparent TCP proxy keeps one dead backend open.
No production endpoint, credentials, or save files. Native pins required.
"""
import hashlib,json,os,selectors,socket,subprocess,sys,tempfile,threading,time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(ROOT/"scripts"))
import realm_live as live
import realm_snapshot as cold
from issue_pass import issue
from supplies_live_qa import wait
from trial_qa import isolated_env,digest

class Blackhole:
    """Do not intercept/decrypt TLS. Drop bytes after trigger and leave the
    backend connection open even if the client socket disappears. Subsequent
    connections pass unmodified, so the server has to release the old member."""
    def __init__(self,flags):
        self.flags=flags
        self.stop=threading.Event(); self.cut=threading.Event()
        self.listener=socket.socket()
        self.listener.setsockopt(socket.SOL_SOCKET,socket.SO_REUSEADDR,1)
        self.listener.bind(("127.0.0.1",24782));self.listener.listen()
        self.listener.settimeout(.2)
        self.threads=[]
        self.thread=threading.Thread(target=self.accept,daemon=True);self.thread.start()
    def accept(self):
        while not self.stop.is_set():
            try: client,_=self.listener.accept()
            except socket.timeout:continue
            except OSError:break
            th=threading.Thread(target=self.pipe,args=(client,),daemon=True)
            self.threads.append(th);th.start()
    def pipe(self,client):
        hole=False
        try: server=socket.create_connection(("127.0.0.1",24781),timeout=3)
        except OSError:client.close();return
        with client,server,selectors.DefaultSelector() as sel:
            client.settimeout(3);server.settimeout(3)
            sel.register(client,selectors.EVENT_READ,server)
            sel.register(server,selectors.EVENT_READ,client)
            while not self.stop.is_set():
                if not self.cut.is_set() and (self.flags/"cut").exists():
                    self.cut.set();hole=True
                    (self.flags/"blackholed").write_text("ok")
                for key,_ in sel.select(.05):
                    src,dst=key.fileobj,key.data
                    try: data=src.recv(65536)
                    except OSError:data=b""
                    if not data:
                        if hole and src is client:
                            sel.unregister(client);client.close();continue
                        if hole and src is server:
                            (self.flags/"backend-released").write_text("ok")
                        return
                    if not hole:
                        try: dst.sendall(data)
                        except OSError:return
    def close(self):
        self.stop.set();self.listener.close();self.thread.join(timeout=2)
        for th in self.threads:th.join(timeout=4)

def main(oldpack,pack,output,oldnative,newnative):
    oldpack,pack,oldnative,newnative=[p.resolve(strict=True) for p in (oldpack,pack,oldnative,newnative)]
    for build,data,binary in [(3068,oldpack,oldnative),(3069,pack,newnative)]:
        pin=json.loads((ROOT/f"updates/candidates/{build}.json").read_text())
        assert hashlib.sha256(data.read_bytes()).hexdigest()==pin["windows"]["sha256"]
        assert hashlib.sha256(binary.read_bytes()).hexdigest()==pin["native"]["executableSha256"]
    output.mkdir(parents=True,exist_ok=False)
    with tempfile.TemporaryDirectory(prefix="silent-socket-") as temp:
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
        cold.backup(seed,base/"snapshot");db=base/"checkpoint.db";live.seed(base/"snapshot",db)
        cert=base/"cert";cert.mkdir()
        subprocess.run(["openssl","req","-x509","-newkey","rsa:2048","-nodes","-days","1","-keyout",cert/"eldryth.key","-out",cert/"eldryth.crt","-subj","/CN=localhost","-addext","subjectAltName=DNS:localhost"],check=True,capture_output=True)
        clients={n:isolated_env(base,"silent-socket-"+n) for n in names}
        for n,(env,_,_) in clients.items():
            env["XDG_CACHE_HOME"]=str(Path(env["XDG_DATA_HOME"])/"cache")
            home=Path(env["XDG_DATA_HOME"])/"godot/app_userdata/Radical Origins"
            (home/"test.pass").write_text(passes[n]);(home/"eldryth_test_ca.crt").write_bytes((cert/"eldryth.crt").read_bytes())
        previous=None
        for phase,build,binary,prior in [("prior",3068,oldnative,0),("fault",3069,newnative,0),("recovery",3068,oldnative,1),("forward",3069,newnative,2)]:
            flags=base/phase;flags.mkdir()
            log=output/(phase+"-authority.log")
            with log.open("w") as stream:
                proc=subprocess.Popen([sys.executable,"-Bu",ROOT/"scripts/realm_live.py",db,"serve",binary,cert],stdout=stream,stderr=subprocess.STDOUT)
            proxy=None
            try:
                wait(proc,log,"Eldryth TLS ready")
                if phase=="fault":proxy=Blackhole(flags)
                def client(n):
                    env=dict(clients[n][0],RO_QA_SYNC=str(flags))
                    data=oldpack if phase=="prior" or n=="Aster" else pack
                    args=["godot","--headless","--main-pack",data,"--script",ROOT/"tests/silent_socket_tls_qa.gd","--","--isolated-local-qa",phase,n,str(build),str(prior)]
                    res=subprocess.run(args,env=env,capture_output=True,text=True,timeout=150)
                    result=res.stdout+res.stderr;(output/(phase+"-"+n+".log")).write_text(result);print(result,flush=True)
                    assert res.returncode==0 and "SCRIPT ERROR" not in result and "PASS: "+phase in result,(phase,n)
                if phase=="fault":
                    with ThreadPoolExecutor(max_workers=2) as pool:
                        for f in [pool.submit(client,n) for n in names]:f.result()
                    assert (flags/"blackholed").exists() and (flags/"backend-released").exists()
                else:
                    for n in names:client(n)
            finally:
                if proxy:proxy.close()
                proc.terminate();proc.wait(timeout=12)
            logtext=log.read_text()
            assert "SCRIPT ERROR" not in logtext and "checkpoint failed" not in logtext,logtext
            assert logtext.count("silent admitted TLS connection released")==int(phase=="fault"),logtext
            with live.writer(db) as conn:files=live.read_state(conn)
            ledger=json.loads(files[cold.LEDGER]);assert ledger["version"]==14 and set(ledger["profiles"])==set(ids.values())
            for n in names:
                expected=dict(heroes[ids[n]])
                if n=="Rook":expected["supplies"]=[0,prior+int(phase in ("fault","recovery")),0]
                assert ledger["profiles"][ids[n]]==expected,(phase,n)
            for env,fixture,original in clients.values():assert digest(fixture)==original
            if previous:
                for path in [cold.WORLD]+[cold.WORLD+"."+value+".fog" for value in ids.values()]:
                    before,after=json.loads(previous[path]),json.loads(files[path])
                    for field in ("rows","broad"):assert all(a&b==a for a,b in zip(before[field],after[field]))
                    for field in ("towns","provinces"):assert before[field]&after[field]==before[field]
            previous=files
            print("PASS durable phase",phase,flush=True)
        print("PASS: half-open TLS slot released, automatic recovery of same identity, healthy old client, acknowledged rewards, recovery/forward exact v14 and fog",flush=True)

if __name__=="__main__":main(*(Path(p) for p in sys.argv[1:]))
