"""Godot exact asset import settings for Waystation R2. Run only in isolated integration source after editor import; then reimport."""
import sys
from pathlib import Path
p=Path(sys.argv[-1]);files=list(p.glob('Waystation-Frontage-R2-Kit_*.png.import'));assert len(files)==13
for f in files:
 s=f.read_text()
 for k,v in {'compress/mode':'0','mipmaps/generate':'true','mipmaps/limit':'-1','compress/normal_map':'1' if f.name.endswith('-normal.png.import') else '0','process/normal_map_invert_y':'false'}.items():
  import re
  s,n=re.subn('(?m)^'+re.escape(k)+'=.*$',k+'='+v,s)
  assert n==1,(f,k)
 f.write_text(s)
q=p/'Waystation-Frontage-R2-Kit.glb.import'
s=q.read_text()
for k in ['meshes/ensure_tangents','meshes/generate_lods','meshes/create_shadow_meshes']:
 assert k+'=true' in s
print('13 full mip imported original PBR maps; +Y normal; lossless import; Godot auto LOD enabled')
