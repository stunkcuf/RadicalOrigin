"""Build the root-level Windows player ZIP from an explicit file allowlist."""
import argparse
import hashlib
import os
from pathlib import Path
import subprocess
import tempfile
import zipfile


def package(exe, pack, notices, target):
    with exe.open("rb") as launcher:
        if launcher.read(2) != b"MZ":
            raise ValueError("Expected a Windows executable")
        launcher.seek(-12, 2)
        size = int.from_bytes(launcher.read(8), "little")
        if launcher.read(4) != b"GDPC" or not 0 < size <= 1024 * 1024:
            raise ValueError("Expected a small embedded launcher")
        launcher.seek(-12-size, 2)
        embedded = launcher.read(size)
        if not embedded.startswith(b"GDPC") or b"res://boot.tscn" not in embedded:
            raise ValueError("Not the Radical Origins launcher")
    root = Path(__file__).resolve().parents[1]
    # Inspect the actual exported executable, not today's source placeholder.
    # This also allows reusing a previously verified permanent launcher/seed.
    # A public, invite-free build can patch successfully but cannot connect.
    with tempfile.TemporaryDirectory(prefix="patch-test-") as isolated:
        env = dict(os.environ, XDG_DATA_HOME=isolated, XDG_CONFIG_HOME=isolated,
                   XDG_CACHE_HOME=isolated)
        command = ["godot", "--headless", "--main-pack", str(exe.resolve()),
                   "--script", str(root/"tests/invited_launcher_qa.gd"), "--",
                   "--isolated-local-qa", str(pack.resolve())]
        result = subprocess.run(command, env=env, capture_output=True, text=True, timeout=45)
        if result.returncode or "PASS: distributed root launcher carries hosted access" not in result.stdout:
            raise ValueError("Refusing to package a launcher without a verified hosted access handoff and matching seed")

    files = {"RadicalOrigins.exe": exe, "Eldryth.base.pck": pack}
    for name in ("GODOT_AUTHORS.md", "GODOT_COPYRIGHT.txt", "GODOT_LICENSE.txt"):
        files["licenses/"+name] = notices/name
    assets = root/"game/assets"
    for path in [assets/"ASSET_CREDITS.md", *sorted(assets.glob("LICENSE-*.txt"))]:
        files["licenses/"+path.name] = path
    if any(not p.is_file() or p.is_symlink() for p in files.values()):
        raise ValueError("Missing files or unsafe inputs")

    with zipfile.ZipFile(target, "x", zipfile.ZIP_DEFLATED, compresslevel=5) as archive:
        for name, source in files.items():
            archive.write(source, name)
    with zipfile.ZipFile(target) as archive:
        if archive.testzip() or archive.namelist() != list(files):
            raise ValueError("Invalid player archive")
        for name, source in files.items():
            if archive.read(name) != source.read_bytes():
                raise ValueError(f"Incorrect contents for {name}")
    print(target.name, target.stat().st_size, hashlib.sha256(target.read_bytes()).hexdigest())


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    for key in ("exe", "pack", "notices", "target"):
        parser.add_argument(key, type=Path)
    package(**vars(parser.parse_args()))
