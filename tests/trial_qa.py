#!/usr/bin/env python3
"""Isolated loopback QA for Radical Origins, Linux Godot/test hosts.

Usage: python3 tests/trial_qa.py --output /tmp/ro-qa --players 4 --port 24680 \
           -- godot --headless --path game
For a native Linux release use --network-only; assertion tests require the editor
engine even when loading a Windows or Linux embedded pack with --main-pack.
"""
import argparse
import hashlib
import json
import os
from pathlib import Path
import subprocess
import tempfile
import time

FIXTURE = dict(name="Preserved QA hero", faction=0, sub=0, build="Warrior",
               stats=[15, 13, 15, 8, 10, 10], region=0, found=1, collected=[0],
               kills=1, level=2, xp=12, gold=65, relics=[], ending=-1)
ERRORS = ("SCRIPT ERROR", "Parse Error", "ERROR:", "WARNING:", "NETWORK QA failed")
SUITES = {
    "self-test": ("PASS: Starfall Coast two-way walk", "PASS: Windreach v7 backup", "PASS: authoritative trial model", "PASS: cooperative relay objectives",
                  "PASS: seven restoration plazas", "PASS: 7 settlement Waystones", "PASS: dedicated realm profile ledger", "PASS: shared waystation", "PASS: Ashglass expedition", "PASS: independent realm zones", "PASS: Echo Atlas personal cross-zone quest", "PASS: Heartwood public frontier", "PASS: Aether armory", "PASS: Tideglass reservoir", "PASS: realm social", "PASS: eight-player realm capacity", "PASS: Wayfinder atlas", "PASS: realm presentation"),
    "interaction-test": ("PASS: single Eldryth title",),
    "atlas-layout-test": ("PASS:",),
}


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def isolated_env(root, name):
    folder = root / name
    data = folder / "godot" / "app_userdata" / "Radical Origins"
    data.mkdir(parents=True)
    save = data / "radical_origin_campaign.json"
    save.write_text(json.dumps({**FIXTURE, "name": f"QA {name}"}) + "\n")
    env = dict(os.environ, XDG_DATA_HOME=str(folder), XDG_CONFIG_HOME=str(folder / "config"))
    return env, save, digest(save)


def check_log(log, required):
    contents = log.read_text(errors="replace")
    for marker in required:
        if marker not in contents:
            raise RuntimeError(f"{log}: missing {marker!r}")
    if any(marker in contents for marker in ERRORS):
        raise RuntimeError(f"{log}: unexpected engine error/warning")


def regression(root, output, command):
    env, save, original = isolated_env(root, "regression")
    for suite, markers in SUITES.items():
        log = output / f"{suite}.txt"
        with log.open("w") as stream:
            subprocess.run([*command, "--", f"--{suite}"], env=env, stdout=stream,
                           stderr=subprocess.STDOUT, timeout=180, check=True)
        check_log(log, markers)
        print(f"PASS: {suite}", flush=True)
    if digest(save) != original:
        raise RuntimeError("Regression suite changed the normal campaign save")


def network(root, output, command, players, port):
    processes = []
    # Four-peer QA exercises every combat class; two peers are mage + cleric.
    styles = [1, 3, 0, 2]
    try:
        for i in range(players):
            role = "host" if i == 0 else "client"
            log = output / f"network-{i}.txt"
            env, save, original = isolated_env(root, f"peer-{i}")
            with log.open("w") as stream:
                proc = subprocess.Popen(
                    [*command, "--", f"--trial-net-{role}={port},{players},{styles[i]}"],
                    env=env, stdout=stream, stderr=subprocess.STDOUT)
            processes.append((proc, log, save, original))
            if i == 0:
                time.sleep(1)
        deadline = time.monotonic() + 175
        for i, (proc, log, save, original) in enumerate(processes):
            code = proc.wait(timeout=max(1, deadline-time.monotonic()))
            if code != 0:
                raise RuntimeError(f"{log}: exit code {code}")
            required = [f"observed {players} real ENet peers",
                        "replicated ready check", "both relay alignments",
                        "all three waves and shared victory", "private trial host and remote peers exchanged party chat and rally beacons"]
            if i == 0:
                required.append("host rejected invalid client intents and cleaned up disconnected peers")
            check_log(log, required)
            if digest(save) != original:
                raise RuntimeError(f"{log}: original campaign fixture changed")
        print(f"PASS: {players} live ENet processes, ready check, both relay objectives, "
              "three-wave shared victory, invalid intents and disconnect cleanup; "
              "all populated campaign fixtures byte-identical", flush=True)
    finally:
        for proc, *_ in processes:
            if proc.poll() is None:
                proc.kill()
                proc.wait()


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--players", type=int, choices=(2, 3, 4), default=4)
    parser.add_argument("--port", type=int, default=24680)
    modes = parser.add_mutually_exclusive_group()
    modes.add_argument("--network-only", action="store_true")
    modes.add_argument("--regression-only", action="store_true")
    parser.add_argument("command", nargs=argparse.REMAINDER)
    args = parser.parse_args()
    command = args.command
    if command and command[0] == "--":
        command = command[1:]
    if not command:
        parser.error("Supply the Godot executable and options after --")
    args.output.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix="radical-qa-") as directory:
        root = Path(directory)
        if not args.network_only:
            regression(root, args.output, command)
        if not args.regression_only:
            network(root, args.output, command, args.players, args.port)


if __name__ == "__main__":
    main()
