"""Run after first Godot GLB import, before reimport. Keep full mip chains;
explicitly mark the five normal maps; preserve PNG bytes and compression.
Usage: python script EXACT_GAME_DIRECTORY
"""
import sys,re
from pathlib import Path
root=Path(sys.argv[1])/'assets/tidewatch_entrance_r3'
for key in ['limestone','stone','slate','wood','bronze']:
 for kind in ['albedo','normal','roughness']:
  f=root/('Tidewatch-Entrance-R3-Contact-UV_'+key+'-'+kind+'.png.import')
  assert f.exists(),f
  s=f.read_text()
  s,n=re.subn(r'^mipmaps/generate=.*$', 'mipmaps/generate=true',s,flags=re.M);assert n==1
  if kind=='normal':
   s,n=re.subn(r'^compress/normal_map=.*$', 'compress/normal_map=1',s,flags=re.M);assert n==1
  f.write_text(s)
print('15 embedded textures, complete mips requested, five explicit normals')
