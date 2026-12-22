"""Reassemble the dedicated-only package using the verified immutable runtime prefix."""
from pathlib import Path
import hashlib, struct, sys
runtime=Path(sys.argv[1]).read_bytes()
pack=Path(sys.argv[2]).read_bytes()
out=Path(sys.argv[3])
assert len(runtime)>=75827976 and runtime[:4]==b"\x7fELF"
prefix=bytearray(runtime[:75827976])
tail=pack+struct.pack("<Q",len(pack))+b"GDPC"
struct.pack_into("<Q",prefix,75826792,len(tail))
out.write_bytes(prefix+tail)
out.chmod(0o700)
print("Dedicated executable SHA-256:",hashlib.sha256(out.read_bytes()).hexdigest())
