"""Reproduce the existing hosted ELF/PCK concatenation, including section size.
Usage: reconstruct_native.py previous_verified_executable new_native_pack output
"""
from pathlib import Path
import struct, hashlib, sys
previous, pack, output = map(Path, sys.argv[1:])
old = previous.read_bytes()
assert old[:4] == b"\x7fELF" and old[-4:] == b"GDPC"
old_bytes = struct.unpack_from("<Q", old, len(old)-12)[0]
prefix = bytearray(old[:-old_bytes-12])
assert len(prefix) == 75827976
assert struct.unpack_from("<Q", prefix,75826792)[0] == old_bytes+12
p = pack.read_bytes()
assert p[:4] == b"GDPC"
tail = p+struct.pack("<Q",len(p))+b"GDPC"
struct.pack_into("<Q",prefix,75826792,len(tail))
result = prefix+tail
output.write_bytes(result)
output.chmod(0o700)
print("pack",len(p),hashlib.sha256(p).hexdigest())
print("native tail",len(tail),hashlib.sha256(tail).hexdigest())
print("native executable",len(result),hashlib.sha256(result).hexdigest())
