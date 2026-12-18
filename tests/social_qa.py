#!/usr/bin/env python3
"""Three independent realm clients test zone/private delivery, global chat,
rally positions, real composer commands, malformed and spam intents, then travel.
Runs in isolated data directories; no real campaign or realm data touched.
"""
import argparse
import hashlib
import json
from pathlib import Path
import subprocess
import tempfile
import time

from trial_qa import check_log, digest, isolated_env
from realm_qa import wait_log


def run(command, output, port):
    output.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix="social-qa-") as tmp:
        root = Path(tmp)
        processes = []
        server_env, server_save, server_hash = isolated_env(root, "server")
        clients = [isolated_env(root, f"client-{i}") for i in range(3)]
        styles = [1, 3, 0]
        endpoint = f"127.0.0.1:{port}"
        ledger = Path(server_env["XDG_DATA_HOME"]) / f"godot/app_userdata/Radical Origins/radical_realm_127_0_0_1_{port}.json"

        def spawn(env, log, args):
            with log.open("w") as stream:
                proc = subprocess.Popen([*command, "--", *args], env=env,
                                        stdout=stream, stderr=subprocess.STDOUT)
            processes.append(proc)
            return proc

        try:
            server_log = output / "server.txt"
            server = spawn(server_env, server_log, [f"--realm-server={port},127.0.0.1", "--realm-qa=3,0,social"])
            wait_log(server_log, "Realm ready:", server)
            for i, (env, _, _) in enumerate(clients):
                log = output / f"client-{i}.txt"
                client = spawn(env, log, [f"--realm-net-client={port},3,{styles[i]},0,social"])
                wait_log(log, "PASS: realm profile loaded with 0 prior clears", client)
            deadline = time.monotonic() + 100
            for proc in processes:
                if proc.wait(timeout=max(1, deadline-time.monotonic())) != 0:
                    raise RuntimeError(f"Social process failed; see {output}")
            check_log(server_log, ["delivered 6 accepted chats and 3 rallies", "cleared peer rate state"])
            profiles = json.loads(ledger.read_text())["profiles"]
            if len(profiles) != 3 or digest(server_save) != server_hash:
                raise RuntimeError("Server fixture or profile count altered")
            for i, (env, save, original) in enumerate(clients):
                markers = ["real chat composer, nearby-only messages and 3D rallies, realm-wide messages, spam rejected"]
                if i < 2:
                    markers.append("travel removed nearby history and markers, retained realm messages")
                else:
                    markers.append("rally beacon expired without changing progression")
                check_log(output / f"client-{i}.txt", markers)
                key_file = Path(env["XDG_DATA_HOME"]) / "godot/app_userdata/Radical Origins/radical_origin_realm_keys.json"
                key = json.loads(key_file.read_text())["keys"][endpoint]
                profile = profiles[hashlib.sha256(key.encode()).hexdigest()]
                if digest(save) != original or profile["style"] != styles[i]:
                    raise RuntimeError("Campaign fixture or realm identity altered")
                if any(profile[field] != 0 for field in ["clears", "ore", "seal", "commissions", "expeditions", "atlas", "heartwood", "tidal", "aether", "relics", "relic"]):
                    raise RuntimeError("Social interactions created progression")
            if any(x in ledger.read_text() for x in ["Local 1", "Realm 1", "RallyBeacon", "cancelled draft"]):
                raise RuntimeError("Ephemeral chat persisted in ledger")
            print("PASS: 3 actual remote clients in 2 zones; six chats, three rally beacons, no zone leakage, no invalid broadcasts, clean travel and disconnect; exact campaign fixtures preserved and no chat/progression persisted", flush=True)
        finally:
            for proc in processes:
                if proc.poll() is None:
                    proc.kill()
                    proc.wait()


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--port", type=int, default=24840)
    parser.add_argument("command", nargs=argparse.REMAINDER)
    args = parser.parse_args()
    command = args.command[1:] if args.command[:1] == ["--"] else args.command
    if not command:
        parser.error("Supply Godot executable and options after --")
    run(command, args.output, args.port)


if __name__ == "__main__":
    main()
