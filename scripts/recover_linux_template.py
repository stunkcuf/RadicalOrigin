#!/usr/bin/env python3
"""Recover the original project-owned Godot Linux export template.

Only the already hash-pinned production export is accepted. Remove its
appended Godot pack; repair the ELF pck placeholder exactly as Godot's
Linux exporter expects. No machine instructions or loaded ELF segment
are changed. Export the current project with Godot, not a hand-built pack.
The output is local-only and never replaces the source executable.
"""
import argparse
import hashlib
import os
from pathlib import Path
import struct

ORIGINAL = "e9698110dde51053067832e82d24a9a0fda2e494f4f1dd1ff481ada70f071728"

def recover(data: bytes) -> bytes:
    if hashlib.sha256(data).hexdigest() != ORIGINAL:
        raise ValueError("Unexpected production executable")
    if data[:6] != b"\x7fELF\x02\x01" or data[-4:] != b"GDPC":
        raise ValueError("Expected little-endian ELF64 with embedded pack")
    pack_length, = struct.unpack_from("<Q", data, len(data)-12)
    start = len(data)-12-pack_length
    shoff, = struct.unpack_from("<Q", data, 40)
    entsize, count, strings = struct.unpack_from("<HHH", data, 58)
    if not (0 < shoff < start and entsize == 64 and 0 < strings < count and shoff+count*entsize <= start):
        raise ValueError("Unexpected ELF section table")
    if data[start:start+4] != b"GDPC":
        raise ValueError("Pack header mismatch")
    def section(i):
        return struct.unpack_from("<IIQQQQIIQQ", data, shoff+i*entsize)
    st = section(strings)
    names = data[st[4]:st[4]+st[5]]
    matches = [i for i in range(count) if names[section(i)[0]:].split(b"\0",1)[0]==b"pck"]
    if len(matches)!=1:
        raise ValueError("Missing unique pck section")
    i=matches[0]
    _,kind,flags,address,offset,size,*_ = section(i)
    if not (kind==1 and flags==2 and offset==start and size==pack_length+12 and address+8<shoff
            and data[address:address+8]==b"\0"*8):
        raise ValueError("Unexpected pck section or placeholder")
    # The next loaded section confirms the existing eight-byte placeholder.
    following=section(i+1)
    if following[3]!=address+8 or following[4]!=address+8:
        raise ValueError("Unexpected adjacent ELF section")
    output=bytearray(data[:start])
    struct.pack_into("<QQ",output,shoff+i*entsize+24,address,8)
    return bytes(output)

def main():
    a=argparse.ArgumentParser()
    a.add_argument("source",type=Path)
    a.add_argument("output",type=Path)
    args=a.parse_args()
    output=recover(args.source.read_bytes())
    with args.output.open("xb") as f:
        f.write(output)
        f.flush()
        os.fsync(f.fileno())
    args.output.chmod(0o700)
    print("Recovered original template:",len(output),hashlib.sha256(output).hexdigest())

if __name__=="__main__":
    main()
