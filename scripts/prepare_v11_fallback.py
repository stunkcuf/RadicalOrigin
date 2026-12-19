#!/usr/bin/env python3
"""Reconstruct rollback source from the exact 3018 tree, no live state touched."""
from pathlib import Path
import argparse
import subprocess

ROOT = Path(__file__).resolve().parents[1]
TREE = "29d444ef3a521a8fa706a5896f467919aad443f1"
PATCH = ROOT / "hosting/cloudflare/fallback/3018-v11.patch"


def prepare(destination: Path):
    destination = destination.resolve()
    # Refuse to overwrite an existing checkout or build.
    destination.mkdir(mode=0o700)
    archive = subprocess.run(
        ["git", "archive", TREE, "game"], cwd=ROOT, check=True, stdout=subprocess.PIPE
    ).stdout
    subprocess.run(["tar", "-xf", "-"], cwd=destination, input=archive, check=True)
    subprocess.run(
        ["patch", "--batch", "--forward", "-p1", "-i", str(PATCH)],
        cwd=destination, check=True
    )
    print("Prepared pinned 3018 gameplay with v11-preserving storage at", destination / "game")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("destination", type=Path)
    prepare(parser.parse_args().destination)
