#!/usr/bin/env python3
"""Extract and pin the official native export's embedded Linux PCK tail.

This never touches production or overwrites an existing output. The Godot
export must already have been made using the recovered local template.
"""
import argparse
import hashlib
import json
from pathlib import Path
import struct
from recover_linux_template import recover

def sha(data): return hashlib.sha256(data).hexdigest()

def prepare(original, candidate, channel):
    template=recover(original)
    start=len(template)
    tail=candidate[start:]
    if not (16<len(tail)<=32000000 and tail[:4]==tail[-4:]==b"GDPC" and
            struct.unpack_from("<Q",tail,len(tail)-12)[0]==len(tail)-12):
        raise ValueError("Invalid official native export")
    # The original pinned template fixes both offsets. Reproduce the Linux
    # export and compare all bytes; reject a different compiler or engine.
    expected=bytearray(original[:start]+tail)
    struct.pack_into("<Q",expected,75826792,len(tail))
    if bytes(expected)!=candidate:
        raise ValueError("Native candidate differs from pinned engine and exporter layout")
    return tail,dict(build=channel["build"],bytes=len(tail),sha256=sha(tail),
                     executableSha256=sha(candidate),chunkBytes=720000)

def main():
    parser=argparse.ArgumentParser()
    parser.add_argument("original",type=Path)
    parser.add_argument("export",type=Path)
    parser.add_argument("output",type=Path)
    args=parser.parse_args()
    channel=json.loads((Path(__file__).resolve().parents[1]/"updates/windows/channel.json").read_text())
    tail,descriptor=prepare(args.original.read_bytes(),args.export.read_bytes(),channel)
    args.output.mkdir(mode=0o700)
    (args.output/"authority-tail.pck").write_bytes(tail)
    (args.output/"native.json").write_text(json.dumps(descriptor,indent=2)+"\n")
    print(json.dumps(descriptor))
if __name__=="__main__": main()
