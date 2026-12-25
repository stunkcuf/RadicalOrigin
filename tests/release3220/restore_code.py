"""Recover cumulative editable code through 3220, without inventing missing assets.
Inputs: retained 3128 archive, updates/candidates directory, new destination.
For raw graphics use independently hashed approved original handoffs and the existing
3142 recovery documentation; exact shipped binary art is not a substitute for editable meshes.
No network, secrets, account data, deployment or player installation.
"""
from pathlib import Path
import hashlib, json, shutil, subprocess, sys
from zipfile import ZipFile
archive, patchdir, out = map(lambda p: Path(p).resolve(), sys.argv[1:])
manifest = json.loads(Path(__file__).with_name("source-chain.json").read_text())
assert not out.exists(), "Never overwrite an existing source"
with archive.open("rb") as f:
    assert hashlib.file_digest(f, "sha256").hexdigest() == manifest["archiveSha256"]
for p in manifest["patches"]:
    data = (patchdir / p["file"]).read_bytes()
    assert hashlib.sha256(data).hexdigest() == p["sha256"]
    assert hashlib.sha1(b"blob " + str(len(data)).encode() + b"\0" + data).hexdigest() == p["gitBlob"]
out.mkdir()
with ZipFile(archive) as z:
    for item in z.infolist():
        if not item.filename.startswith("source-project/"): continue
        target = out / item.filename.removeprefix("source-project/")
        assert target.resolve().is_relative_to(out)
        if item.is_dir():
            target.mkdir(parents=True, exist_ok=True)
            continue
        target.parent.mkdir(parents=True, exist_ok=True)
        with z.open(item) as source, target.open("wb") as destination:
            shutil.copyfileobj(source, destination)
for entry in manifest["patches"]:
    file = patchdir / entry["file"]
    opts = ["--exclude=ROADMAP.md", "--exclude=docs/*", "--exclude=tests/evidence/*"] if file.name[:4] >= "3132" else []
    subprocess.run(["git", "apply", "--check", *opts, str(file)], cwd=out, check=True)
    subprocess.run(["git", "apply", *opts, str(file)], cwd=out, check=True)
print("Recovered", len(manifest["patches"]), "verified source patches, through build 3220.")
print("Restore original approved assets from hashed handoffs as needed; do not substitute assets.")
