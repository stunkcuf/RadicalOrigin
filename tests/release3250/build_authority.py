"""Reconstruct the pinned Godot Linux executable with an embedded PCK."""
from pathlib import Path
import hashlib
import struct
import sys

BOOT_BYTES = 75_827_976
EMBEDDED_SIZE_OFFSET = 75_826_792

source = Path(sys.argv[1])
pack_path = Path(sys.argv[2])
target = Path(sys.argv[3])
prefix = bytearray(source.read_bytes()[:BOOT_BYTES])
assert len(prefix) == BOOT_BYTES
pack = pack_path.read_bytes()
tail = pack + struct.pack("<Q", len(pack)) + b"GDPC"
struct.pack_into("<Q", prefix, EMBEDDED_SIZE_OFFSET, len(tail))
target.write_bytes(prefix + tail)
target.chmod(0o700)
print(len(pack), len(tail), target.stat().st_size)
print(hashlib.sha256(tail).hexdigest())
print(hashlib.sha256(target.read_bytes()).hexdigest())
