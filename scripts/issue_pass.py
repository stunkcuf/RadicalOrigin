"""Create a NEW private Eldryth admission list. Never log or bundle player passes."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import secrets
import sys


def digest(value):
    return hashlib.sha256(value.encode("ascii")).hexdigest()


def issue(path, count):
    if not 1 <= count <= 256:
        raise ValueError("Choose between 1 and 256 passes")
    passes = [secrets.token_hex(16) for _ in range(count)]
    fingerprints = [digest(digest("Eldryth/1/" + code)) for code in passes]
    with os.fdopen(os.open(path, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600), "w") as stream:
        json.dump(fingerprints, stream)
    return passes


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("path", type=Path, help="New eldryth_access.json in the operator's private data directory")
    parser.add_argument("--count", type=int, default=2)
    options = parser.parse_args()
    if not sys.stdout.isatty():
        parser.error("Use a private terminal. Do not redirect the passes.")
    for index, code in enumerate(issue(options.path, options.count), 1):
        print(index, "-".join(code[i:i+8] for i in range(0, 32, 8)))
