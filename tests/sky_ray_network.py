"""Four Godot processes, one private test realm. Usage: python tests/sky_ray_network.py /path/to/RadicalOrigins.exe 26030"""
from pathlib import Path
import os
import subprocess
import sys
import tempfile
import time


def run(pack, port):
    with tempfile.TemporaryDirectory() as root:
        jobs = {}

        def launch(role):
            folder = Path(root, role)
            folder.mkdir()
            env = dict(os.environ, XDG_DATA_HOME=str(folder), XDG_CONFIG_HOME=str(folder),
                       XDG_CACHE_HOME=str(folder))
            cmd = ["godot", "--headless", "--main-pack", str(pack), "--script",
                   str(Path(__file__).resolve().with_suffix(".gd")), "--",
                   "--isolated-local-qa", role, str(port)]
            log = folder / "output.txt"
            with log.open("w") as out:
                jobs[role] = (subprocess.Popen(cmd, env=env, stdout=out, stderr=subprocess.STDOUT), log)

        def wait_for(role, marker):
            process, log = jobs[role]
            limit = time.monotonic() + 40
            while time.monotonic() < limit and process.poll() is None:
                if marker in log.read_text():
                    return
                time.sleep(.1)
            raise RuntimeError(f"{role} failed to reach {marker}")

        try:
            launch("Authority")
            wait_for("Authority", "Listening")
            launch("Reed")
            launch("Aelia")
            wait_for("Aelia", "Cut confirmed")
            launch("Flint")
            for role in ["Flint", "Aelia", "Reed", "Authority"]:
                process, log = jobs[role]
                if process.wait(timeout=85) or "PASS:" not in log.read_text() or "ERROR:" in log.read_text():
                    raise RuntimeError(f"{role} failed")
        finally:
            for role, (process, log) in jobs.items():
                if process.poll() is None:
                    process.kill()
                    process.wait()
                print(role, log.read_text())


if __name__ == "__main__":
    run(Path(sys.argv[1]).resolve(strict=True), int(sys.argv[2]))
