"""Build the dedicated-only 3149 PCK; never replace the six client art packs."""
from pathlib import Path
import re, subprocess, sys
root=Path(sys.argv[1]).resolve()
target=Path(sys.argv[2]).resolve()
assert subprocess.check_output(["godot","--version"],text=True).startswith("4.8.")
presets=root/"export_presets.cfg"
original=presets.read_text()
a,b=original.split('name="Linux Desktop"',1)
scripts=sorted(str(p.relative_to(root)) for p in root.glob("*") if p.suffix in (".gd",".gdshader") and p.is_file())
resources=sorted(set(m for p in root.glob("*.gd") for m in re.findall(r'preload\("res://([^"]+\.glb)"',p.read_text())))
files=scripts+["main.tscn"]+resources
assert len(files)==200, "Source inventory changed; review dependencies"
b=b.replace('export_filter="all_resources"','export_filter="resources"\nexport_files=PackedStringArray('+', '.join('"res://'+p+'"' for p in files)+')',1)
try:
    presets.write_text(a+'name="Linux Desktop"'+b)
    subprocess.run(["godot","--headless","--path",str(root),"--export-pack","Linux Desktop",str(target)],check=True)
finally:
    presets.write_text(original)
