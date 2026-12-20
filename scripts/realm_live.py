"""Single-writer Linux supervisor for the private TLS realm.

The SQLite file MUST be on persistent storage outside the disposable actor
directory. A fresh database is only created by explicit snapshot import.
"""
import argparse
import contextlib
import fcntl
import hashlib
import json
import os
from pathlib import Path
import shutil
import signal
import sqlite3
import subprocess
import tempfile
import time

import realm_snapshot as cold

EMPTY_MAP = json.dumps(dict(version=1, rows=[0]*20, broad=[0]*20, provinces=0, towns=0)).encode()


def digest(data):
    return hashlib.sha256(data).digest()


def seed(snapshot, database):
    with tempfile.TemporaryDirectory(dir=database.parent) as tmp:
        home = Path(tmp) / "verified"
        cold.restore(snapshot, home)
        db = Path(tmp) / "import.db"
        with contextlib.closing(sqlite3.connect(db)) as conn:
            conn.execute("CREATE TABLE state(name TEXT PRIMARY KEY, data BLOB NOT NULL, sha BLOB NOT NULL)")
            with conn:
                for item in home.iterdir():
                    data = item.read_bytes()
                    conn.execute("INSERT INTO state VALUES(?,?,?)", (item.name, data, digest(data)))
        db.chmod(0o600)
        os.link(db, database)


@contextlib.contextmanager
def writer(database):
    # Lock the database inode for the entire authority lifetime. No implicit
    # database creation on a missing mount or a misspelled path.
    with database.open("r+b") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
        with contextlib.closing(sqlite3.connect(database.resolve().as_uri()+"?mode=rw", uri=True)) as db:
            db.execute("PRAGMA synchronous=FULL")
            if db.execute("PRAGMA quick_check").fetchall() != [("ok",)]:
                raise ValueError("Checkpoint database damaged")
            yield db


def read_state(db):
    files = {}
    for name, data, sha in db.execute("SELECT name,data,sha FROM state"):
        if digest(data) != sha:
            raise ValueError("Checkpoint checksum mismatch")
        files[name] = data
    cold.validate(files)
    return files


def commit(db, files, name, data):
    if not (name in (cold.WORLD, cold.LEDGER) or (cold.PLAYER.fullmatch(name) and name in files)):
        raise ValueError("Unexpected write target")
    if not 0 < len(data) <= 512*1024:
        raise ValueError("Invalid record length")
    updates = {name: data}
    if name == cold.LEDGER:
        previous = json.loads(files[name])
        updated = json.loads(data)
        if updated["version"] < previous["version"]:
            raise ValueError("Ledger version downgrade")
        existing = previous["profiles"]
        proposed = updated["profiles"]
        if not existing.keys() <= proposed.keys():
            raise ValueError("Missing existing hero")
        for key, hero in existing.items():
            if any(hero[field] != proposed[key][field] for field in ("name", "people", "style")):
                raise ValueError("Identity changed")
            if previous["version"] >= 14:
                a = proposed[key].get("weapon_choice")
                if (not isinstance(a, list) or len(a) != 2 or type(a[0]) is not int
                        or a[0] & hero["weapon_choice"][0] != hero["weapon_choice"][0]):
                    raise ValueError("Weapon ownership decreased")
            if previous["version"] >= 13:
                a = proposed[key].get("armor")
                if (not isinstance(a, list) or len(a) != 2 or type(a[0]) is not int
                        or a[0] & hero["armor"][0] != hero["armor"][0]):
                    raise ValueError("Chest ownership decreased")
            if previous["version"] >= 12:
                a = proposed[key].get("advancement")
                if (not isinstance(a, list) or len(a) != 4
                        or any(type(n) is not int or n < old
                               for n, old in zip(a, hero["advancement"]))):
                    raise ValueError("Character advancement decreased")
        # If the server dies between creation and first movement, the hero
        # must still have a valid map in the same durable transaction.
        for key in proposed.keys() - existing.keys():
            updates[cold.WORLD+"."+key+".fog"] = EMPTY_MAP
    cold.validate(files | updates)
    with db:
        for key, value in updates.items():
            db.execute("INSERT OR REPLACE INTO state VALUES (?,?,?)", (key, value, digest(value)))
    files.update(updates)


def process_request(db, files, home, expected):
    pending = home / "commit.pending"
    request = json.loads(pending.read_bytes())
    name = request["file"]
    if request["seq"] != expected:
        raise ValueError("Unexpected commit sequence")
    if expected == 1:
        if name or request["size"] != 0:
            raise ValueError("Missing initial handshake")
    else:
        if name not in files or not name or Path(name).name != name:
            raise ValueError("Unrecognized state file")
        source = home / (name+".tmp")
        if source.is_symlink() or source.stat().st_size != request["size"]:
            raise ValueError("Incomplete staged file")
        commit(db, files, name, source.read_bytes())
    pending.unlink()
    ack = home / "commit.ack"
    ack.write_text(str(expected), encoding="ascii")
    ack.replace(home / "commit.done")


def materialize(db, home):
    files = read_state(db)
    home.mkdir(mode=0o700, parents=True)
    for name, data in files.items():
        (home/name).write_bytes(data)
    return files


def run(database, binary, credentials):
    with writer(database) as db, tempfile.TemporaryDirectory() as runtime:
        home = Path(runtime)/"godot/app_userdata/Radical Origins"
        files = materialize(db, home)
        for name in ("eldryth.key", "eldryth.crt"):
            shutil.copyfile(credentials/name, home/name)
        (home/"eldryth.live").touch()
        env = dict(os.environ, XDG_DATA_HOME=runtime, XDG_CONFIG_HOME=runtime, XDG_CACHE_HOME=runtime)
        proc = subprocess.Popen([binary, "--headless", "--", "--eldryth-secure", "--live-checkpoints"], env=env)
        try:
            print("Authority PID", proc.pid, flush=True)
            expected = 1
            pending = home/"commit.pending"
            while proc.poll() is None:
                if pending.exists():
                    process_request(db, files, home, expected)
                    expected += 1
                else:
                    time.sleep(.004)
            return proc.returncode
        finally:
            if proc.poll() is None:
                proc.terminate()
                try:
                    proc.wait(timeout=4)
                except subprocess.TimeoutExpired:
                    proc.kill()
                    proc.wait()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("database", type=Path)
    sub = parser.add_subparsers(dest="command", required=True)
    for command in ("import", "export"):
        sub.add_parser(command).add_argument("snapshot", type=Path)
    start = sub.add_parser("serve")
    start.add_argument("binary", type=Path)
    start.add_argument("credentials", type=Path)
    args = parser.parse_args()
    os.umask(0o077)
    if args.command == "import":
        seed(args.snapshot, args.database)
    elif args.command == "export":
        with writer(args.database) as db, tempfile.TemporaryDirectory() as tmp:
            home = Path(tmp)/"export"
            materialize(db, home)
            cold.backup(home, args.snapshot)
    else:
        signal.signal(signal.SIGTERM, lambda *_: raise_exit())
        return run(args.database, args.binary.resolve(strict=True), args.credentials)


def raise_exit():
    raise SystemExit(0)


if __name__ == "__main__":
    raise SystemExit(main())
