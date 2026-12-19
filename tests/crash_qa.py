"""Kill a live TLS server, discard its home, recover two still-open clients."""
import argparse
import http.client
import json
import os
from pathlib import Path
import signal
import subprocess
import sys
import tempfile
import time

SCRIPTS = Path(__file__).resolve().parents[1] / "scripts"
sys.path.insert(0, str(SCRIPTS))
import realm_live as live
import realm_snapshot as cold
from issue_pass import issue, digest


def run(pack, binary, pictures, bridge=False, upgrade_from=None):
    jobs = []
    with tempfile.TemporaryDirectory() as tmp:
        base = Path(tmp)
        secret = base / "tls"
        secret.mkdir()
        subprocess.run(["openssl", "req", "-x509", "-newkey", "rsa:2048", "-nodes", "-days", "2",
                        "-keyout", secret/"eldryth.key", "-out", secret/"eldryth.crt",
                        "-subj", "/CN=localhost", "-addext", "subjectAltName=DNS:localhost"],
                       check=True, capture_output=True)
        seed = base / "seed"
        seed.mkdir()
        passes = issue(seed/cold.POLICY, 2)
        (seed/cold.BINDING).write_text("127.0.0.1:24781\n")
        (seed/cold.LEDGER).write_text('{"version":10,"profiles":{}}')
        (seed/cold.WORLD).write_bytes(live.EMPTY_MAP)
        snapshot = base/"initial.snapshot"
        cold.backup(seed, snapshot)
        db = base/"realm.sqlite"
        live.seed(snapshot, db)
        try:
            live.seed(snapshot, db)
            raise AssertionError("Overwrite")
        except FileExistsError:
            pass

        def launch(name, command):
            job = base/name
            job.mkdir(exist_ok=True)
            env = dict(os.environ, XDG_DATA_HOME=str(job), XDG_CONFIG_HOME=str(job),
                       XDG_CACHE_HOME=str(job), PYTHONDONTWRITEBYTECODE="1")
            env["ELDRYTH_STALE_SOCKET_QA"] = "1" if bridge and pictures is None else "0"
            log = job/"run.log"
            with log.open("w") as stream:
                proc = subprocess.Popen(command, env=env, stdout=stream, stderr=subprocess.STDOUT)
            jobs.append((proc, log))
            return proc, log

        def wait(job, marker, timeout=40, done=False):
            proc, log = job
            end = time.monotonic()+timeout
            while time.monotonic() < end:
                text = log.read_text()
                if "SCRIPT ERROR" in text: break
                if marker in text and (not done or proc.poll()==0):
                    print(marker, flush=True)
                    return text
                if proc.poll() is not None: break
                time.sleep(.08)
            raise AssertionError(marker+"\n"+log.read_text()[-1200:])

        def server(name):
            if bridge:
                data_pack = upgrade_from if upgrade_from and name in ("first", "rollback") else pack
                job = launch(name, ["node", Path(__file__).with_name("cloud_host_qa.mjs"), binary, base, name, data_pack])
            else:
                job = launch(name, [sys.executable, SCRIPTS/"realm_live.py", db, "serve", binary, secret])
            text = wait(job, "Eldryth TLS ready")
            return job, int(text.split("Authority PID ")[1].splitlines()[0])

        def check_sessions(active):
            if not bridge:
                return
            for _ in range(30):
                conn = http.client.HTTPConnection("127.0.0.1", 24880, timeout=2)
                try:
                    conn.request("GET", "/ready")
                    response = conn.getresponse()
                    assert response.status == 200
                    if response.getheader("X-Eldryth-Active") == ("1" if active else "0"):
                        print("PASS: private bridge active flag", active, flush=True)
                        return
                finally:
                    conn.close()
                time.sleep(.1)
            raise AssertionError("Incorrect bridge activity")

        def client(name, code, graphical, mode="crash"):
            path = base/name/"godot/app_userdata/Radical Origins"
            path.mkdir(parents=True, exist_ok=True)
            (path/"eldryth_test_ca.crt").write_bytes((secret/"eldryth.crt").read_bytes())
            (path/"test.pass").write_text(code)
            if not bridge: (path/"test.server").write_text("wss://localhost:24781")
            flags = ["--disable-vsync", "--audio-driver", "Dummy", "--resolution", "1280x720"] if graphical else ["--headless"]
            return launch(name, ["godot", *flags, "--main-pack", pack, "--script",
                                 Path(__file__).with_name("secure_qa.gd").resolve(),
                                 "--", "--isolated-local-qa", name, mode, *([pictures] if graphical else [])])

        try:
            old, pid = server("first")
            if bridge:
                tickets = [digest(digest("Eldryth/Gateway/1/"+digest("Eldryth/1/"+p))) for p in passes]
                (base/"gate.json").write_text(json.dumps(tickets))
                gate = launch("gateway", ["node", Path(__file__).with_name("gateway_qa.mjs"),
                                           secret, base/"gate.json", "--local-bridge"])
                wait(gate, "Gateway ready")
            else:
                try:
                    with live.writer(db): raise AssertionError("Concurrent writer")
                except BlockingIOError:
                    pass
            check_sessions(False)
            flint = client("Flint", passes[0], False)
            wait(flint, "PASS: TLS admission Flint")
            aelia = client("Aelia", passes[1], pictures is not None)
            wait(flint, "READY: cut Flint", 140)
            wait(aelia, "READY: cut Aelia", 230)
            check_sessions(True)
            if bridge:
                # Stop only the isolated loopback gateway, leaving both TLS
                # sockets and the game process open during a silent drop.
                gate[0].send_signal(signal.SIGSTOP)
                try:
                    for name, job in [("Flint", flint), ("Aelia", aelia)]:
                        wait(job, "PASS: stale inputs blocked "+name, 10)
                finally:
                    gate[0].send_signal(signal.SIGCONT)
                for name, job in [("Flint", flint), ("Aelia", aelia)]:
                    wait(job, "PASS: same socket recovered "+name, 15)
                if pictures is None:
                    # Exercise an occupied hero slot before the full crash.
                    gate[0].send_signal(signal.SIGUSR2)
                    wait(gate, "Held old authority sockets")
                    for name, job in [("Flint", flint), ("Aelia", aelia)]:
                        wait(job, "PASS: stale socket retry "+name, 25)
                    check_sessions(True)
            os.kill(pid, signal.SIGKILL)
            if old[0].wait(timeout=8)==0: raise AssertionError("Expected forced kill")
            wait(aelia, "RETRY: Aelia")
            wait(flint, "RETRY: Flint")
            time.sleep(2.5)  # Ensure first retry sees an unavailable server.
            new, _ = server("second")
            wait(aelia, "PASS: fixed meeting point survived server restart", 90)
            wait(aelia, "PASS: walked back to the accepted rally and resumed commission", 155)
            wait(aelia, "PASS: rejoined Aelia", 15)
            wait(flint, "PASS: rejoined Flint", 90)
            for role, job in [("Aelia", aelia), ("Flint", flint)]:
                wait(job, "PASS: crash "+role, done=True)
            check_sessions(False)
            new[0].terminate()
            new[0].wait(timeout=8)
            with live.writer(db) as conn:
                state = (json.loads((base/"test-vault.json").read_text())["files"]
                         if bridge else live.read_state(conn))
                profiles = json.loads(state[cold.LEDGER])["profiles"]
                assert len(profiles)==2
                assert sorted(p["ore"] for p in profiles.values()) == [0,1]
                assert sorted(p["story"][0] for p in profiles.values()) == [0,1025]
            if upgrade_from:
                # Cold rollback of the code, not the data. Both fresh login
                # flows must still select the same heroes from the latest vault.
                rollback, _ = server("rollback")
                for role, code in [("Flint", passes[0]), ("Aelia", passes[1])]:
                    job=client(role,code,False,"resume")
                    wait(job,"PASS: resume "+role,done=True)
                check_sessions(False)
                rollback[0].terminate()
                rollback[0].wait(timeout=8)
                restored=json.loads((base/"test-vault.json").read_text())["files"]
                assert json.loads(restored[cold.LEDGER])["profiles"]==profiles
                print("PASS: prior pack -> pinned pack -> prior pack, retained hero profiles and fresh selection")
            print("PASS:", "managed host with local vault" if bridge else "single writer",
                  "SIGKILL, fresh runtime, auto rejoin, personal story, hearth, camera and ore")
        finally:
            for proc, log in reversed(jobs):
                if proc.poll() is None:
                    proc.terminate()
                    proc.wait(timeout=10)
                if proc.returncode or "SCRIPT ERROR" in log.read_text():
                    print(log.read_text()[-900:])


if __name__=="__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("pack", type=Path)
    parser.add_argument("--authority", type=Path, required=True)
    parser.add_argument("--pictures", type=Path)
    parser.add_argument("--bridge", action="store_true")
    parser.add_argument("--upgrade-from", type=Path, help="Previous pack (local fixture only)")
    parser.add_argument("--fixture-engine", action="store_true", help="Use local Godot wrapper rather than pinned Linux executable")
    args = parser.parse_args()
    if args.upgrade_from and not (args.bridge and args.fixture_engine):
        parser.error("Upgrade drill requires the local bridge fixture")
    if args.fixture_engine:
        if not args.bridge: parser.error("Fixture requires bridge")
        os.environ["ELDRYTH_HOST_FIXTURE"]="1"
    if args.bridge: os.environ["ELDRYTH_QA_GATE"]="1"
    if args.pictures: args.pictures.mkdir(parents=True, exist_ok=True)
    run(args.pack.resolve(strict=True), args.authority.resolve(strict=True), args.pictures, args.bridge, args.upgrade_from.resolve(strict=True) if args.upgrade_from else None)
