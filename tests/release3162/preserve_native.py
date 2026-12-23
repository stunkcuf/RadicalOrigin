"""Repack exact prior native resources, replacing only the seven newly exported scripts.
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
    assert count == 408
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
assert hashlib.sha256(old.read_bytes()).hexdigest() == "026eadfb04c03c4190773845b70267c08dbf27dce73ea10b0b8545342c759634"
prior, new = read_pack(old), read_pack(exported)
assert prior.keys() == new.keys()
changed = {f"{name}.gdc" for name in ("realm_inventory", "realm_store", "realm_wayfinder", "realm_build_workshop", "release_info", "trial_runtime", "trial_sim")}
assert changed <= prior.keys()
assert all(prior[k] != new[k] for k in changed)
expected = {k: new[k] if k in changed else v for k, v in prior.items()}
with tempfile.TemporaryDirectory(prefix="preserve-native-3162-") as tmp:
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
assert hashlib.sha256(target.read_bytes()).hexdigest() == "72666f578453466f537b41a3905c81c99b8742f1688f11dc649eb4b25e632a4e"
print("Verified 401 exact unchanged resources and seven updated compiled scripts.")
