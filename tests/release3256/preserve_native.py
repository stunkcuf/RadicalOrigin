"""Repack exact prior native resources, replacing only the newly exported scripts (subset flow export is supported).
Usage: preserve_native.py prior.pck freshly_exported.pck game_directory output.pck.
The old and final shipped SHA-256 pins are checked; no assets are synthesized."""
import hashlib, json, struct, subprocess, sys, tempfile
from pathlib import Path, PurePosixPath

def read_pack(path):
    a = Path(path).read_bytes()
    assert a[:8] == b"GDPC\x04\x00\x00\x00", "Expected v4 PCK"
    base, idx = struct.unpack_from("<QQ", a, 24)
    assert 104 <= base <= idx < len(a)
    count, = struct.unpack_from("<I", a, idx)
    assert 1 <= count <= 10000
    pos = idx + 4
    result = {}
    for _ in range(count):
        n, = struct.unpack_from("<I", a, pos)
        pos += 4
        name = a[pos:pos+n].rstrip(b"\x00").decode()
        pos += n
        offset, size = struct.unpack_from("<QQ", a, pos)
        md5 = a[pos+16:pos+32]
        flags, = struct.unpack_from("<I", a, pos+32)
        pos += 36
        parts = PurePosixPath(name)
        assert name and not parts.is_absolute() and ".." not in parts.parts and "\\" not in name
        assert flags == 0 and name not in result and base + offset + size <= idx
        data = a[base+offset:base+offset+size]
        assert hashlib.md5(data).digest() == md5
        result[name] = data
    return result

old, exported, game, target = map(lambda p: Path(p).resolve(), sys.argv[1:])
assert hashlib.sha256(old.read_bytes()).hexdigest() == "24587db8c6bcda612de1108eadf12c95d80fc16ca167faa0326ab2c1f637f9be"
prior, new = read_pack(old), read_pack(exported)
assert len(prior)==408
changed = {f'{name}.gdc' for name in ("game","combat_input","trial_sim","trial_runtime","trial_hud","release_info")}
assert changed <= prior.keys() and changed <= new.keys()
assert all(prior[k] != new[k] for k in changed)
additions={"mouse_combat_preferences.gdc","mouse_combat_preferences.gd.remap"}
assert additions <= new.keys() and not additions & prior.keys()
expected = {**{k: new[k] if k in changed else v for k, v in prior.items()}, **{k:new[k] for k in additions}}
with tempfile.TemporaryDirectory(prefix="preserve-native-3255-") as tmp:
    root = Path(tmp) / "resources"
    root.mkdir()
    for name, data in expected.items():
        path = root / name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(data)
    listing = Path(tmp) / "resources.json"
    listing.write_text(json.dumps(list(expected)))
    helper = Path(__file__).resolve().with_name("preserve_pack.gd")
    subprocess.run(["godot", "--headless", "--path", str(game), "--script", str(helper), "--", str(root), str(listing), str(target)], check=True)
assert read_pack(target) == expected
print("Verified", len(prior)-len(changed), "byte-identical resources and",len(changed),"updated scripts and",len(additions),"new script entries.")
print(hashlib.sha256(target.read_bytes()).hexdigest())
