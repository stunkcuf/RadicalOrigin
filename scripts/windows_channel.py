"""Stage one tested Windows pack as a single reviewable channel change."""
import hashlib
import json
from pathlib import Path
import sys

def stage(source: Path, number: int, folder: Path):
    data = source.read_bytes()
    if not data.startswith(b"GDPC") or len(data)>67108864:
        raise ValueError("Expected a Godot pack up to 64 MiB")
    target = folder / "channel.json"
    last = json.loads(target.read_text())["build"] if target.exists() else 3000
    if not last < number <= 999999999:
        raise ValueError("Use a higher build number, including for fixes")
    manifest = dict(format="eldryth-win64-godot48-v1", build=number, bytes=len(data),
                    sha256=hashlib.sha256(data).hexdigest())
    (folder/"game.pck").write_bytes(data)
    target.write_text(json.dumps(manifest, indent=2)+"\n")

if __name__=="__main__":
    stage(Path(sys.argv[1]),int(sys.argv[2]),Path(__file__).resolve().parents[1]/"updates/windows")
