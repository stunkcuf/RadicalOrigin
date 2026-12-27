"""Create ONLY an isolated copy of reach_art, returning the final seeded scatter plan
before MultiMesh upload. Native headless dummy rendering cannot reliably read back
uploaded transforms. This diagnostic never modifies normal Reach source."""
import argparse,hashlib
from pathlib import Path
p=argparse.ArgumentParser()
p.add_argument("isolated_game",type=Path)
a=p.parse_args()
source=a.isolated_game/"reach_art.gd"
raw=source.read_bytes()
expected="d8ef6c309c0c8d574878b8e2b2a5beb3bdb89e56973fb8a642774d1ae73bf428"
assert hashlib.sha256(raw).hexdigest()==expected,"wrong Reach pin"
t=raw.decode()
needle="\tcached_tree_plan=MacroTreeArt.plan(tree_requests,batch,func(p):return cover_height(p))"
assert t.count(needle)==1
t=t.replace(needle,needle+'\n\treturn {"batch":batch,"plan":cached_tree_plan}\n',1)
start=t.index("\n\tfor k in range(4):",t.index('return {"batch"'))
end=t.index("\nstatic func scatter",start)
t=t[:start]+t[end:]
(a.isolated_game/"reach_rib_trace.gd").write_text(t)
assert source.read_bytes()==raw
print("Isolated read-only trace generated.")
