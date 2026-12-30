"""Build a fail-closed authoring contract from native stock inventory and existing actual
fixed-step camera trace. Not a visual renderer or a prospective game mount."""
from pathlib import Path
import hashlib,json,math,collections,sys
import numpy as np
ROOT=Path(__file__).resolve().parent.parent
HERE=Path(__file__).resolve().parent
def read(path):
    return json.loads(path.read_bytes())
def sha(p):
    return hashlib.sha256(p.read_bytes()).hexdigest()
inventory=HERE/'out/inventory.json'
track=ROOT/'recovery70/isolated-expanded-final/report.json'
scatter=ROOT/'recovery68/out/scatter.json'
r=read(inventory); t=read(track); s=read(scatter)
assert len(r['architecture'])==11 and r['terrain']['shader']=='res://uplands.gdshader'
assert t['fails']==[] and max(p[1] for p in t['camera']['open_full'])==2860 and len(t['tx'])==16
assert [x['count'] for x in s['counts']]==[907,2718,35,13850]
assert t['camera']['full_schema'][3:6]==['hero','eye','focus']
native={}
for x,y,z,*data in r['terrain']['lattice']:
    k=(int(round(x)),int(round(z)))
    assert k not in native and abs(x-k[0])+abs(z-k[1])<1e-4
    native[k]=[y,*data]
assert len(native)==141*65
# (sample, authority tick, mode, actual hero, eye, focus)
poses=[(v[0],v[1],v[2],v[3],v[4],v[5]) for v in t['camera']['full']]
poses += [(v[0],v[1],'open',v[2],v[3],v[4]) for v in t['camera']['open_full']]
poses.sort(key=lambda p:p[0])
assert len(poses)==2461
walk=[p for p in poses if p[2] in ('walk','open')]
road=[p for p in walk if 197<=p[1]<=895 and 20<=p[3][0]<=168]
assert len(road)>100
# Exact route projected to XZ. Use only consecutive actual samples. Exclude
# discontinuities across cold resume / fixture contact reposition; never join a
# teleport with the terrain editing ribbon.
def chain(pp):
    seg=[]
    for a,b in zip(pp,pp[1:]):
        p,q=np.array(a[3])[[0,2]],np.array(b[3])[[0,2]]
        if 0<=b[1]-a[1]<=8 and np.linalg.norm(p-q)<=3.5:
            seg.append((p,q))
    return np.asarray(seg)
walksegs=chain(walk)
roadsegs=chain(road)
def dist_to(xy,ss):
    a=ss[:,0]; d=ss[:,1]-a
    ratio=np.clip(np.sum((xy-a)*d,axis=1)/np.maximum(np.sum(d*d,axis=1),1e-12),0,1)
    return float(np.min(np.linalg.norm(xy-(a+ratio[:,None]*d),axis=1)))
def signed_rect(x,z,bb):
    # positive inside, negative outside; rectangular falloff is intentional
    return min(x-bb[0],bb[2]-x,z-bb[1],bb[3]-z)
# The survey spans the actual starter settlement and all original first-story
# contacts, including the south memory beacon and return to Waystation.
arrival=(-30,-28,38,42)
town=(128,-28,240,88)
# art area is UNION, not 3 independent stamp windows; overlap transitions
# guaranteed at x 20..38 & x128..168. Outside mask is exactly zero.
def scope(x,z):
    rd=dist_to(np.array([x,z]),roadsegs)
    weights=[signed_rect(x,z,arrival),26-rd,signed_rect(x,z,town)]
    return max(weights),int(np.argmax(weights))+1
# Exact world/source anchors. Reserve all four original ore nodes, including
# the one not used by the accepted three-node journey; all four combat leashes.
anchors=[
('Steward Ilyra',-8,11,3.0,4.7),('Renn forge',8,11,2.8,5.0),
('Lumenstone 0',-7,2,1.0,4.0),('Lumenstone 1',7,2,1.0,4.0),('Lumenstone 2',-5,-6,1.0,4.0),('Lumenstone 3',5,-6,1.0,4.0),
('Lost Wayfarer',184,58,3.15,6.0),('Tidekeeper Orin',169,39,3.05,6.0),('Salvager Mara',208,14,3.05,6.0),('Memory beacon',166,-17,3.05,6.0),
('Shade 1',156,28,3.15,16.0),('Shade 2',188,2,3.15,16.0),('Shade 3',220,28,3.15,16.0),('Shade 4',156,0,3.15,16.0),
('Tidewatch tower',176.5,55,10.,9.0),('Tidewatch rest',188,67,3.0,6.0)]
# Native ground vertex lattice with OPEN surface role for material detail, never
# collision or nav. Wet terrain, outside scope and all terrain vertices stay
# intact. Keep existing road tint/contrast; dynamic markers and resource items
# are never included in any permitted family.
# 0 unchanged, A arrival, R road/field transition, T town, P actual route or
# authoritative painted trail, F protected contact/field context. H reserved
# water/outside. Material mask is 8m feather at outside boundary.
grid=[]
for z in range(-32,97,2):
    codes=[]; weight=[]
    for x in range(-32,249,2):
        y,cr,cg,cb,ca,trail,protected,normal=native[(x,z)]
        margin,zone=scope(x,z)
        if margin<=0 or y<=-.235:
            codes.append('0');weight.append('0');continue
        # Protect exact scene geometry rather than forbid intentional soil tone.
        d=dist_to(np.array([x,z]),walksegs)
        p=any(math.hypot(x-a,z-b)<=rad for _,a,b,_,rad in anchors)
        label='P' if d<=4.5 or trail<=r['trail_width']+1.5 else 'F' if p or (x>=136 and z<=40) else 'ART'[zone-1]
        codes.append(label)
        weight.append(str(min(9,max(1,int(math.ceil(margin/8.*9))))))
    grid.append([''.join(codes),''.join(weight)])
cnt=collections.Counter(''.join(a for a,b in grid))
assert cnt['A'] and cnt['R'] and cnt['T'] and cnt['P'] and cnt['F']
# Verify 4-neighbor connectivity of permitted terrain mask. Tiny isolated
# dry islands are excluded rather than claimed to be one connected envelope.
active={(x,z) for z,row in enumerate(grid) for x,c in enumerate(row[0]) if c!='0'}
seed=(int((0+32)/2),int((12+32)/2)); assert seed in active
stack=[seed]; seen={seed}
while stack:
    x,z=stack.pop()
    for q in [(x+1,z),(x-1,z),(x,z+1),(x,z-1)]:
        if q in active and q not in seen:seen.add(q);stack.append(q)
islands=active-seen
for x,z in islands:
    codes,weight=grid[z];grid[z]=[codes[:x]+'0'+codes[x+1:],weight[:x]+'0'+weight[x+1:]]
cnt=collections.Counter(''.join(a for a,b in grid))
# Candidate foliage slots, exact previous native setter transforms. Never move
# donors, enlarge AABB, modify a protected group, or create new placement.
batches=s['batches']
def partbox(batch,idx):
    row=batches[batch][idx]
    tf=np.asarray(row['transform'])
    lo,hi=np.asarray(s['counts'][batch]['bounds'])
    corners=np.array([[x,y,z] for x in [lo[0],hi[0]] for y in [lo[1],hi[1]] for z in [lo[2],hi[2]]])
    p=corners@tf[:3]+tf[3]
    return np.min(p,axis=0),np.max(p,axis=0)
# exact joints of each tree reconstructed (original source formulas; all 3
# canopies must match <=2mm). This is binding not a donor candidate selection.
canopy=np.asarray([x['transform'][3] for x in batches[1]])
def whole_tree(i):
    tf=np.array(batches[0][i]['transform'])
    h=np.linalg.norm(tf[1])
    big=abs(np.linalg.norm(tf[0])/h-.43/5.8)<1e-5
    scale=h/(5.8 if big else 4.6)
    root=tf[3]-np.array([0,2.6 if big else 2.,0])*scale
    ids=[]; gaps=[]
    for j in range(3):
        target=root+np.array([math.cos(j*2),4.4+j*(1.22 if big else .72),math.sin(j*2)])*scale
        d=np.linalg.norm(canopy-target,axis=1); k=int(d.argmin())
        ids.append(k);gaps.append(float(d[k]))
    return root,ids,max(gaps)<.002 and len(set(ids))==3
# Protected ray segment stack: actual eyes/focus and body height references;
# actual near-plane corners are conservatively covered by dilated boxes. Add
# explicit static semantic points within ordinary distances, NOT visibility
# proof. Site & Shade radius disks additionally reserve dynamic target motion.
starts=[];ends=[]
for _,_,_,hero,eye,focus in poses:
    hero=np.array(hero);eye=np.array(eye);focus=np.array(focus)
    for h in [.15,1.05,1.8]:
        starts.append(eye);ends.append(hero+[0,h,0])
    starts.append(eye);ends.append(focus)
    for name,x,z,h,rad in anchors:
        dist=np.hypot(hero[0]-x,hero[2]-z)
        if dist<= (100 if 'tower' in name else 40):
            for ht in [.25,h*.5,h]:
                starts.append(eye);ends.append(np.array([x,ht,z]))
starts=np.array(starts);ends=np.array(ends)
# conservative segment-vs-AABB (including near corners and tiny floating errors)
def hits(lo,hi):
    lo=np.asarray(lo)-.30;hi=np.asarray(hi)+.30
    ray=ends-starts
    parallel=np.abs(ray)<1e-9
    outside=parallel&((starts<lo)|(starts>hi))
    safe=np.where(parallel,1.,ray)
    a=(lo-starts)/safe;b=(hi-starts)/safe
    mn=np.where(parallel,-np.inf,np.minimum(a,b))
    mx=np.where(parallel,np.inf,np.maximum(a,b))
    return int(np.count_nonzero((~np.any(outside,axis=1))&(np.max(mn,axis=1)<=np.min(mx,axis=1))&(np.max(mn,axis=1)<=1)&(np.min(mx,axis=1)>=0)))
# Candidate groups are broader *in-place composition*, not permission to
# change anything below/beyond original local part AABB. Source protected
# exclusions at every part's 2m lattice sample; route/anchor ray clearance
# alone never approves changed geometry. No candidate within the field/town
# reserve because players need normal camera/target visibility through it.
reserved={223,548,824,114,249,880,882,5,11,69,93,95}
stats=collections.Counter()
foliage=[]
for i in range(len(batches[0])):
    root,ids,valid=whole_tree(i)
    if scope(root[0],root[2])[0]<=0:continue
    stats['in_scope']+=1
    if not valid:stats['unmatched_original_crown']+=1;continue
    parts=[(0,i)]+[(1,j) for j in ids]
    boxes=[partbox(k,j) for k,j in parts]
    lo=np.min([a for a,b in boxes],axis=0); hi=np.max([b for a,b in boxes],axis=0)
    if i in reserved:stats['reserved_stock']+=1;continue
    if root[0]>=128:stats['town_field']+=1;continue
    if any(scope(xx,zz)[0]<=0 for xx in [lo[0],hi[0]] for zz in [lo[2],hi[2]]):stats['edge']+=1;continue
    if dist_to(root[[0,2]],walksegs)<12+max(hi[0]-lo[0],hi[2]-lo[2])/2:stats['route']+=1;continue
    if any(np.hypot(root[0]-x,root[2]-z)<rad+max(hi[0]-lo[0],hi[2]-lo[2])/2 for _,x,z,_,rad in anchors):stats['anchor']+=1;continue
    # Ground-cover filter is intentionally stronger than foliage's own source
    # exclusion. Exact 2m native lattice sampled + no geometry protrusion;
    # actual full continuous geometry and path clearance needed for handoff.
    forbidden=False
    for xx in range(math.floor(lo[0]/2)*2,math.ceil(hi[0]/2)*2+1,2):
        for zz in range(math.floor(lo[2]/2)*2,math.ceil(hi[2]/2)*2+1,2):
            cell=native.get((xx,zz))
            if cell is None or cell[-2] or cell[-3]<=6.5:forbidden=True
    if forbidden:stats['native_exclusion']+=1;continue
    if hits(lo,hi):stats['ray_union']+=1;continue
    stats['candidate']+=1
    foliage.append({'trunk':i,'canopies':ids,'root':root.tolist(),'world_aabb':[lo.tolist(),hi.tolist()],'parts':[{'batch':k,'slot':j,'transform':batches[k][j]['transform'],'bounds':[a.tolist(),b.tolist()],'triangles':72} for (k,j),(a,b) in zip(parts,boxes)]})
assert len(foliage)==stats['candidate']
# exact original architecture all variants and anchors, retaining original UV,
# per-material opacity/emission and mesh bounds. Art may author material-only
# replacement for opaque nonemissive wall/foundation/slate/wood/bronze/iron;
# marks/honey glass/cloth/sacks/canvas/recess unchanged, no silhouette change.
allowed={'Salt limestone','Quarried foundation','Teal slate','Weathered driftwood','Patinated bronze','Blackened iron'}
arch=[]
for a in r['architecture']:
    row={'asset':a['asset'],'anchor':a['anchor'],'near':[],'far':[]}
    for mode in ('near','far'):
        for m in a[mode]:
            info={k:m[k] for k in ('name','path','transform','bounds','surfaces','triangles','visibility_end','shadow')}
            info['materials']=[{'name':p['material'],'path':p['material_path'],'uv_count':p['uv_count'],'opaque':p.get('opaque',False),'emission':p.get('emission',False),'albedo_texture':p.get('albedo_texture',''),'albedo_size':p.get('albedo_size',[0,0]),'normal_texture':p.get('normal_texture',''),'normal_size':p.get('normal_size',[0,0]),'roughness_texture':p.get('roughness_texture',''),'roughness_size':p.get('roughness_size',[0,0]),'metal_texture':p.get('metal_texture',''),'metal_size':p.get('metal_size',[0,0]),'stock_rgba':p.get('rgba',[]),'stock_roughness':p.get('roughness',None),'stock_metallic':p.get('metallic',None),'stock_cull_mode':p.get('cull_mode',None),'stock_texture_filter':p.get('texture_filter',None),'edit':p['material'] in allowed and p.get('opaque',False) and not p.get('emission',False)} for p in m['materials']]
            row[mode].append(info)
    arch.append(row)
near=sum(m['triangles'] for a in arch for m in a['near']);far=sum(m['triangles'] for a in arch for m in a['far'])
sn=sum(m['surfaces'] for a in arch for m in a['near']);sf=sum(m['surfaces'] for a in arch for m in a['far'])
assert (near,far,sn,sf)==(183518,60710,131,131)
out={
'status':'READY_FOR_ART_SOURCE_AUTHORING_ONLY; no asset runtime integration or owner/native visual acceptance',
'parent':'8e12957bfdc4cdcb9ba41c231928732b66b9f490','frozen_build':3257,'runtime_source_sha256':sha(ROOT/'recovery70/source-wip/trial_runtime.gd'),
'inputs':{'native_inventory_sha256':sha(inventory),'r12_actual_camera_report_sha256':sha(track),'r12_native_scatter_sha256':sha(scatter)},
'geometry':{'terrain':{k:v for k,v in r['terrain'].items() if k!='lattice'},'terrain_native_vertex_step_m':2,'native_lattice_count':len(native),'mask_origin_xz':[-32,-32],'mask_grid_width':141,'mask_grid_height':65,'mask_rows_z_increasing':grid,'active_counts':dict(cnt),'disconnected_dry_vertices_excluded':len(islands),'arrival_rect':arrival,'town_field_rect':town,'road_radius_m':26,'road_trace_segs':[l.tolist() for l in roadsegs],'edge_feather_m':8,'water_ground_y_max_unchanged':-.235,'stock_trail_width_m':r['trail_width'],'tidewatch_authority_boxes_xz':r['tidewatch_boxes']},
'protected':{'anchors':[{'name':q,'xz':[x,z],'sight_height_m':h,'min_no_new_geometry_radius_m':rad} for q,x,z,h,rad in anchors],'actual_route_segments':len(walksegs),'actual_camera_poses':len(poses),'tested_static_segment_count':len(starts),'disallow_changed_geometry_all_town_field':True,'camera_ray_aabb_padding_m':.30},
'architecture':{'allow_opaque_non_emissive_material_names':sorted(allowed),'near_triangles':near,'far_triangles':far,'near_surfaces':sn,'far_surfaces':sf,'near_switch_m':64,'far_switch_m':70,'draw_m':242,'load_m':286,'unload_m':330,'anchors':arch},
'foliage':{'disposition':'HOLD all geometry: the four conservative screened boxes are insufficient for a connected composition; preserve as diagnostic only, do not assign these as another four-tree microvariant. No root relocation, added geometry or altered stock leaf shrink. Material-only palette scope is in authoring-masks.json.','candidates':foliage,'screened':dict(stats),'unchanged_reserved_trunks':sorted(reserved)},
'budget':{'terrain_existing_surfaces':1,'terrain_existing_triangles':230400,'terrain_vertex_index_and_normal_changes':0,'architecture_new_surfaces':0,'foliage_added_instances':0,'foliage_added_surfaces':0,'foliage_triangles_per_existing_slot_max':72,'new_colliders':0,'new_authoritative_objects':0,'terrain_texture_authoring_limit':'one 2048x1024 opaque albedo/roughness packed atlas, one 2048x1024 normal atlas, mipmapped BC7/BC5 <=5.34 MiB with full mips total (GPU compressed estimate); two 141x65 linear RGBA data masks <=73320 bytes uncompressed total, nearest protected mask, linear family mask, no mip bleed; actual native measured sampler/frame/memory gate before integration; do not increase draw count or apply shader outside mask; budget is source authoring ceiling not permission to consume GPU headroom','architecture_texture_budget':'per existing surface texture slot use same dimensions or smaller, same sampler/texture count, mip and compression at least stock; no new texture where stock lacks one, no new surfaces. Existing roughness/metal scalar values may be refined for the six opaque families; preserve excluded cue materials and all emission/opacity/cull/shadow behavior. No independent atlas expansion.'}
}
(HERE/'out/connected-envelope.json').write_text(json.dumps(out,separators=(',',':'))+'\n')
print(json.dumps({'mask':dict(cnt),'connected_active':sum(v for k,v in cnt.items() if k!='0'),'islands_excluded':len(islands),'route_segments':len(walksegs),'road_segments':len(roadsegs),'protected_rays':len(starts),'arch':(near,far,sn,sf),'foliage':dict(stats),'candidate_ids':[x['trunk'] for x in foliage]},indent=2))
