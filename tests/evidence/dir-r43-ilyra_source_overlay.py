"""R43 read-only source-region/cap intersection. Run Blender on the exact study rehearsal.
The cap is indexed in original editable source order, never inferred from proximity.
No model export, edits, runtime import, or visual acceptance.
"""
import bpy, hashlib, array, json, sys
from pathlib import Path
from collections import defaultdict
from mathutils import Vector
import struct
args=sys.argv[sys.argv.index('--')+1:]
contract_file, plan_file, inventory_file, output=map(Path,args)
def sha(p): return hashlib.sha256(p.read_bytes()).hexdigest()
def jsha(value): return hashlib.sha256(json.dumps(value,separators=(',',':')).encode()).hexdigest()
contract=json.loads(contract_file.read_text())
plan=json.loads(plan_file.read_text())
inventory=json.loads(inventory_file.read_text())
def geo_hash(o):
    h=hashlib.sha256()
    for v in o.data.vertices: h.update(struct.pack('<3f',*v.co))
    for tri in o.data.polygons: h.update(struct.pack('<'+'i'*len(tri.vertices),*tri.vertices))
    for uvl in o.data.uv_layers:
        for uv in uvl.data: h.update(struct.pack('<2f',*uv.uv))
    return h.hexdigest()
def coord_hash(o):
    return hashlib.sha256(b''.join(struct.pack('<3f',*v.co) for v in o.data.vertices)).hexdigest()
def stats(caps):
    return dict(vertices=len(caps),fixed=sum(x==0 for x in caps),positive=sum(x>0 for x in caps),
                at_least_10mm=sum(x>=10 for x in caps),at_least_25mm=sum(x>=25 for x in caps),max_mm=max(caps))
# Every mesh independently matched to contract — includes frozen Censer.
meshes={}
for key,c in contract['visible_meshes'].items():
    o=bpy.data.objects[c['blender_object']]; m=o.data; m.calc_loop_triangles()
    assert len(m.vertices)==c['vertices']==len(c['cap_mm'])
    assert len(m.loop_triangles)==c['triangles']
    assert coord_hash(o)==c['vertex_coordinate_sha256_f32le'],key
    meshes[o.name]=(key,c,o)
out=[]
for r in plan['regions']:
    key,c,o=meshes[r['mesh']]; m=o.data; inv=inventory['mesh_regions'][o.name]
    assert geo_hash(o)==r['source_geo_hash']==inv['hash'],o.name
    slot=r['slot']; assert m.materials[slot].name==r['material']
    # Reconstruct islands exactly from the source polygon connectivity, not the inventory's vertex claims.
    pp=[p for p in m.polygons if p.material_index==slot]; graph=defaultdict(set); reverse=defaultdict(set)
    for p in pp:
        for i in p.vertices:reverse[tuple(round(float(k),5) for k in m.vertices[i].co)].add(p.index)
    for group in reverse.values():
        for i in group: graph[i].update(group-{i})
    seen=set(); islands=[]
    for p in pp:
        if p.index in seen:continue
        todo=[p.index]; ids=set()
        while todo:
            i=todo.pop()
            if i in ids:continue
            ids.add(i);todo.extend(graph[i]-ids)
        seen.update(ids)
        vv=sorted({v for i in ids for v in m.polygons[i].vertices})
        islands.append((round(sum(m.polygons[i].area for i in ids),6),sorted(ids),vv))
    islands.sort(key=lambda a:-a[0])
    _,polygons,vertices=islands[r['island_area_order']]
    recorded=inv['materials'][slot]['islands'][r['island_area_order']]
    assert polygons==recorded['polygons'] and vertices==recorded['vertices']
    assert jsha(polygons)==r['polygon_indices_sha256']
    assert len(polygons)==r['polygon_count'] and len(vertices)==r['vertex_count']
    # Also retain exact authorized vertex indexes for source candidate review.
    caps=[c['cap_mm'][v] for v in vertices]
    out.append({'mesh':key,'material':r['material'],'slot':slot,'island':r['island_area_order'],
                'source_geo_sha256':geo_hash(o),'polygon_indices_sha256':jsha(polygons),
                'vertex_indices_sha256':jsha(vertices),'counts':stats(caps),'positive_vertex_indices':[v for v in vertices if c['cap_mm'][v]>0]})
report={'scope':'Independent source geometry/cap overlap of exact original selected Art islands; not appearance acceptance, pose interpolation, runtime or gameplay.',
        'decision':contract['decision'],'source_sha256':sha(Path(bpy.data.filepath)),
        'contract_sha256':sha(contract_file),'plan_sha256':sha(plan_file),'inventory_sha256':sha(inventory_file),
        'meshes':{k:stats(c['cap_mm']) for k,c,o in meshes.values()}, 'selected_regions':out}
output.write_text(json.dumps(report,indent=2)+'\n')
print('Source overlap verified:',len(out),'exact islands; result',output)
