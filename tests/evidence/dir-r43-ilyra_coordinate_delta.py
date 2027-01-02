import bpy,sys,json,math
from pathlib import Path
p=Path(sys.argv[sys.argv.index('--')+1]);dest=Path(sys.argv[sys.argv.index('--')+2])
name='Steward Ilyra / Rig/Head mesh'
a=[tuple(v.co) for v in bpy.data.objects[name].data.vertices]
bpy.ops.wm.open_mainfile(filepath=str(p.resolve()),use_scripts=False)
z=[tuple(v.co) for v in bpy.data.objects[name].data.vertices]
changed=[{'index':i,'delta_mm':1000*math.dist(x,y)} for i,(x,y) in enumerate(zip(a,z)) if x!=y]
dest.write_text(json.dumps({'literal_different_coordinates':changed,'above_1_micrometer':sum(x['delta_mm']>.001 for x in changed),'maximum_mm':max(x['delta_mm'] for x in changed)},indent=2)+'\n')
print(changed)
