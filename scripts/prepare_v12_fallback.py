#!/usr/bin/env python3
"""Reconstruct pinned 3019 gameplay with v12-preserving persistence, offline."""
from pathlib import Path
import argparse
import subprocess

ROOT = Path(__file__).resolve().parents[1]
TREE = "56a0ac5398b2aa5430aa997c2892265a667b5d20"
PATCH = ROOT / "hosting/cloudflare/fallback/3019-v12.patch"

def prepare(destination: Path):
    destination = destination.resolve()
    destination.mkdir(mode=0o700)
    archive = subprocess.run(
        ["git", "archive", TREE, "game"], cwd=ROOT, check=True, stdout=subprocess.PIPE
    ).stdout
    subprocess.run(["tar", "-xf", "-"], cwd=destination, input=archive, check=True)
    subprocess.run(["patch", "--batch", "--forward", "--fuzz=0", "-p1", "-i", str(PATCH)],
                   cwd=destination, check=True)
    print("Prepared pinned 3019 gameplay with v12-preserving storage at", destination / "game")

if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("destination", type=Path)
    prepare(parser.parse_args().destination)
