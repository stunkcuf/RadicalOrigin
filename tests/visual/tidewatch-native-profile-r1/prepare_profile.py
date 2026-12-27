#!/usr/bin/env python3
"""Create disposable diagnostic copies, never edit actual source."""
import hashlib, pathlib,sys
p=pathlib.Path(sys.argv[1])
for fname,out in [('reach_art.gd','profile_reach.gd'),('reach_rib_trace.gd','profile_trace.gd')]:
 source=(p/fname).read_text()
 sha=hashlib.sha256(source.encode()).hexdigest()
 print(fname,sha)
 assert sha=={'reach_art.gd':'d8ef6c309c0c8d574878b8e2b2a5beb3bdb89e56973fb8a642774d1ae73bf428','reach_rib_trace.gd':'779bd6c6328dbd721969d44995901be8e2bfdc1283d4b51a00158c173c013690'}[fname]
 target='static func height_at(p:Vector3,modern:=true)->float:\n'
 assert source.count(target)==1
 revised=source.replace(target,'const ProfileDelta=preload("res://profile_delta.gd")\n\nstatic func height_at(p:Vector3,modern:=true)->float:\n\treturn base_height_at(p,modern)+ProfileDelta.sample(p)\n\nstatic func base_height_at(p:Vector3,modern:=true)->float:\n')
 (p/out).write_text(revised)
