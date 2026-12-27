"""Generate exact source-only instrumentation for headless renderer (dummy MultiMesh readback is not valid)."""
from pathlib import Path
import sys
base=Path(sys.argv[1]);cand=Path(sys.argv[2]);out=Path(sys.argv[3])
for p,name in [(base,'macro_tree_baseline_probe.gd'),(cand,'macro_tree_candidate_probe.gd')]:
 s=p.read_text()
 s=s.replace('static var cached_scatter:Array[MultiMesh]=[]','static var cached_scatter:Array[MultiMesh]=[]\nstatic var exact_rows:Array=[[],[],[],[]]')
 a='mm.set_instance_transform(j,Transform3D(b,entry[0]))' if p==base else 'mm.set_instance_transform(dst,Transform3D(b,entry[0]))'
 assert s.count(a)==1
 s=s.replace(a,'exact_rows[k].append([Transform3D(b,entry[0]),entry[2]])\n\t\t\t'+a)
 (out/name).write_text(s)
# Missing-kit behavior probe: isolated script only; no runtime assets renamed.
h=(cand.parent/'tidewatch_macro_tree_art.gd').read_text().replace('const DIR = "res://tidewatch_macro_trees_r2/"','const DIR = "res://nonexistent_macro_tree_qa_only/"')
(out/'macro_tree_missing_helper.gd').write_text(h)
s=(out/'macro_tree_candidate_probe.gd').read_text().replace('res://tidewatch_macro_tree_art.gd','res://tests/macro_tree_missing_helper.gd')
(out/'macro_tree_missing_probe.gd').write_text(s)
