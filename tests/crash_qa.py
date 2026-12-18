"""Kill a live TLS server, discard its home, recover two still-open clients."""
import argparse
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
from issue_pass import issue


def run(pack, binary, pictures):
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
            job = launch(name, [sys.executable, SCRIPTS/"realm_live.py", db, "serve", binary, secret])
            text = wait(job, "Eldryth TLS ready")
            return job, int(text.split("Authority PID ")[1].splitlines()[0])

        def client(name, code, graphical):
            path = base/name/"godot/app_userdata/Radical Origins"
            path.mkdir(parents=True)
            (path/"eldryth_test_ca.crt").write_bytes((secret/"eldryth.crt").read_bytes())
            (path/"test.pass").write_text(code)
            (path/"test.server").write_text("wss://localhost:24781")
            flags = ["--disable-vsync", "--audio-driver", "Dummy", "--resolution", "1280x720"] if graphical else ["--headless"]
            return launch(name, ["godot", *flags, "--main-pack", pack, "--script",
                                 Path(__file__).with_name("secure_qa.gd").resolve(),
                                 "--", "--isolated-local-qa", name, "crash", *([pictures] if graphical else [])])

        try:
            old, pid = server("first")
            try:
                with live.writer(db): raise AssertionError("Concurrent writer")
            except BlockingIOError:
                pass
            flint = client("Flint", passes[0], False)
            wait(flint, "PASS: TLS admission Flint")
            aelia = client("Aelia", passes[1], pictures is not None)
            wait(flint, "READY: cut Flint", 140)
            wait(aelia, "READY: cut Aelia", 230)
            os.kill(pid, signal.SIGKILL)
            if old[0].wait(timeout=8)==0: raise AssertionError("Expected forced kill")
            wait(aelia, "RETRY: Aelia")
            wait(flint, "RETRY: Flint")
            time.sleep(2.5)  # Ensure first retry sees an unavailable server.
            new, _ = server("second")
            wait(aelia, "PASS: rejoined Aelia", 90)
            wait(flint, "PASS: rejoined Flint", 90)
            for role, job in [("Aelia", aelia), ("Flint", flint)]:
                wait(job, "PASS: crash "+role, done=True)
            new[0].terminate()
            new[0].wait(timeout=8)
            with live.writer(db) as conn:
                state = live.read_state(conn)
                profiles = json.loads(state[cold.LEDGER])["profiles"]
                assert len(profiles)==2
                assert sorted(p["ore"] for p in profiles.values()) == [0,1]
                assert sorted(p["story"][0] for p in profiles.values()) == [0,1025]
            print("PASS: single writer, SIGKILL, fresh runtime, auto rejoin, personal story, hearth, camera and ore")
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
    args = parser.parse_args()
    if args.pictures: args.pictures.mkdir(parents=True, exist_ok=True)
    run(args.pack.resolve(strict=True), args.authority.resolve(strict=True), args.pictures)
