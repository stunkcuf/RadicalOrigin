"""Godot TLS integration in disposable homes. Requires Linux Godot and openssl."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import secrets
import subprocess
import tempfile
import runpy
import time


def run(pack, pictures):
    with tempfile.TemporaryDirectory() as tmp:
        base = Path(tmp)
        script = Path(__file__).resolve().with_suffix(".gd")
        jobs = []
        def home(name):
            path = base / name / "godot/app_userdata/Radical Origins"
            path.mkdir(parents=True, exist_ok=True)
            return path
        def cert(name):
            path = home(name)
            subprocess.run(["openssl","req","-x509","-newkey","rsa:2048","-nodes","-days","2",
                            "-keyout",path/"eldryth.key","-out",path/"eldryth.crt",
                            "-subj","/CN=localhost","-addext","subjectAltName=DNS:localhost"],
                           check=True, capture_output=True)
        def start(name, args, gui=False):
            env = dict(os.environ, XDG_DATA_HOME=str(base/name), XDG_CACHE_HOME=str(base/name),
                       XDG_CONFIG_HOME=str(base/name))
            flags = ["--disable-vsync","--audio-driver","Dummy","--resolution","1280x720","--position","0,0"] if gui else ["--headless"]
            log = base / (name+str(len(jobs))+".log")
            with log.open("w") as stream:
                proc = subprocess.Popen(["godot", *flags,"--main-pack",pack,*args],env=env,
                                        stdout=stream,stderr=subprocess.STDOUT)
            jobs.append((proc,log))
            return proc,log
        def wait(job, marker, done=False):
            proc, log = job
            end = time.monotonic()+140
            while time.monotonic()<end:
                text = log.read_text()
                if marker in text and (not done or proc.poll()==0) and "SCRIPT ERROR" not in text:
                    print(marker,flush=True)
                    return
                if proc.poll() is not None: break
                time.sleep(.15)
            raise RuntimeError(log.read_text()[-1800:])
        def server():
            job = start("host",["--","--eldryth-secure"])
            wait(job,"Eldryth TLS ready")
            return job[0]
        def client(name, role, mode, gui=False):
            path = home(name)
            source = home("untrusted" if mode=="untrusted" else "host")
            (path/"eldryth_test_ca.crt").write_bytes((source/"eldryth.crt").read_bytes())
            (path/"test.pass").write_text(secrets.token_hex(16) if mode=="deny" else passes[role])
            (path/"test.server").write_text("wss://localhost:24781")
            args = ["--script",script,"--","--isolated-local-qa",role,mode]
            if gui: args.append(pictures)
            return start(name,args,gui)
        try:
            cert("host")
            cert("untrusted")
            issue = runpy.run_path(str(script.parents[1] / "scripts/issue_pass.py"))["issue"]
            policy = home("host") / "eldryth_access.json"
            passes = dict(zip(("Flint", "Aelia"), issue(policy, 2)))
            try:
                issue(policy, 2)
                raise AssertionError("Overwrote operator policy")
            except FileExistsError:
                pass
            def digest(s): return hashlib.sha256(s.encode()).hexdigest()
            fingerprints = [digest(digest("Eldryth/1/"+p)) for p in passes.values()]
            assert json.loads(policy.read_text()) == fingerprints
            host = server()
            ledger = home("host")/"radical_realm_127_0_0_1_24781.json"
            for mode in ["deny","untrusted"]:
                wait(client(mode,"Aelia",mode),"PASS: refused "+mode,True)
                assert json.loads(ledger.read_text())["profiles"]=={}
            other = client("Flint","Flint","new")
            wait(other,"PASS: TLS admission Flint")
            wait(client("copy","Flint","duplicate"),"PASS: refused duplicate",True)
            player = client("Aelia","Aelia","new",bool(pictures))
            wait(player,"PASS: new Aelia",True)
            wait(other,"PASS: new Flint",True)
            host.terminate()
            host.wait(timeout=10)
            before=ledger.read_bytes()
            assert set(json.loads(before)["profiles"])==set(fingerprints)
            host=server()
            for who in passes:
                wait(client(who+"OtherPC",who,"resume"),"PASS: resume "+who,True)
            assert ledger.read_bytes()==before
            print("PASS: new client homes recovered the same two heroes and commission after restart")
        finally:
            for proc,log in jobs:
                if proc.poll() is None:
                    proc.terminate()
                    proc.wait(timeout=10)
                if "SCRIPT ERROR" in log.read_text(): print(log.read_text()[-1200:])
                if pictures and log.name.startswith("Aelia") and not "Other" in log.name:
                    print(log.read_text()[-750:])


if __name__=="__main__":
    parser=argparse.ArgumentParser()
    parser.add_argument("pack",type=Path)
    parser.add_argument("--pictures",type=Path)
    args=parser.parse_args()
    if args.pictures: args.pictures.mkdir(parents=True,exist_ok=True)
    run(args.pack.resolve(strict=True),args.pictures)
