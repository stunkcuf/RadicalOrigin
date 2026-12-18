"""Test the shipped client path with a separate, restartable server on Linux."""
import argparse
import json
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import time


def exercise(pack, port, upgrade_from=None):
    current_pack = upgrade_from or pack
    sample = f"127.0.0.1:{port}\n"
    script = Path(__file__).resolve().with_name("start_capture.gd")
    with tempfile.TemporaryDirectory() as tmp:
        root = Path(tmp)
        binary = root / "godot"
        shutil.copy2(shutil.which("godot"), binary)
        endpoint = root / "Eldryth.server"
        endpoint.write_text(sample)
        children = []
        logs = []

        def start(name, *args):
            home = root / name
            home.mkdir(exist_ok=True)
            env = dict(os.environ, XDG_DATA_HOME=str(home), XDG_CACHE_HOME=str(home), XDG_CONFIG_HOME=str(home))
            log = root / f"{name}-{len(logs)}.log"
            with log.open("w") as file:
                proc = subprocess.Popen([binary, "--headless", "--main-pack", current_pack, *args],
                                        stdout=file, stderr=subprocess.STDOUT, env=env)
            logs.append(log)
            children.append(proc)
            return proc, log

        def server():
            proc, log = start("host", "--", "--eldryth-host")
            for _ in range(250):
                if "Eldryth ready" in log.read_text():
                    return proc
                if proc.poll() is not None:
                    break
                time.sleep(.1)
            raise RuntimeError(log.read_text())

        def clients(resume):
            batch = {}
            for name in ("Flint", "Aelia"):
                batch[name] = start(name, "--script", script, "--", "--isolated-local-qa",
                                    name, *(["--resume"] if resume else []))
            for name, (proc, log) in batch.items():
                code = proc.wait(timeout=150)
                text = log.read_text()
                assert code == 0 and "ERROR:" not in text and f"PASS: direct return for {name}" in text, text
                assert resume or "PASS: two distinct travelers" in text, text

        def read_keys():
            return [next((root / n).rglob("radical_origin_realm_keys.json")).read_bytes()
                    for n in ("Flint", "Aelia")]

        try:
            proc = server()
            clients(False)
            proc.terminate()
            proc.wait(timeout=10)
            ledger = next((root / "host").rglob(f"radical_realm_127_0_0_1_{port}.json"))
            original = ledger.read_bytes()
            profiles = json.loads(original)["profiles"]
            assert len(profiles) == 2 and {p["name"] for p in profiles.values()} == {"Flint", "Aelia"}
            keys = read_keys()
            assert keys[0] != keys[1]
            current_pack = pack
            endpoint.unlink()
            proc = server()
            assert endpoint.read_text() == sample
            clients(True)
            proc.terminate()
            proc.wait(timeout=10)
            assert read_keys() == keys and ledger.read_bytes() == original
            print("PASS: two Start Game clients, no local fallback, server restart, address recovery, same keys and exactly two unchanged profiles")
            endpoint.write_text(f"127.0.0.1:{port+1}\n")
            rejected, log = start("host", "--", "--eldryth-host")
            assert rejected.wait(timeout=20) == 2 and "already hosts" in log.read_text()
            assert ledger.read_bytes() == original
            endpoint.write_text(sample)
            ledger.rename(ledger.with_suffix(".backup"))
            rejected, log = start("host", "--", "--eldryth-host")
            assert rejected.wait(timeout=20) == 2 and "ledger is missing" in log.read_text()
            assert not ledger.exists()
            print("PASS: refused changed host address and refused to replace a missing ledger")
        finally:
            for child in children:
                if child.poll() is None:
                    child.kill()
                    child.wait()


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("pack", type=Path)
    parser.add_argument("--port", type=int, default=26242)
    parser.add_argument("--upgrade-from", type=Path)
    options = parser.parse_args()
    exercise(options.pack.resolve(strict=True), options.port, options.upgrade_from)
