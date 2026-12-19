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


def run(pack, pictures, authority=None, exchange=None, embedded_to_overlay=False, upgrade_native=None):
    with tempfile.TemporaryDirectory() as tmp:
        base = Path(tmp)
        script = Path(__file__).resolve().with_suffix(".gd")
        jobs = []
        gateway = os.environ.get("ELDRYTH_QA_GATE")=="1"
        auto = os.environ.get("ELDRYTH_INSTALL_QA")=="1"
        patrol = os.environ.get("ELDRYTH_PATROL_QA")=="1"
        if auto: assert gateway
        if patrol: assert auto and os.environ.get("ELDRYTH_DUO_QA")!="1"
        gateways = []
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
                if authority and "--eldryth-secure" in args:
                    # Exercise the exact old production executable's embedded project,
                    # then its real --main-pack overlay on a fresh restored disk.
                    overlay = ["--main-pack", pack] if embedded_to_overlay and name=="fresh" else []
                    executable = upgrade_native if upgrade_native and name=="fresh" else authority
                    command = [executable, *flags, *overlay, *args]
                else:
                    command = ["godot", *flags, "--main-pack", pack, *args]
                    if embedded_to_overlay or upgrade_native:
                        env["ELDRYTH_EXPECT_BUILD"] = os.environ["ELDRYTH_OVERLAY_BUILD"] if "OtherPC" in name else os.environ["ELDRYTH_PREVIOUS_BUILD"]
                proc = subprocess.Popen(command, env=env,
                                        stdout=stream,stderr=subprocess.STDOUT)
            jobs.append((proc,log))
            return proc,log
        def wait(job, marker, done=False):
            proc, log = job
            end = time.monotonic()+240
            while time.monotonic()<end:
                text = log.read_text()
                if marker in text and (not done or proc.poll()==0) and "SCRIPT ERROR" not in text:
                    print(marker,flush=True)
                    return
                if proc.poll() is not None: break
                time.sleep(.15)
            raise RuntimeError(log.read_text()[-1800:])
        def server(name="host"):
            job = start(name,["--","--eldryth-secure"])
            wait(job,"Eldryth TLS ready")
            if gateway:
                log = base / (name+"-gateway.log")
                with log.open("w") as stream:
                    proc = subprocess.Popen(["node",script.with_name("gateway_qa.mjs"),home(name),base/"gate.json"],
                                            stdout=stream,stderr=subprocess.STDOUT)
                jobs.append((proc,log))
                gateways.append((proc,log))
                wait(gateways[-1],"Gateway ready")
            return job[0]
        def client(name, role, mode, gui=False):
            path = home(name)
            source = home("untrusted" if mode=="untrusted" else "fresh" if mode=="resume" else "host")
            (path/"eldryth_test_ca.crt").write_bytes((source/"eldryth.crt").read_bytes())
            if auto and mode in ("new","resume"):
                if mode=="resume":
                    (path/"eldryth_install_v1.key").write_bytes((home(role)/"eldryth_install_v1.key").read_bytes())
            else:
                (path/"test.pass").write_text(secrets.token_hex(16) if mode=="deny" else passes[role])
            assert not (path/"test.server").exists()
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
            if gateway:
                tickets = [digest(digest("Eldryth/Gateway/1/"+digest("Eldryth/1/"+p))) for p in passes.values()]
                (base/"gate.json").write_text(json.dumps(tickets))
                if auto:
                    fixture = dict(LAUNCH_HASH=digest("c"*64),INITIAL_POLICY=json.dumps(fingerprints),
                                   INSTALL_POOL=json.dumps([digest("Eldryth/1/"+p) for p in passes.values()]),
                                   ELDRYTH_GATE_HASHES=json.dumps(tickets))
                    (base/"gate.json.fixture").write_text(json.dumps(fixture))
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
            if patrol:
                for pair,name in [(player,"Aelia"),(other,"Flint")]:
                    marker="PASS: shared patrol, real damage and one Aether each "+name
                    assert marker in pair[1].read_text(),name+" patrol credit missing"
                    print(marker,flush=True)
            tools = runpy.run_path(str(script.parents[1] / "scripts/realm_snapshot.py"))
            snapshot = base / "cold.snapshot"
            try:
                tools["backup"](home("host"), snapshot)
                raise AssertionError("Backed up live writer")
            except OSError:
                assert not snapshot.exists()
            if gateway:
                gateways[0][0].terminate()
                gateways[0][0].wait(timeout=8)
                report = gateways[0][1].read_text()
                assert "Denied before authority 403" in report and report.count("Admitted to single authority")==5,report
            host.terminate()
            host.wait(timeout=10)
            before=ledger.read_bytes()
            assert set(json.loads(before)["profiles"])==set(fingerprints)
            if patrol:
                assert all(p["aether"]==1 for p in json.loads(before)["profiles"].values())
            tools["backup"](home("host"), snapshot)
            if os.environ.get("TEST_R2_CONTRACT") == "1":
                subprocess.run(["node", script.with_name("snapshot_qa.mjs"), snapshot], check=True)
            if exchange:
                # Optional operator test with a disposable private bucket.
                # No real accounts, passes or private keys leave the test home.
                exchange.mkdir(mode=0o700)
                outbound = exchange / "out.snapshot"
                inbound = exchange / "in.snapshot"
                outbound.write_bytes(snapshot.read_bytes())
                print("Awaiting private snapshot round trip", flush=True)
                end = time.monotonic() + 240
                while not inbound.exists() and time.monotonic() < end:
                    time.sleep(.25)
                if inbound.read_bytes() != snapshot.read_bytes():
                    raise ValueError("Remote snapshot changed")
                snapshot = inbound
                print("PASS: returned snapshot byte-identical")
            damaged = base / "bad.snapshot"
            damaged.write_bytes(snapshot.read_bytes()[:-4])
            fresh = base / "fresh/godot/app_userdata/Radical Origins"
            fresh.parent.mkdir(parents=True)
            try:
                tools["restore"](damaged, fresh)
                raise AssertionError("Accepted truncated backup")
            except ValueError:
                assert not fresh.exists()
            tools["restore"](snapshot, fresh)
            try:
                tools["restore"](snapshot, fresh)
                raise AssertionError("Overwrote an existing home")
            except FileExistsError:
                pass
            assert not (fresh/"eldryth.key").exists() and not (fresh/"eldryth.crt").exists()
            assert len(list(fresh.glob("*.fog"))) == 2
            for item in fresh.iterdir():
                assert item.read_bytes() == (home("host")/item.name).read_bytes()
            cert("fresh")
            ledger = fresh / ledger.name
            host=server("fresh")
            for who in passes:
                resumed=client(who+"OtherPC",who,"resume",bool(pictures) and who=="Aelia")
                wait(resumed,"PASS: resume "+who,True)
                if patrol:
                    marker="PASS: patrol reward, wilderness position and personal fog recovered "+who
                    assert marker in resumed[1].read_text(),who+" patrol resume missing"
                    print(marker,flush=True)
            if gateway:
                assert gateways[1][1].read_text().count("Admitted to single authority")==4
                if auto:
                    for _,log in gateways: assert log.read_text().count("Launcher enrollment 200")==2
                    assert len(set(json.loads((base/"gate.json.seats").read_text())))==2
                    print("PASS: two distinct installs, automatic launch and same characters after restart")
                print("PASS: gateway denied invalid pass before the server, routed both heroes through selection and admission")
            assert ledger.read_bytes()==before
            print("PASS: fresh host disk, new TLS certificate and new clients recovered heroes, "+
                  ("patrol rewards, wilderness position and fog" if patrol else "story, fog and commission"))
            if embedded_to_overlay:
                print("PASS: embedded production project -> overlay on identical native executable; identities and ledger retained")
            if upgrade_native:
                print("PASS: native embedded production -> new native embedded export; identities and ledger retained")
        finally:
            for proc,log in jobs:
                if proc.poll() is None:
                    proc.terminate()
                    proc.wait(timeout=10)
                if "SCRIPT ERROR" in log.read_text() or "gateway" in log.name: print(log.read_text()[-1200:])
                if pictures and log.name.startswith("Aelia") and not "Other" in log.name:
                    print(log.read_text()[-750:])


if __name__=="__main__":
    parser=argparse.ArgumentParser()
    parser.add_argument("pack",type=Path)
    parser.add_argument("--pictures",type=Path)
    parser.add_argument("--authority", type=Path, help="Native Linux server export")
    parser.add_argument("--exchange", type=Path, help="New directory for a manual private snapshot round trip")
    parser.add_argument("--embedded-to-overlay", action="store_true", help="Cold upgrade an isolated world from the exact pinned embedded authority to the Windows pack overlay")
    parser.add_argument("--upgrade-native", type=Path, help="Cold upgrade an isolated production world to a new self-contained native export")
    parser.add_argument("--previous-readiness", type=Path, help="Reviewed predecessor readiness observation with pinned native executable and reported build")
    args=parser.parse_args()
    if args.embedded_to_overlay and args.upgrade_native: parser.error("Choose one isolated upgrade mode")
    if args.previous_readiness and not args.upgrade_native: parser.error("Previous readiness is for a native upgrade only")
    if args.embedded_to_overlay or args.upgrade_native:
        expected="e9698110dde51053067832e82d24a9a0fda2e494f4f1dd1ff481ada70f071728"
        previous=-1
        channel=json.loads((Path(__file__).resolve().parents[1]/"updates/windows/channel.json").read_text())
        if args.previous_readiness:
            evidence=json.loads(args.previous_readiness.read_text())
            if evidence.get("schema")!="eldryth-host-readiness-v1" or evidence.get("scope")!="host-readiness-only" or evidence.get("receipt",{}).get("ready") is not True:
                parser.error("Invalid predecessor observation")
            previous=evidence["release"]["build"]
            expected=evidence["release"]["nativeSha256"]
            if not isinstance(previous,int) or not 3000<=previous<channel["build"] or len(expected)!=64:
                parser.error("Invalid predecessor release")
        if not args.authority or hashlib.sha256(args.authority.read_bytes()).hexdigest()!=expected:
            parser.error("Embedded upgrade requires exact pinned production executable")
        if hashlib.sha256(args.pack.read_bytes()).hexdigest()!=channel["sha256"]:
            parser.error("Overlay must match release channel")
        os.environ["ELDRYTH_OVERLAY_BUILD"]=str(channel["build"])
        os.environ["ELDRYTH_PREVIOUS_BUILD"]=str(previous)
    if args.pictures: args.pictures.mkdir(parents=True,exist_ok=True)
    run(args.pack.resolve(strict=True),args.pictures,args.authority.resolve(strict=True) if args.authority else None, args.exchange, args.embedded_to_overlay, args.upgrade_native.resolve(strict=True) if args.upgrade_native else None)
