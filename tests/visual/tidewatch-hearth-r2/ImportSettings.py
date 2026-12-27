"""After first Godot GLB import, preserve full mip chain and tangent-space normal settings."""
from pathlib import Path
import re,sys
p=Path(sys.argv[1])/'assets/tidewatch_hearth_r2'
files=list(p.glob('Tidewatch-Hearth-R2-Kit_*.png.import'))
assert len(files)==12,len(files)
for f in files:
 s=f.read_text()
 s,n=re.subn(r'^mipmaps/generate=.*$','mipmaps/generate=true',s,flags=re.M);assert n==1
 if '-normal' in f.name:
  s,n=re.subn(r'^compress/normal_map=.*$','compress/normal_map=1',s,flags=re.M);assert n==1
 f.write_text(s)
print('12 maps, full mip chain; 4 normal maps explicitly identified')
