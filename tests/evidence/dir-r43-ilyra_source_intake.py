"""R43 independent source intake (Blender 4.3+), no save or runtime import.

Use original rehearsal and proposed candidate in the SAME Blender coordinate system:
blender -b ORIGINAL.blend --disable-autoexec --python-exit-code 1 --python this.py -- CONTRACT.json CANDIDATE.blend REPORT.json
This verifies original indexed source, bounded positions, retained appearance inputs and
motion/action invariants. It does not certify normal-speed motion, contextual clearance
between all poses, self-intersections, player-visible quality, or native export/LOD.
"""
import bpy, sys, hashlib, json, struct, math
from pathlib import Path
from collections import defaultdict
from mathutils import Vector
import numpy as np
args=sys.argv[sys.argv.index('--')+1:]
contract_path,candidate_path,report_path=map(Path,args[:3])
negative_control=args[3:]==["--negative-control"]
assert len(args)==3 or negative_control
contract=json.loads(contract_path.read_text())
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def coords(mesh):return [tuple(v.co) for v in mesh.vertices]
def coord_hash(c):return hashlib.sha256(b''.join(struct.pack('<3f',*v) for v in c)).hexdigest()
def vdist(a,b):return math.sqrt(sum((x-y)**2 for x,y in zip(a,b)))
def signature(x):
    return hashlib.sha256(json.dumps(x,separators=(',',':'),sort_keys=True).encode()).hexdigest()
def val(v):
    if isinstance(v,(str,int,float,bool)) or v is None:return v
    return list(v)
def material(m):
    if not m:return None
    nodes=[];links=[]
    if m.use_nodes:
        for n in sorted(m.node_tree.nodes,key=lambda n:n.name):
            inputs=[(s.identifier,val(s.default_value)) for s in n.inputs if hasattr(s,'default_value')]
            nodes.append([n.name,n.bl_idname,inputs])
            if n.type=='TEX_IMAGE':raise ValueError('Unexpected texture on role mesh')
        links=sorted([l.from_node.name,l.from_socket.identifier,l.to_node.name,l.to_socket.identifier] for l in m.node_tree.links)
    return {'use_nodes':m.use_nodes,'diffuse':list(m.diffuse_color),'metallic':m.metallic,'roughness':m.roughness,'surface_render_method':m.surface_render_method,'nodes':nodes,'links':links}
def freeze_material_inputs(mat):
    """Only role-local roughness/metallic may change, including viewport equivalents."""
    m=json.loads(json.dumps(mat))
    for k in ['metallic','roughness']:m[k]=None
    for n in m['nodes']:
        if n[1]=='ShaderNodeBsdfPrincipled':
            for s in n[2]:
                if s[0] in ['Metallic','Roughness']:s[1]=None
    return m
def pbr_values(m):
    for n in m['nodes']:
        if n[1]=='ShaderNodeBsdfPrincipled':
            p=dict(n[2]);return float(p['Roughness']),float(p['Metallic'])
    raise ValueError('No original Principled material')
def action_sig(a):
    return signature({'frame_range':list(a.frame_range),'fcurves':[
        [f.data_path,f.array_index,f.extrapolation,[(list(k.co),list(k.handle_left),list(k.handle_right),k.handle_left_type,k.handle_right_type,k.interpolation,k.easing,k.amplitude,k.back,k.period) for k in f.keyframe_points],
         [(m.type,m.mute) for m in f.modifiers]] for f in a.fcurves]})
def anim(o):
    a=o.animation_data
    if not a:return None
    return {'action':a.action.name if a.action else None,'action_blend_type':a.action_blend_type,'action_extrapolation':a.action_extrapolation,'action_influence':a.action_influence,
            'tracks':[(t.name,t.mute,[(s.name,s.action.name if s.action else None,s.frame_start,s.frame_end,s.action_frame_start,s.action_frame_end,s.scale,s.repeat,s.blend_type,s.influence,s.extrapolation) for s in t.strips]) for t in a.nla_tracks],
            'drivers':[(d.data_path,d.array_index,d.driver.expression) for d in a.drivers]}
def transform(o):
    return {'parent':o.parent.name if o.parent else None,'parent_type':o.parent_type,'parent_bone':o.parent_bone,'matrix_parent_inverse':[list(r) for r in o.matrix_parent_inverse],
            'matrix_basis':[list(r) for r in o.matrix_basis],'rotation_mode':o.rotation_mode,'hide_render':o.hide_render,'hide_viewport':o.hide_viewport,'scale':list(o.scale),
            'constraints':[(c.type,c.name,c.mute,c.influence) for c in o.constraints],'modifiers':[(m.type,m.name,m.show_render,m.show_viewport) for m in o.modifiers],
            'vg':[(g.name,g.index) for g in o.vertex_groups],'anim':anim(o)}
def mesh_entries(o):
    m=o.data;m.calc_loop_triangles()
    frozen={'topology':[(tuple(p.vertices),p.material_index) for p in m.polygons],
            'edges':[tuple(e.vertices) for e in m.edges],'uv':[(uv.name,[tuple(x.uv) for x in uv.data]) for uv in m.uv_layers],
            'attr_schema':[(a.name,a.domain,a.data_type) for a in m.attributes if not a.name.startswith('.select')],
            'shapes':m.shape_keys is not None,'triangles':len(m.loop_triangles),'material_slots':len(o.material_slots)}
    norm=[tuple(n.vector) for n in m.corner_normals]
    return {'coord':coords(m),'topo_hash':signature(frozen),'triangles':len(m.loop_triangles),'normals':norm,'smooth':[p.use_smooth for p in m.polygons],
            'materials':[(s.material.name,material(s.material)) for s in o.material_slots],
            'data_name':m.name,'data_users':m.users,'material_users':[s.material.users for s in o.material_slots]}
def snapshot():
    s=bpy.context.scene
    s.frame_set(s.frame_start)
    roles={o.name:o for o in bpy.data.objects if o.name.startswith(('Steward Ilyra ', 'Artificer Renn ', 'Lost Wayfarer '))}
    # Existing scene characters and actual original Ilyra objects only; presentation cameras may differ.
    objs={k:transform(o) for k,o in roles.items()}
    meshes={k:mesh_entries(o) for k,o in roles.items() if o.type=='MESH'}
    actions={a.name:action_sig(a) for a in bpy.data.actions if a.name.startswith(('Steward Ilyra ','Artificer Renn ','Lost Wayfarer ','R39 Source rehearsal only | '))}
    return {'objects':objs,'meshes':meshes,'actions':actions,'frame_range':[s.frame_start,s.frame_end],'fps':[s.render.fps,s.render.fps_base],
            'all_geometry_names':sorted(o.name for o in bpy.data.objects if o.type in ['MESH','EMPTY','ARMATURE'])}
def bounds_samples(names):
    s=bpy.context.scene
    samples={}
    obs=[bpy.data.objects[n] for n in names]
    arrays=[]
    for o in obs:
        a=np.empty(len(o.data.vertices)*3,dtype=np.float32);o.data.vertices.foreach_get('co',a);arrays.append(a.reshape(-1,3).astype(np.float64))
    for f in range(s.frame_start,s.frame_end+1):
        for sub in ([0.0,0.5] if f<s.frame_end else [0.0]):
            s.frame_set(f,subframe=sub)
            # Matrix trajectories and bounds of exact existing source objects, not a GPU render.
            matrices=[np.array(o.matrix_world,dtype=np.float64) for o in obs]
            pts=[v@m[:3,:3].T+m[:3,3] for v,m in zip(arrays,matrices)]
            lo=np.min([a.min(axis=0) for a in pts],axis=0);hi=np.max([a.max(axis=0) for a in pts],axis=0)
            samples[str(f+sub)]={'bounds':lo.tolist()+hi.tolist(),
                                 'matrix':[list(row) for o in obs for row in o.matrix_world]}
    return samples
base_path=Path(bpy.data.filepath)
base=snapshot()
body_names=[v['blender_object'] for k,v in contract['visible_meshes'].items()]
for k,c in contract['visible_meshes'].items():
    assert coord_hash(base['meshes'][c['blender_object']]['coord'])==c['vertex_coordinate_sha256_f32le'],k
base_samples={} if negative_control else bounds_samples(body_names)
base_sha=sha(base_path)
bpy.ops.wm.open_mainfile(filepath=str(candidate_path.resolve()),use_scripts=False)
if negative_control:
    # Run ONLY on the exact same original bytes, mutate IN MEMORY (never save).
    assert sha(candidate_path)==base_sha
    fixed=next((v['blender_object'],i) for k,v in contract['visible_meshes'].items() if k=='Rig/Head' for i,mm in enumerate(v['cap_mm']) if mm==0)
    bpy.data.objects[fixed[0]].data.vertices[fixed[1]].co.x+=0.005
    weapon=next(v['blender_object'] for k,v in contract['visible_meshes'].items() if 'ClassWeapon' in k)
    bpy.data.objects[weapon].data.vertices[0].co.y+=0.005
candidate=snapshot()
errors=[];rows={}
def check(cond,label):
    if not cond:errors.append(label)
check(base['objects']==candidate['objects'],'role object identities/rest transforms/animation bindings differ')
check(base['actions']==candidate['actions'],'original role action curves or names differ')
check(base['frame_range']==candidate['frame_range'] and base['fps']==candidate['fps'],'source playback timeline changed')
check(set(base['meshes'])==set(candidate['meshes']),'role mesh set changed')
check(base['all_geometry_names']==candidate['all_geometry_names'],'new/deleted scene mesh, empty or armature')
# Baseline other-role and original shared material IDs remain immutable, even if candidate only copies Ilyra slots.
editable={v['blender_object']:v for k,v in contract['visible_meshes'].items() if 'ClassWeapon' not in k}
local_copies={}
for name,b in base['meshes'].items():
    if name not in candidate['meshes']:continue
    c=candidate['meshes'][name]
    check(b['topo_hash']==c['topo_hash'],name+' topology/UV/slot/attribute layout changed')
    if name not in editable:
        check(all(b[k]==c[k] for k in ['coord','normals','smooth','materials']),name+' protected mesh/appearance changed')
        continue
    cap=editable[name]['cap_mm']
    if len(b['coord'])!=len(c['coord']):errors.append(name+' vertex count changed');continue
    delta=[vdist(x,y)*1000 for x,y in zip(b['coord'],c['coord'])]
    check(all(math.isfinite(d) and d<=mm+0.002 for d,mm in zip(delta,cap)),name+' vertex exceeds indexed cap')
    check(all(d==0 for d,mm in zip(delta,cap) if mm==0),name+' fixed source vertex moved')
    groups=defaultdict(list)
    for i,v in enumerate(b['coord']):groups[tuple(round(x,6) for x in v)].append(i)
    def disp(i):return tuple(a-b for a,b in zip(c['coord'][i],b['coord'][i]))
    check(all(vdist(disp(ids[0]),disp(i))<=2e-6 for ids in groups.values() for i in ids),name+' coincident vertex seam split')
    check(all(all(math.isfinite(x) for x in n) and abs(math.sqrt(sum(x*x for x in n))-1)<.005 for n in c['normals']),name+' invalid normals')
    # Check new nonzero triangle area and no gross inversion in local face orientation.
    obj=bpy.data.objects[name]
    tris=[tuple(t.vertices) for t in obj.data.loop_triangles]
    for tri in tris:
        v=[Vector(b['coord'][i]) for i in tri];w=[Vector(c['coord'][i]) for i in tri]
        n=(v[1]-v[0]).cross(v[2]-v[0]);m=(w[1]-w[0]).cross(w[2]-w[0])
        if n.length>1e-9 and (m.length<1e-9 or n.dot(m)<=0):
            errors.append(name+' new degenerate/inverted original triangle');break
    changes=[]
    for (bn,bm),(cn,cm) in zip(b['materials'],c['materials']):
        check(freeze_material_inputs(bm)==freeze_material_inputs(cm),name+' protected material/shader/identity changed '+bn)
        br,bm0=pbr_values(bm);cr,cm0=pbr_values(cm)
        check(0<=cr<=1 and 0<=cm0<=1 and abs(cr-br)<=.150001 and abs(cm0-bm0)<=.100001,name+' PBR bounds exceeded '+bn)
        check(abs(cm['roughness']-bm['roughness'])<=.150001 and abs(cm['metallic']-bm['metallic'])<=.100001,name+' viewport PBR bounds exceeded '+bn)
        if bn!=cn:local_copies.setdefault(bn,set()).add(cn)
        if bm!=cm:changes.append({'original':bn,'candidate':cn,'roughness':[br,cr],'metallic':[bm0,cm0]})
    rows[name]={'moved_vertices':sum(d>0 for d in delta),'max_displacement_mm':max(delta),'changed_material_slots':changes,'changed_corner_normals':sum(a!=z for a,z in zip(b['normals'],c['normals']))}
check(sum(len(s) for s in local_copies.values())<=7,'more than seven role-local material copies')
# Same material slot must not be assigned differently to another role or protected prop.
protected_names={n for name,b in base['meshes'].items() if name not in editable for n,_ in b['materials']}
for orig,cs in local_copies.items():
    check(not (cs & protected_names),'local material name collides with protected role material')
bounds={}
if not negative_control and all(n in bpy.data.objects for n in body_names) and base['frame_range']==candidate['frame_range']:
    candidate_samples=bounds_samples(body_names)
    max_out=[0.0]*6
    for f,a in base_samples.items():
        z=candidate_samples[f]
        if a['matrix']!=z['matrix']:errors.append('animated role/prop world matrices differ at '+f);break
        for i in range(6):max_out[i]=max(max_out[i],(a['bounds'][i]-z['bounds'][i]) if i<3 else (z['bounds'][i]-a['bounds'][i]))
    for i,d in enumerate(max_out):
        check(d<=(.010002 if i%3==2 else .060002),'original full-motion source extent exceeded axis '+str(i))
    bounds={'sample_count':len(base_samples),'max_outward_m_xyz_min_xyz_max':max_out}
report={'negative_control_in_memory_only':negative_control,'status':'SOURCE INTAKE CHECKS PASS — NOT VISUAL OR RUNTIME ACCEPTANCE' if not errors else 'HOLD — SOURCE CHECKS FAILED','original_sha256':base_sha,'candidate_sha256':sha(candidate_path),'contract_sha256':sha(contract_path),'errors':errors,'meshes':rows,'bounds':bounds,'limits':'No self-intersection, actual scene clearance, native import, GPU, Windows/WAN or video acceptance implied.'}
report_path.resolve().write_text(json.dumps(report,indent=2)+'\n')
print(report['status'],len(errors),'issues',flush=True)
if negative_control:
    assert any('fixed source vertex moved' in e for e in errors) and any('protected mesh/appearance changed' in e for e in errors),'negative controls not detected'
    print('EXPECTED HOLD: both deliberate negative controls rejected; original source bytes untouched.')
elif errors:
    print('\n'.join(errors[:30]),flush=True)
    raise RuntimeError('Source intake HOLD')
