#!/usr/bin/env python3
"""Run a dedicated LAN server and independent real clients twice, with restart.

No production data used. Auth probes, persisted identity, exact rewards, and
client/campaign file integrity checked. Logs contain no bearer keys.
Usage: python3 tests/realm_qa.py --output /tmp/realm-qa --port 24820 --players 4 \
          -- godot --headless --path game
"""
import argparse
import json
from pathlib import Path
import subprocess
import tempfile
import time

from trial_qa import check_log, digest, isolated_env

STYLES = [1, 3, 0, 2]
NAMES = ["Warrior", "Mage", "Rogue", "Cleric"]


def wait_log(path, marker, proc, limit=20):
    deadline = time.monotonic() + limit
    while time.monotonic() < deadline:
        if path.exists() and marker in path.read_text(errors="replace"):
            return
        if proc.poll() is not None:
            break
        time.sleep(.1)
    raise RuntimeError(f"{path}: did not reach {marker!r}")


def run(command, output, players, port, split=False, atlas=False, frontier=False, reservoir=False):
    with tempfile.TemporaryDirectory(prefix="realm-qa-") as folder:
        root = Path(folder)
        env_server, server_save, server_hash = isolated_env(root, "server")
        clients = [isolated_env(root, f"client-{i}") for i in range(players)]
        unknown = isolated_env(root, "unknown-probe")
        key_path = lambda env: Path(env["XDG_DATA_HOME"]) / "godot/app_userdata/Radical Origins/radical_origin_realm_keys.json"
        ledger = Path(env_server["XDG_DATA_HOME"]) / f"godot/app_userdata/Radical Origins/radical_realm_127_0_0_1_{port}.json"
        endpoint = f"127.0.0.1:{port}"
        # Valid-format but unknown key. The server must not silently create it.
        key_path(unknown[0]).write_text(json.dumps({"version": 1, "keys": {endpoint: "0"*64}}))
        token_hashes = []
        suffix = ',split' if split else ',atlas' if atlas else ',frontier' if frontier else ',reservoir' if reservoir else ''
        for previous in ((0,) if split else (0, 1)):
            logs = output / f"round-{previous+1}"
            logs.mkdir(parents=True, exist_ok=True)
            processes = []

            def spawn(env, path, args):
                with path.open("w") as stream:
                    proc = subprocess.Popen([*command, "--", *args], env=env,
                                            stdout=stream, stderr=subprocess.STDOUT)
                processes.append(proc)
                return proc

            try:
                server_log = logs / "server.txt"
                server = spawn(env_server, server_log,
                               [f"--realm-server={port},127.0.0.1", f"--realm-qa={players},{previous}{suffix}"])
                wait_log(server_log, "Realm ready:", server)
                for i, (env, _, _) in enumerate(clients):
                    log = logs / f"client-{i}.txt"
                    client = spawn(env, log, [f"--realm-net-client={port},{players},{STYLES[i]},{previous}{suffix}"])
                    wait_log(log, f"PASS: realm profile loaded with {previous if i==0 else 0} prior Heartwood defenses" if frontier else f"PASS: realm profile loaded with {previous} prior Tideglass clears" if reservoir else f"PASS: realm profile loaded with {previous} prior clears", client)
                    if i == 0 and previous == 0:
                        # Existing live connection owns this key; another connection
                        # using the same local key must be rejected despite free slots.
                        for kind, probe_env in (("duplicate", env), ("unknown", unknown[0])):
                            probe_log = logs / f"probe-{kind}.txt"
                            probe = spawn(probe_env, probe_log, [f"--realm-probe={port},{kind}"])
                            if probe.wait(timeout=18) != 0:
                                raise RuntimeError(f"{probe_log}: auth probe failed")
                            check_log(probe_log, [f"PASS: realm rejected {kind} key"])
                deadline = time.monotonic() + 370
                for proc in processes:
                    if proc.wait(timeout=max(1, deadline-time.monotonic())) != 0:
                        raise RuntimeError(f"Realm process {proc.pid} failed; see {logs}")
                if reservoir:
                    check_log(server_log, ["reservoir restored both valves and defeated custodian, both contributors received durable Tideglass rewards", "dedicated server ran without a local hero, rejected invalid intents and removed all peers"])
                elif frontier:
                    check_log(server_log, ["public encounter defeated surge and colossus, one durable Heartwood reward, safe witness received none", "public encounter reformed without teleporting residents", "server persisted earned Aether spend and personal relic loadout", "dedicated server ran without a local hero, rejected invalid intents and removed all peers"])
                else:
                    check_log(server_log, [f"PASS: dedicated server awarded {1 if split else players} profiles exactly one durable clear",
                                       "PASS: dedicated server ran without a local hero, rejected invalid intents and removed all peers", "restored three Ashglass signals and awarded the party one durable Pathfinder Sigil"])
                if atlas:
                    check_log(server_log, ["persisted one personal Echo Atlas Compass, other profiles untouched"])
                if split:
                    check_log(server_log, ["server simultaneously hosted one waystation resident, two Ashglass adventurers and one trial participant",
                                           "simultaneous zone rewards remained isolated"])
                for i in range(players):
                    if reservoir:
                        check_log(logs / f"client-{i}.txt", ["Tideglass guardians, timed valves, floodgate and custodian; durable reward and medallion", "Tideglass auto-returned to waystation"])
                    elif frontier:
                        check_log(logs / f"client-{i}.txt", ["frontier surge and colossus, personal reward and visible insignia" if i==0 else "frontier surge and colossus, safe witness not rewarded", "frontier reformed while resident remained in zone", "frontier returned individually to waystation", "separate realm I Inventory and J journal", "real forge click spent two Aether" if i==0 else "insufficient-funds forge request rejected by server"] + (["owned relic swap and stow through UI"] if i==0 and previous==1 else []))
                    elif split:
                        markers = ["PASS: realm profile loaded with 0 prior clears", "observed simultaneous isolated zone rosters and exact distinct role rewards"]
                        if STYLES[i] == 1:
                            markers += ["solo dedicated realm completed real combat", "realm profile advanced to 1 clears"]
                        elif STYLES[i] in (0, 3):
                            markers += ["defeated three distinct roaming guardians", "earned Pathfinder Sigil"]
                        check_log(logs / f"client-{i}.txt", markers)
                    else:
                        check_log(logs / f"client-{i}.txt",
                                  [f"PASS: realm profile loaded with {previous} prior clears",
                                   f"PASS: realm profile advanced to {previous+1} clears with visible rank crest",
                                   (f"observed {players} real ENet peers" if players>1 else "solo dedicated realm completed real combat"), "both relay alignments and visual states",
                                   "all three waves and shared victory", "gathered shared Lumenstone", "returned to the shared waystation after victory", "defeated three distinct roaming guardians", "returned from Ashglass to the shared waystation with Pathfinder Sigil"])
                if atlas:
                    check_log(logs / "client-0.txt", ["dedicated realm J journal opens and Escape closes without leaving", "Echo Atlas Compass earned with all three individual readings" if previous == 0 else "Echo Atlas Compass retained after restart"])
                data = json.loads(ledger.read_text())
                profiles = data["profiles"]
                if data["version"] != 10 or len(profiles) != players:
                    raise RuntimeError("Unauthorized or orphan profile appeared")
                new_hashes = []
                for i, (env, save, original) in enumerate(clients):
                    keyfile = key_path(env)
                    key = json.loads(keyfile.read_text())["keys"][endpoint]
                    import hashlib
                    hashed = hashlib.sha256(key.encode()).hexdigest()
                    profile = profiles[hashed]
                    expected = dict(name=f"Realm {NAMES[STYLES[i]]}", people=STYLES[i],
                                    style=STYLES[i], clears=(int(STYLES[i] == 1) if split else previous+1), ore=0, seal=0, commission_active=False, commissions=previous+1, expeditions=(int(STYLES[i] in (0, 3)) if split else previous+1), atlas=(10 if atlas and STYLES[i] == 1 else 0), heartwood=0, tidal=0)
                    if frontier:
                        expected.update(clears=0, commissions=0, expeditions=0, heartwood=previous+1 if i==0 else 0)
                    if reservoir:
                        expected.update(clears=0, commissions=0, expeditions=0, tidal=previous+1)
                    expected["routes"] = 8 if reservoir else 4 if frontier else ({0: 1, 1: 2, 2: 0, 3: 1}[STYLES[i]] if split else 3)
                    expected.update(story=[0]*8, glass=0, aether=expected["clears"]*3+expected["commissions"]+expected["expeditions"]*2+expected["heartwood"]*2+expected["tidal"]*3, relics=0, relic=0)
                    if frontier and i==0:
                        expected.update(aether=0, relics=1 if previous==0 else 5, relic=1 if previous==0 else 3)
                    if profile != expected or key in ledger.read_text() or digest(save) != original:
                        raise RuntimeError("Realm identity, clear ledger or offline save mismatch")
                    new_hashes.append(digest(keyfile))
                if previous and new_hashes != token_hashes:
                    raise RuntimeError("Reconnect changed the local access key")
                token_hashes = new_hashes
                if digest(server_save) != server_hash or digest(unknown[1]) != unknown[2]:
                    raise RuntimeError("A dedicated server/probe changed the offline campaign save")
                if reservoir:
                    print(f"PASS: Tideglass round {previous+1}; two contributors, exact ledger rewards and unchanged campaign fixtures", flush=True)
                elif frontier:
                    print(f"PASS: frontier round {previous+1}, active hero earned Aether and forged relic, safe witness received none; identities, progression and campaign fixtures intact", flush=True)
                elif split:
                    print("PASS: four real clients simultaneously occupied three zones; exact role-specific durable rewards, hashed keys, campaign fixtures intact", flush=True)
                else:
                    print(f"PASS: dedicated round {previous+1}, {players} remote clients; "
                      f"every profile has {previous+1} clears, commissions and expeditions; hashed keys, campaign fixtures intact", flush=True)
            finally:
                for proc in processes:
                    if proc.poll() is None:
                        proc.kill()
                        proc.wait()
        if reservoir:
            print("PASS: independent process restart retained Tideglass clears, Aether and access keys", flush=True)
        elif frontier:
            print("PASS: independent process restart retained Heartwood defenses, owned and equipped relics, Aether balance and access keys", flush=True)
        elif not split:
            print("PASS: independent process restart retained identity, rank, clear/commission/expedition counts and keys; "
              "duplicate/unknown token rejected, no local server hero", flush=True)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--port", type=int, default=24820)
    parser.add_argument("--players", type=int, choices=(1, 2, 3, 4), default=4)
    parser.add_argument("--split", action="store_true", help="Test four clients in three simultaneous zones")
    parser.add_argument("--reservoir", action="store_true", help="Exercise timed valves and cooperative Tideglass encounter across restart")
    parser.add_argument("--frontier", action="store_true", help="Exercise the public encounter, contribution and reset across restart")
    parser.add_argument("--atlas", action="store_true", help="Exercise one player’s personal quest and restart retention")
    parser.add_argument("command", nargs=argparse.REMAINDER)
    args = parser.parse_args()
    command = args.command[1:] if args.command[:1] == ["--"] else args.command
    if not command:
        parser.error("Supply the Godot executable and options after --")
    args.output.mkdir(parents=True, exist_ok=True)
    if args.split and args.players != 4:
        parser.error("--split requires four clients")
    if args.reservoir and (args.split or args.atlas or args.frontier or args.players!=2):
        parser.error("--reservoir requires two clients and is a separate scenario")
    if args.frontier and (args.split or args.atlas or args.players!=2):
        parser.error("--frontier requires two clients and is a separate scenario")
    if args.split and args.atlas:
        parser.error("--atlas and --split are separate scenarios")
    run(command, args.output, args.players, args.port, args.split, args.atlas, args.frontier, args.reservoir)


if __name__ == "__main__":
    main()
