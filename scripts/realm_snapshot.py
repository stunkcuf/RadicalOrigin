"""Cold backup for the encrypted Eldryth playtest. Keep snapshots private.

Requires an offline server. Archives only the loopback binding, ledger, world,
hero fog/trails, exact migration backups and access fingerprints. Supply TLS
credentials separately. Restore always publishes to a new directory.
"""
import argparse
import base64
import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import socket
import tempfile

BINDING = "eldryth_host.server"
POLICY = "eldryth_access.json"
LEDGER = "radical_realm_127_0_0_1_24781.json"
WORLD = LEDGER + ".world"
REQUIRED = {BINDING, LEDGER, WORLD, POLICY}
PLAYER = re.compile(re.escape(WORLD) + r"\.([0-9a-f]{64})\.fog")
BACKUP = re.compile(re.escape(LEDGER) + r"\.v[1-9][0-9]*-[0-9a-f]{12}\.bak")
MAX_BYTES = 8 * 1024 * 1024


def validate(files):
    if not REQUIRED <= files.keys() or files[BINDING].strip() != b"127.0.0.1:24781":
        raise ValueError("Incomplete or different realm")
    if any(n not in REQUIRED and not PLAYER.fullmatch(n) and not BACKUP.fullmatch(n)
           for n in files):
        raise ValueError("Unexpected state file")
    state = json.loads(files[LEDGER])
    profiles = state["profiles"]
    policy = json.loads(files[POLICY])
    if (state["version"] not in (10, 11, 12, 13, 14) or not isinstance(profiles, dict)
            or not isinstance(policy, list) or not policy or len(set(policy)) != len(policy)
            or any(not re.fullmatch("[0-9a-f]{64}", h) for h in policy)
            or not set(profiles) <= set(policy)):
        raise ValueError("Unsupported ledger or access policy")
    if state["version"] >= 11:
        for hero in profiles.values():
            stock = hero.get("supplies")
            if (not isinstance(stock, list) or len(stock) != 3
                    or any(type(n) is not int or not 0 <= n <= limit
                           for n, limit in zip(stock, (99, 99, 20)))):
                raise ValueError("Invalid supply inventory")
    if state["version"] >= 12:
        for hero in profiles.values():
            a = hero.get("advancement")
            if (not isinstance(a, list) or len(a) != 4
                    or any(type(n) is not int or not 0 <= n <= limit
                           for n, limit in zip(a, (19000, 7, 7, 7)))):
                raise ValueError("Invalid character advancement")
            level = max(lvl for lvl in range(1, 21)
                        if a[0] >= 50 * lvl * (lvl - 1))
            if sum(a[1:]) > level - 1:
                raise ValueError("Unfunded mastery ranks")
    if state["version"] >= 13:
        for hero in profiles.values():
            a = hero.get("armor")
            if (not isinstance(a, list) or len(a) != 2
                    or any(type(n) is not int or not 0 <= n <= limit for n, limit in zip(a, (3, 2)))
                    or (a[1] and not a[0] & (1 << (a[1]-1)))):
                raise ValueError("Invalid chest equipment")
    if state["version"] >= 14:
        for hero in profiles.values():
            a = hero.get("weapon_choice")
            if (not isinstance(a, list) or len(a) != 2
                    or any(type(n) is not int or not 0 <= n <= limit for n, limit in zip(a, (3, 2)))
                    or (a[1] and not a[0] & (1 << (a[1]-1)))):
                raise ValueError("Invalid weapon ownership")
    maps = {match[1] for n in files if (match := PLAYER.fullmatch(n))}
    if maps != set(profiles):
        raise ValueError("Incomplete personal maps")
    for name in files:
        if name == WORLD or PLAYER.fullmatch(name):
            data = json.loads(files[name])
            if not isinstance(data.get("rows"), list) or not isinstance(data.get("broad"), list):
                raise ValueError("Missing survey")


def backup(home, output):
    # This is the same exclusive UDP guard reserved by the Godot TLS server.
    with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as lock:
        lock.bind(("127.0.0.1", 24781))
        files = {}
        for path in home.iterdir():
            if path.name in REQUIRED or PLAYER.fullmatch(path.name) or BACKUP.fullmatch(path.name):
                if path.is_symlink() or not path.is_file():
                    raise ValueError("Expected regular file")
                files[path.name] = path.read_bytes()
        validate(files)
        payload = json.dumps({n: base64.b64encode(v).decode("ascii") for n, v in files.items()},
                             sort_keys=True, separators=(",", ":")).encode("ascii")
        if len(payload) > MAX_BYTES:
            raise ValueError("Snapshot limit exceeded")
        content = b"ELDRYTH1 " + hashlib.sha256(payload).hexdigest().encode("ascii") + b"\n" + payload
        with tempfile.TemporaryDirectory(dir=output.parent) as stage:
            temp = Path(stage) / "snapshot"
            with temp.open("xb") as stream:
                stream.write(content)
                stream.flush()
                os.fsync(stream.fileno())
            temp.chmod(0o600)
            os.link(temp, output)  # Never replace an existing backup.


def restore(source, target):
    if target.exists() or target.is_symlink():
        raise FileExistsError(target)
    with source.open("rb") as stream:
        header = stream.readline(100)
        payload = stream.read(MAX_BYTES + 1)
    if (len(payload) > MAX_BYTES or
            header != b"ELDRYTH1 " + hashlib.sha256(payload).hexdigest().encode("ascii") + b"\n"):
        raise ValueError("Snapshot damaged")
    files = {n: base64.b64decode(v, validate=True) for n, v in json.loads(payload).items()}
    validate(files)
    # Only ever write into a new directory. The caller starts Godot after success.
    target.mkdir(mode=0o700)
    try:
        for name, content in files.items():
            with (target / name).open("xb") as stream:
                stream.write(content)
                stream.flush()
                os.fsync(stream.fileno())
    except BaseException:
        shutil.rmtree(target)
        raise


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("mode", choices=["backup", "restore"])
    parser.add_argument("source", type=Path)
    parser.add_argument("destination", type=Path)
    args = parser.parse_args()
    (backup if args.mode == "backup" else restore)(args.source, args.destination)
