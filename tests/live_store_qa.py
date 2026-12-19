"""Exercise failure paths without using any existing campaign or server."""
import json
from pathlib import Path
import sqlite3
import sys
import tempfile

sys.path.insert(0, str(Path(__file__).resolve().parents[1]/"scripts"))
import realm_live as live
import realm_snapshot as cold


def rejected(fn, errors=(ValueError,)):
    try:
        fn()
    except errors:
        return
    raise AssertionError("Operation should have failed")


def exercise(base):
    source = base/"stopped"
    source.mkdir()
    key = "a"*64
    (source/cold.LEDGER).write_text('{"version":10,"profiles":{}}')
    (source/cold.WORLD).write_bytes(live.EMPTY_MAP)
    (source/cold.BINDING).write_text("127.0.0.1:24781\n")
    (source/cold.POLICY).write_text(json.dumps([key]))
    db = base/"authority.sqlite"
    rejected(lambda: live.writer(db).__enter__(), (FileNotFoundError,))
    assert not db.exists()
    snapshot = base/"cold"
    cold.backup(source, snapshot)
    live.seed(snapshot, db)
    with live.writer(db) as conn:
        home = base/"actor"
        files = live.materialize(conn, home)
        original = files.copy()
        ledger = json.loads(files[cold.LEDGER])
        ledger["profiles"][key] = dict(name="Ember", people=2, style=0)
        data = json.dumps(ledger).encode()
        conn.execute("""CREATE TEMP TRIGGER refuse BEFORE INSERT ON state
                      WHEN NEW.name LIKE '%.fog' BEGIN SELECT RAISE(ABORT, 'full'); END""")
        rejected(lambda: live.commit(conn, files, cold.LEDGER, data), (sqlite3.IntegrityError,))
        assert files == original == live.read_state(conn)
        conn.execute("DROP TRIGGER refuse")
        live.commit(conn, files, cold.LEDGER, data)
        assert files[cold.WORLD+"."+key+".fog"] == live.EMPTY_MAP
        rejected(lambda: live.commit(conn, files, cold.LEDGER, original[cold.LEDGER]))
        rejected(lambda: live.commit(conn, files, cold.POLICY, b"[]"))
        ledger["profiles"][key]["style"] = 3
        rejected(lambda: live.commit(conn, files, cold.LEDGER, json.dumps(ledger).encode()))
        # Migrate only after a real first supply transaction. Legacy schema
        # is still supported until then; a stale binary may not erase supplies.
        prior = files[cold.LEDGER]
        migrated = json.loads(prior)
        migrated["version"] = 11
        migrated["profiles"][key]["supplies"] = [2, 1, 0]
        for invalid in ([100, 0, 0], [0, 0, 21], [False, 0, 0], [1.5, 0, 0], []):
            bad = json.loads(json.dumps(migrated))
            bad["profiles"][key]["supplies"] = invalid
            rejected(lambda: live.commit(conn, files, cold.LEDGER, json.dumps(bad).encode()))
        live.commit(conn, files, cold.LEDGER, json.dumps(migrated).encode())
        assert json.loads(files[cold.LEDGER]) == migrated
        rejected(lambda: live.commit(conn, files, cold.LEDGER, prior))
        for fields in [dict(seq=1, file="", size=0), dict(seq=2, file="../foo", size=0)]:
            (home/"commit.pending").write_text(json.dumps(fields))
            rejected(lambda: live.process_request(conn, files, home, 2))
            assert not (home/"commit.done").exists()
        assert files == live.read_state(conn)
        with conn:
            conn.execute("UPDATE state SET data=? WHERE name=?", (b"damaged",cold.LEDGER))
        rejected(lambda: live.read_state(conn))
    print("PASS: missing database, disk rollback, paired hero/map creation, identity, stale requests and damage")


if __name__ == "__main__":
    with tempfile.TemporaryDirectory() as tmp:
        exercise(Path(tmp))
