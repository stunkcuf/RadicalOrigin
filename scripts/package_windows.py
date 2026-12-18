"""Build the root-level Windows player ZIP from an explicit file allowlist."""
import argparse
import hashlib
from pathlib import Path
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
    digest = hashlib.sha256(pack.read_bytes()).hexdigest()
    if f'const BASE="{digest}"' not in (root/"launcher/boot.gd").read_text():
        raise ValueError("Launcher source and fallback pack disagree")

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
