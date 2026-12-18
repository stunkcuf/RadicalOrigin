#!/usr/bin/env python3
"""Eight isolated ENet clients, one rejected overflow connection, three zones."""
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
    with tempfile.TemporaryDirectory(prefix="capacity-qa-") as tmp:
        root = Path(tmp)
        processes = []
        server_env, server_save, server_hash = isolated_env(root, "server")
        clients = [isolated_env(root, f"client-{i}") for i in range(8)]
        probe_env, probe_save, probe_hash = isolated_env(root, "overflow")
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
            server = spawn(server_env, server_log, [f"--realm-server={port},127.0.0.1", "--realm-qa=8,0,capacity"])
            wait_log(server_log, "Realm ready:", server)
            for i, (env, _, _) in enumerate(clients):
                log = output / f"client-{i}.txt"
                client = spawn(env, log, [f"--realm-capacity-client={port},{i}"])
                wait_log(log, f"PASS: capacity profile admitted {i}", client)
            wait_log(server_log, "eight real realm peers admitted", server)
            probe_log = output / "overflow.txt"
            probe = spawn(probe_env, probe_log, [f"--realm-probe={port},capacity"])
            if probe.wait(timeout=20):
                raise RuntimeError(f"Overflow probe failed; see {probe_log}")
            check_log(probe_log, ["ninth realm connection denied without creating a profile"])
            deadline = time.monotonic() + 155
            for proc in processes:
                if proc.wait(timeout=max(1, deadline-time.monotonic())) != 0:
                    raise RuntimeError(f"Capacity process failed; see {output}")
            check_log(server_log, ["eight real realm peers admitted", "three zones, fifth Tideglass entrant denied",
                                   "all eight heroes returned", "ninth admission denied before persistence", "all 24 realm messages accepted"])
            profiles = json.loads(ledger.read_text())["profiles"]
            if len(profiles) != 8 or digest(server_save) != server_hash or digest(probe_save) != probe_hash:
                raise RuntimeError("Profile count or campaign fixture changed")
            if (Path(probe_env["XDG_DATA_HOME"]) / "godot/app_userdata/Radical Origins/radical_origin_realm_keys.json").exists():
                raise RuntimeError("Rejected ninth player acquired persistent identity")
            blocked = 0
            for i, (env, save, original) in enumerate(clients):
                log = output / f"client-{i}.txt"
                check_log(log, ["complete paged eight-hero roster and eight 3D avatars",
                                "eight realm members across three isolated zones",
                                "complete eight-hero paged roster restored", "received all 24 authoritative realm messages"])
                if i == 0:
                    check_log(log, ["live Wayfinder map key, mouse route selection, marker position, Escape and no combat intent"])
                blocked += "fifth entrant remained in Waystation" in log.read_text()
                key_file = Path(env["XDG_DATA_HOME"]) / "godot/app_userdata/Radical Origins/radical_origin_realm_keys.json"
                key = json.loads(key_file.read_text())["keys"][endpoint]
                profile = profiles[hashlib.sha256(key.encode()).hexdigest()]
                if digest(save) != original or (profile["name"], profile["style"], profile["people"]) != (f"Capacity Hero {i}", i % 4, i % 5):
                    raise RuntimeError("Campaign fixture or realm identity changed")
                if any(profile[field] != 0 for field in ["clears", "ore", "seal", "commissions", "expeditions", "atlas", "heartwood", "tidal", "aether", "relics", "relic"]):
                    raise RuntimeError("Capacity scenario created progression")
            if blocked != 1:
                raise RuntimeError(f"Expected exactly one blocked dungeon entrant, got {blocked}")
            print("PASS: eight actual remote clients; ninth rejected, one blocked dungeon entrant, three-zone split, complete paged roster on return, 24 realm chats, exact campaign fixtures preserved and no overflow profile", flush=True)
        finally:
            for proc in processes:
                if proc.poll() is None:
                    proc.kill()
                    proc.wait()


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--port", type=int, default=24960)
    parser.add_argument("command", nargs=argparse.REMAINDER)
    args = parser.parse_args()
    command = args.command[1:] if args.command[:1] == ["--"] else args.command
    if not command:
        parser.error("Supply Godot executable and options after --")
    run(command, args.output, args.port)
