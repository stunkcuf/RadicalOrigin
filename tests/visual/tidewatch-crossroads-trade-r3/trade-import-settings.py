"""Run after initial import on isolated game path, then reimport. Explicit near/far
art preserves closed cloth seams; do not let automatic mesh decimation tear them."""
from pathlib import Path
import sys
p=Path(sys.argv[1])/'assets/tidewatch_trade_frontage_r3/Tidewatch-Trade-Frontage-R3-Kit.glb.import'
s=p.read_text()
assert 'meshes/generate_lods=true' in s or 'meshes/generate_lods=false' in s
p.write_text(s.replace('meshes/generate_lods=true','meshes/generate_lods=false'))
