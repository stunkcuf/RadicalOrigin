"""Pure disposable v12 disk/checkpoint/snapshot validation; no live access."""
import json
from pathlib import Path
import subprocess
import sys
import tempfile

ROOT=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(ROOT/"scripts"))
import realm_snapshot as cold
import realm_live as live

def run():
    with tempfile.TemporaryDirectory(prefix="progression-snapshot-") as folder:
        d=Path(folder)
        h=d/"source"
        h.mkdir()
        a="a"*64
        b="b"*64
        files={cold.BINDING:b"127.0.0.1:24781\n",cold.POLICY:json.dumps([a,b]).encode(),
               cold.WORLD:live.EMPTY_MAP,cold.WORLD+"."+a+".fog":live.EMPTY_MAP,cold.WORLD+"."+b+".fog":live.EMPTY_MAP}
        p={"name":"Aster","people":4,"style":1,"supplies":[1,0,0],"advancement":[100,1,0,0]}
        q={"name":"Briar","people":2,"style":0,"supplies":[0,0,0],"advancement":[0,0,0,0]}
        def ledger(advancement):
            return json.dumps({"version":12,"profiles":{a:{**p,"advancement":advancement},b:q}}).encode()
        files[cold.LEDGER]=ledger(p["advancement"])
        for n,data in files.items(): (h/n).write_bytes(data)
        cold.validate(files)
        for bad in ([99,1,0,0],[19000,7,7,7],[100,0,0,False],[19001,0,0,0]):
            try: cold.validate({**files,cold.LEDGER:ledger(bad)})
            except ValueError: pass
            else: raise AssertionError("bad advancement accepted")
        snapshot=d/"v12.snapshot"
        cold.backup(h,snapshot)
        cold.restore(snapshot,d/"restored")
        assert (d/"restored"/cold.LEDGER).read_bytes()==files[cold.LEDGER]
        db=d/"checkpoint.db"
        live.seed(snapshot,db)
        with live.writer(db) as conn:
            original=live.read_state(conn)
            for bad in ([99,0,0,0],[100,0,1,0]):
                try: live.commit(conn,original,cold.LEDGER,ledger(bad))
                except ValueError: pass
                else: raise AssertionError("rollback accepted")
                assert live.read_state(conn)==files
            live.commit(conn,original,cold.LEDGER,ledger([300,1,1,0]))
            assert json.loads(live.read_state(conn)[cold.LEDGER])["profiles"][a]["advancement"]==[300,1,1,0]
        subprocess.run(["node",ROOT/"tests/snapshot_qa.mjs",snapshot],check=True)
        print("PASS: v12 Python validation, exact snapshot restore, atomic monotone checkpoint and corrupt/stale archive rejection")
if __name__=="__main__":
    run()
